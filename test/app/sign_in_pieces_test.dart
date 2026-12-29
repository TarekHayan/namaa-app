import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/pieces/form_news.dart';
import 'package:namaa/core/sign_in/pieces/password_dots.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../support/namaa_host.dart';

void main() {
  testWidgets('a locked field keeps its look and its words', (tester) async {
    final controller = TextEditingController(text: 'sara@mail.com');
    addTearDown(controller.dispose);
    await pumpNamaa(
      tester,
      NamaaField(
        label: 'الإيميل',
        kind: NamaaFieldKind.email,
        controller: controller,
        readOnly: true,
        showsIcon: false,
        autofillHints: const [AutofillHints.username],
        noteEnd: const Text('end'),
      ),
      platform: mobile,
    );
    final input = tester.widget<TextField>(find.byType(TextField));
    expect(input.readOnly, isTrue);
    expect(input.enabled, isTrue);
    expect(input.autofillHints, [AutofillHints.username]);
    expect(find.byType(Icon), findsNothing);
    expect(find.text('end'), findsOneWidget);
    expect(controller.text, 'sara@mail.com');
  });

  testWidgets('a large form gives the label and the note their sizes', (
    tester,
  ) async {
    await pumpNamaa(
      tester,
      const NamaaField(
        label: 'الإيميل',
        help: 'help',
        labelStyle: TextStyle(fontSize: 18),
        labelWidth: 112,
        labelGap: 16,
        noteStyle: NamaaText.small,
        noteIndent: 24,
      ),
      platform: desktop,
    );
    final label = find.text('الإيميل');
    expect(
      tester
          .widget<RichText>(
            find.descendant(of: label, matching: find.byType(RichText)),
          )
          .text
          .style!
          .fontSize,
      18,
    );
    final field = tester.getRect(find.byType(NamaaField));
    final box = tester.getRect(find.byType(NamaaFieldBox));
    final words = tester.getRect(find.byType(TextField));
    expect(box.right - words.right, 16 + 112 + 16);
    expect(field.right - tester.getRect(find.text('help')).right, 24);
    expect(tester.widget<Text>(find.text('help')).style!.fontSize, 14);
  });

  testWidgets('a button says its own busy words', (tester) async {
    await pumpNamaa(
      tester,
      NamaaButton(
        label: 'اعمل حساب',
        onPressed: () {},
        work: NamaaWork.other,
        busyLabel: 'بيعمل الحساب',
        status: NamaaButtonStatus.busy,
      ),
      platform: mobile,
    );
    expect(find.text('بيعمل الحساب'), findsOneWidget);
  });

  for (final (platform, reach) in [(mobile, 8.0), (desktop, 5.0)]) {
    testWidgets('a link answers around its words on ${platform.name}', (
      tester,
    ) async {
      var presses = 0;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await pumpNamaa(
        tester,
        SizedBox(
          width: 300,
          height: 200,
          child: Center(
            child: NamaaLink(
              label: 'الشروط',
              focusNode: focus,
              onPressed: () => presses++,
            ),
          ),
        ),
        platform: platform,
      );
      final words = tester.getRect(find.text('الشروط'));
      expect(tester.getSize(find.byType(NamaaLink)), words.size);
      await tester.tapAt(words.center);
      await tester.tapAt(words.topCenter - Offset(0, reach));
      await tester.tapAt(words.topCenter - const Offset(0, 30));
      expect(presses, 2);

      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(presses, 4);
    });
  }

  testWidgets('eight letters fill the dots and give a check', (tester) async {
    Future<double> check(int letters) async {
      await pumpNamaa(tester, PasswordDots(letters), platform: mobile);
      await tester.pumpAndSettle();
      return tester
          .widget<AnimatedScale>(
            find.ancestor(
              of: find.byIcon(PhosphorIconsLight.check),
              matching: find.byType(AnimatedScale),
            ),
          )
          .scale;
    }

    expect(await check(7), 0);
    expect(await check(8), 1);
    expect(tester.getSize(find.byType(PasswordDots)), const Size(90, 22));
    expect(await check(3), 0);
  });

  testWidgets('news takes room only when there is some', (tester) async {
    Future<double> height(SignInNews? news) async {
      await pumpNamaa(tester, FormNews(news), platform: mobile, language: 'en');
      await tester.pumpAndSettle();
      return tester.getSize(find.byType(FormNews)).height;
    }

    expect(await height(null), 0);
    expect(await height(SignInNews.offline), greaterThan(22));
    expect(find.byIcon(PhosphorIconsLight.wifiSlash), findsOneWidget);
    await height(SignInNews.unexpected);
    expect(find.byIcon(PhosphorIconsLight.warningCircle), findsOneWidget);
    expect(await height(null), 0);
  });
}
