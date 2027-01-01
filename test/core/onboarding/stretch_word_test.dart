import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/core/onboarding/stretch_shape.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';

import '../../support/real_fonts.dart';

const _wide = 1800;
const _high = 500;
const _middle = Offset(_wide / 2, _high / 2);

/// The alpha of every point of a word painted around [_middle].
Future<List<int>> picture(
  StretchShape shape, {
  required double width,
  required double size,
}) async {
  final recorder = PictureRecorder();
  shape.paint(
    Canvas(recorder),
    middle: _middle,
    width: width,
    size: size,
    color: Colors.black,
  );
  final image = await recorder.endRecording().toImage(_wide, _high);
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  return [for (var i = 3; i < bytes.length; i += 4) bytes[i]];
}

/// The first and the last column with ink.
(int, int) extent(List<int> alpha) {
  var first = _wide, last = 0;
  for (var i = 0; i < alpha.length; i++) {
    if (alpha[i] < 128) continue;
    first = math.min(first, i % _wide);
    last = math.max(last, i % _wide);
  }
  return (first, last);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
  });

  test('the 50 words of the design are measured as it says', () {
    final file = File('test/fixtures/stretch_test.json');
    final words = (jsonDecode(file.readAsStringSync()) as Map)['words'] as List;
    final problems = <String>[];
    var read = 0, largest = 0.0, plainLargest = 0.0;
    var largestWord = '', plainWord = '';
    for (final each in words.cast<Map<String, dynamic>>()) {
      final text = each['text'] as String;
      read++;
      final shape = StretchShape.measure(text);
      expect(shape.after, each['stretch_after_index'], reason: text);
      final kashida = StretchShape.measure(text, after: shape.after);
      double of(String name) => ((each[name] ?? 0) as num) / 1000;
      final measured = {
        'natural_width': shape.natural,
        if (shape.stretches) ...{
          'part_on_the_right': shape.rightPart,
          'part_on_the_left': shape.leftPart,
          'width_with_one_tatweel': kashida.natural + 0.226,
        },
      };
      measured.forEach((name, value) {
        final off = (value - of(name)).abs();
        if (off > largest) (largest, largestWord) = (off, '$text $name');
        if (off > 0.001) problems.add('$text $name: $value, not ${of(name)}');
      });
      // The word as it is written, with no kashida.
      final plain = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontFamily: 'Thmanyah Sans',
            fontSize: 100,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
            fontFeatures: [FontFeature.disable('liga')],
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      final off = (plain.maxIntrinsicWidth / 100 - shape.natural).abs();
      if (off > plainLargest) (plainLargest, plainWord) = (off, text);
      if (off > 0.001) debugPrint('plain differs: $text by $off');
      plain.dispose();
      shape.dispose();
      kashida.dispose();
    }
    debugPrint('largest from the fixture: $largest ($largestWord)');
    debugPrint('largest from the plain word: $plainLargest ($plainWord)');
    expect(problems, isEmpty);
    expect(read, 50);
  });

  test('نعرفك is stretched after ع by choice', () {
    final shape = StretchShape.measure('نعرفك', after: 1);
    expect(shape.after, 1);
    expect(shape.stretches, isTrue);
    expect(shape.leftPart + shape.rightPart, shape.natural);
    shape.dispose();
  });

  test('a lone hamza does not join, so no word is stretched before it', () {
    expect(stretchSpot('هانيء'), 2);
    expect(stretchSpot('دفء'), isNull);
    expect(stretchSpot('شيماء'), 0);
  });

  test('what does not stretch', () {
    for (final word in ['آدم', 'Omar', 'عمر Ali', 'Γιώργος', '', 'م']) {
      final shape = StretchShape.measure(word);
      expect(shape.stretches, isFalse, reason: word);
      shape.dispose();
    }
  });

  test('a word takes its place in the three ways', () {
    expect(fitWord(natural: 4, stretches: true, room: 300, maxSize: 100), (
      width: 300.0,
      size: 75.0,
    ));
    expect(fitWord(natural: 2, stretches: true, room: 300, maxSize: 100), (
      width: 300.0,
      size: 100.0,
    ));
    expect(fitWord(natural: 2, stretches: false, room: 300, maxSize: 100), (
      width: 200.0,
      size: 100.0,
    ));
  });

  testWidgets('only a Latin word grows, unless the caller says', (
    tester,
  ) async {
    const room = StretchRoom(middle: Offset.zero, width: 600, maxSize: 100);
    final word = StretchController(vsync: tester, text: 'آدم')..fitInto(room);
    expect(word.size, 100);
    expect(word.width, word.shape.natural * 100);

    word
      ..setText('Omar')
      ..fitInto(room, now: true);
    expect(word.size, closeTo(112, 1e-9));
    expect(word.width, closeTo(word.shape.natural * 112, 1e-9));

    word
      ..setText('Abdelrahman Mahmoud')
      ..fitInto(room, now: true);
    expect(word.size, closeTo(600 / word.shape.natural, 1e-9));
    expect(word.width, closeTo(600, 1e-9));

    word
      ..setText('آدم')
      ..fitInto(
        const StretchRoom(
          middle: Offset.zero,
          width: 600,
          maxSize: 100,
          grow: 1.12,
        ),
        now: true,
      );
    expect(word.size, closeTo(112, 1e-9));
    word.dispose();
  });

  test('the picture has the asked width, with a whole bar', () async {
    const size = 200.0;
    final shape = StretchShape.measure('سارة');
    final natural = shape.natural * size;
    final (first, last) = extent(
      await picture(shape, width: natural, size: size),
    );
    for (final times in [1.0005, 1.05, 1.5, 3.0]) {
      final width = natural * times;
      final alpha = await picture(shape, width: width, size: size);
      final (from, to) = extent(alpha);
      expect(to - from, closeTo(last - first + width - natural, 2));
      // A row inside the bar, from the end of one part to the next.
      final row = (_middle.dy + size * 0.25 - size * 0.06).round();
      final start = (_middle.dx - width / 2 + shape.leftPart * size).ceil();
      final end = (_middle.dx + width / 2 - shape.rightPart * size).floor();
      for (var x = start; x < end; x++) {
        expect(alpha[row * _wide + x], 255, reason: 'x $x at $times');
      }
    }
    shape.dispose();
  });

  test('Arabic and Latin sit on one baseline', () async {
    const size = 200.0;
    final baseline = _middle.dy + size * 0.25;
    int lowest(List<int> alpha, int column) {
      for (var y = _high - 1; y >= 0; y--) {
        if (alpha[y * _wide + column] >= 128) return y;
      }
      return -1;
    }

    final latin = StretchShape.measure('Omar');
    final drawn = await picture(latin, width: 0, size: size);
    final (from, to) = extent(drawn);
    var bottom = 0;
    for (var x = from; x <= to; x++) {
      bottom = math.max(bottom, lowest(drawn, x));
    }
    expect(bottom, closeTo(baseline, 4));

    // The middle of the added bar stands on the baseline.
    final arabic = StretchShape.measure('سارة');
    final width = arabic.natural * size * 3;
    final long = await picture(arabic, width: width, size: size);
    final x = (_middle.dx + (arabic.leftPart - arabic.rightPart) * size / 2)
        .round();
    expect(lowest(long, x) + 1, closeTo(baseline, 1));
    latin.dispose();
    arabic.dispose();
  });

  group('the controller', () {
    const room = StretchRoom(
      middle: Offset(400, 100),
      width: 600,
      maxSize: 100,
    );

    /// The same place, [width] wide.
    StretchRoom narrower(double width) =>
        StretchRoom(middle: room.middle, width: width, maxSize: room.maxSize);

    testWidgets('keeps its place and speed when the goal changes', (
      tester,
    ) async {
      final word = StretchController(vsync: tester, text: 'سارة')
        ..fitInto(room);
      expect((word.middle, word.width, word.size), (room.middle, 600, 100));

      word.fitInto(narrower(300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final before = word.width;
      await tester.pump(const Duration(milliseconds: 16));
      final at = word.width;
      final speed = at - before;
      word.fitInto(narrower(600));
      expect(word.width, at);
      await tester.pump(const Duration(milliseconds: 16));
      // Still on its way down, a little slower.
      expect(word.width - at, lessThan(0));
      expect(word.width - at, greaterThan(speed * 1.5));
      await tester.pumpAndSettle();
      expect(word.width, 600);
      expect(tester.binding.hasScheduledFrame, isFalse);
      word.dispose();
    });

    testWidgets('never leaves its line while it is typed', (tester) async {
      final word = StretchController(vsync: tester, text: 'Om')..fitInto(room);
      expect(word.size, closeTo(112, 1e-9));
      word.setText('Omar');
      expect(word.width, closeTo(word.shape.natural * word.size, 1e-9));
      word.setText('Omar Abdelrahman Mahmoud');
      expect(word.width, lessThanOrEqualTo(600 + 1e-9));
      expect(word.size, closeTo(600 / word.shape.natural, 1e-9));

      word.setText('عم');
      expect(word.width, greaterThanOrEqualTo(word.shape.natural * word.size));
      await tester.pumpAndSettle();
      expect((word.width, word.size), (600, 100));
      word.setText('عبد الرحمن محمود عبد الرحمن');
      expect(word.width, closeTo(600, 1e-9));
      expect(word.shape.natural * word.size, closeTo(600, 1e-9));
      word.setText('');
      await tester.pumpAndSettle();
      word.dispose();
    });

    testWidgets('moves well again after motion was reduced in the middle', (
      tester,
    ) async {
      final word = StretchController(vsync: tester, text: 'سارة')
        ..fitInto(room)
        ..fitInto(narrower(300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      word.still = true;
      expect(word.width, 300);
      word
        ..still = false
        ..fitInto(narrower(600));
      await tester.pump();
      expect(word.width, closeTo(300, 1e-9));
      await tester.pump(const Duration(milliseconds: 50));
      expect(word.width, inExclusiveRange(300, 600));
      await tester.pumpAndSettle();
      expect(word.width, 600);
      word.dispose();
    });

    testWidgets('goes at once when motion is reduced', (tester) async {
      final word = StretchController(vsync: tester, text: 'سارة');
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Theme(
            data: ThemeData(extensions: const [NamaaColors.light]),
            child: StretchWord(controller: word),
          ),
        ),
      );
      word
        ..fitInto(room)
        ..fitInto(
          const StretchRoom(middle: Offset(10, 20), width: 400, maxSize: 50),
        );
      expect(
        (word.middle, word.width, word.size),
        (const Offset(10, 20), 400, 50),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      word.dispose();
    });
  });
}
