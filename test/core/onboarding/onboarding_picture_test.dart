import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/foundation/account/about_user.dart';

import '../../support/real_fonts.dart';
import 'onboarding_host.dart';

/// Pictures of the steps, to compare with the design:
/// `flutter test --dart-define=ONBOARDING_PICTURES=true
/// test/core/onboarding/onboarding_picture_test.dart`.
/// They are written to `build/onboarding_look/`.
const _wanted = bool.fromEnvironment('ONBOARDING_PICTURES');

const _ratio = 2.0;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
  });

  const sizes = [
    Size(390, 844),
    Size(360, 640),
    Size(1280, 720),
    Size(880, 600),
  ];
  const looks = [
    (
      'ar',
      Brightness.light,
      [
        '01',
        '15',
        '02',
        '03',
        '04',
        '05',
        '06',
        '07',
        '08',
        'chosen',
        'birth',
        'large',
        '09', '10', '11', '12', 'birthlarge', 'failed', //
      ],
    ),
    ('en', Brightness.light, ['01', '15', '02', '03', '04', '07', '08', '10']),
    ('ar', Brightness.dark, ['01', '15', '02', '03', '04', '07', '08', '10']),
  ];

  for (final size in sizes) {
    final phone = size.width < 500;
    for (final (language, brightness, states) in looks) {
      final all = [
        ...states,
        if (phone && states.length > 6) ...['keyboard', 'birthkeyboard'],
      ];
      for (final state in all) {
        final name =
            '${state}_${size.width.toInt()}x${size.height.toInt()}'
            '_${language}_${brightness.name}';
        testWidgets(name, skip: !_wanted, (tester) async {
          await _picture(tester, name, state, size, language, brightness);
        });
      }
    }
  }
}

Future<void> _picture(
  WidgetTester tester,
  String name,
  String state,
  Size size,
  String language,
  Brightness brightness,
) async {
  final platform = size.width < 500 ? mobile : desktop;
  final ar = language == 'ar';
  final date = switch (state) {
    '15' ||
    '10' ||
    'birthlarge' ||
    'birthkeyboard' ||
    'failed' => ('23', '12', '1998'),
    '11' => ('30', '02', ''),
    '12' => ('23', '12', ''),
    _ => ('', '', ''),
  };
  final onDate =
      state.startsWith('birth') && state != 'birth' ||
      const ['15', '09', '10', '11', '12', 'failed'].contains(state);
  final host = await pumpOnboarding(
    tester,
    platform: platform,
    draft: onDate
        ? OnboardingDraft(
            step: OnboardingStep.birthDate,
            firstName: ar ? 'سارة' : 'Sara',
            familyName: ar ? 'محمود' : 'Hassan',
            gender: Gender.female,
            day: date.$1,
            month: date.$2,
            year: date.$3,
          )
        : null,
    opening: state == '01',
    size: size,
    language: language,
    brightness: brightness,
    ratio: _ratio,
    textScale: state == 'large' || state == 'birthlarge' ? 2 : 1,
    keyboard: state == 'keyboard' || state == 'birthkeyboard'
        ? const EdgeInsets.only(bottom: 300)
        : EdgeInsets.zero,
  );
  Future<void> names() async {
    await host.write('first', ar ? 'سارة' : 'Sara');
    await host.write('family', ar ? 'محمود' : 'Hassan');
  }

  Future<void> press() async {
    final button = find.byKey(Key(onDate ? 'finish_button' : 'main_button'));
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
  }

  switch (state) {
    // Open, and not yet leaving.
    case '01':
      break;
    case '15':
      await press();
      await tester.pump(const Duration(milliseconds: 100));
      await host.opens();
      for (var i = 0; i < 46; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    case '02' || '09' || '10' || '11' || 'birthlarge' || 'birthkeyboard':
      break;
    case '12':
      await press();
    case 'failed':
      await host.db.customStatement(
        'CREATE TRIGGER fail BEFORE DELETE ON onboarding_drafts '
        "BEGIN SELECT RAISE(ABORT, 'no'); END",
      );
      await press();
    case '03' || 'keyboard' || 'large':
      if (platform == desktop) {
        await tester.tap(find.byKey(const Key('field_family')));
      }
      await names();
    case '04':
      await press();
    case '05':
      await tester.tap(find.byKey(const Key('field_first')));
      await names();
      await host.rest();
      await host.write('first', ar ? 'سارة7' : 'Sara7');
      await tester.pump(const Duration(milliseconds: 200));
    case '06':
      await tester.tap(find.byKey(const Key('field_first')));
      await host.write(
        'first',
        ar ? 'عبد الرحمن عبد العزيز' : 'Abdelrahman Abdelaziz',
      );
      await host.write('family', ar ? 'محمود' : 'Hassan');
    case '07' || '08' || 'chosen' || 'birth':
      await names();
      await host.rest();
      await press();
      await host.rest();
      if (state == '07') break;
      await tester.tap(find.byKey(const Key('gender_female')));
      if (state == 'chosen') {
        for (var i = 0; i < 13; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        break;
      }
      await host.rest();
      if (state == 'birth') break;
      await tester.tap(find.byKey(const Key('back_button')));
  }
  if (!const ['01', '15', '05', 'chosen'].contains(state)) await host.rest();

  await _save(tester, name);
  // The failed saving is reported as an error of the app.
  final thrown = tester.takeException();
  if (state != 'failed') expect(thrown, isNull);
  await host.close();
}

Future<void> _save(WidgetTester tester, String name) async {
  final view = tester.binding.renderViews.single;
  await tester.runAsync(() async {
    final layer = view.debugLayer! as OffsetLayer;
    final image = await layer.toImage(view.paintBounds);
    final png = await image.toByteData(format: ImageByteFormat.png);
    final file = File('build/onboarding_look/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(png!.buffer.asUint8List());
    image.dispose();
  });
}
