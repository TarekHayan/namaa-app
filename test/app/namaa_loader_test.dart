import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/l10n/namaa_strings.dart';

Widget host(Widget child, {bool still = false}) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: NamaaStrings.supportedLocales,
  localizationsDelegates: namaaLocalizations,
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: Center(child: child),
    ),
  ),
);

void main() {
  testWidgets('loop keeps running and never completes', (tester) async {
    var completed = 0;
    await tester.pumpWidget(host(NamaaLoader(onCompleted: () => completed++)));
    await tester.pump(IdentityMotion.cycle * 3);
    expect(tester.hasRunningAnimations, isTrue);
    expect(completed, 0);
  });

  testWidgets('once completes a single time and stops', (tester) async {
    var completed = 0;
    await tester.pumpWidget(
      host(
        NamaaLoader(mode: NamaaLoaderMode.once, onCompleted: () => completed++),
      ),
    );
    await tester.pumpAndSettle();
    expect(completed, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('reduce motion is still and completes at once', (tester) async {
    var completed = 0;
    await tester.pumpWidget(
      host(
        NamaaLoader(mode: NamaaLoaderMode.once, onCompleted: () => completed++),
        still: true,
      ),
    );
    await tester.pump();
    expect(completed, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('turning reduce motion on stops a running loop', (tester) async {
    await tester.pumpWidget(host(const NamaaLoader()));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpWidget(host(const NamaaLoader(), still: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('takes the requested size and says it is loading', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const NamaaLoader(size: IdentitySizes.button)),
    );
    expect(tester.getSize(find.byType(NamaaLoader)), const Size.square(24));
    expect(find.bySemanticsLabel('بيحمّل'), findsOneWidget);
  });

  test('the leaves of a grown mark turn by themselves', () async {
    final turns = ValueNotifier((small: 0.0, big: 0.0));
    final grown = ValueNotifier(1.0);
    Future<List<int>> picture() async {
      final recorder = PictureRecorder();
      NamaaMarkPainter(
        animation: grown,
        still: false,
        fades: false,
        upper: const Color(0xFF6E6E6E),
        lower: const Color(0xFF0A0A0A),
        turns: turns,
      ).paint(Canvas(recorder), const Size(100, 100));
      final image = await recorder.endRecording().toImage(100, 100);
      return (await image.toByteData())!.buffer.asUint8List();
    }

    final before = await picture();
    expect(await picture(), before);
    turns.value = (small: 0, big: 12);
    expect(await picture(), isNot(before));
  });
}
