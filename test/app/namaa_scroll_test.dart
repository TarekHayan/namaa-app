import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_scroll.dart';

import '../support/namaa_host.dart';

const _frame = Duration(milliseconds: 16);

void main() {
  late NamaaScrollController scroll;

  Future<void> open(WidgetTester tester, {bool still = false}) async {
    scroll = NamaaScrollController();
    addTearDown(scroll.dispose);
    await pumpNamaa(
      tester,
      SizedBox(
        height: 400,
        child: NamaaScroll(
          controller: scroll,
          child: const SizedBox(height: 2000, width: 300),
        ),
      ),
      platform: desktop,
      still: still,
    );
  }

  Future<void> wheel(WidgetTester tester, double by) =>
      tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getCenter(find.byType(NamaaScroll)),
          scrollDelta: Offset(0, by),
        ),
      );

  /// The way that the page moves in each frame until it rests.
  Future<List<double>> steps(WidgetTester tester) async {
    final all = <double>[];
    var last = scroll.offset;
    for (var i = 0; i < 60; i++) {
      await tester.pump(_frame);
      all.add(scroll.offset - last);
      last = scroll.offset;
    }
    return all;
  }

  testWidgets('a step of the wheel glides to its place', (tester) async {
    await open(tester);
    await wheel(tester, 120);
    expect(scroll.offset, 0);
    final moves = await steps(tester);
    expect(scroll.offset, 120);
    expect(moves.reduce(math.max), lessThan(40));
    expect(moves.every((m) => m >= 0), isTrue);
    // It answers at once and does not drag on.
    expect(moves.take(3).reduce((a, b) => a + b), greaterThan(20));
    expect(moves.take(12).reduce((a, b) => a + b), greaterThan(110));
  });

  testWidgets('quick steps add up without a stop between them', (tester) async {
    await open(tester);
    final moves = <double>[];
    var last = 0.0;
    for (var i = 0; i < 5; i++) {
      await wheel(tester, 100);
      for (var f = 0; f < 3; f++) {
        await tester.pump(_frame);
        moves.add(scroll.offset - last);
        last = scroll.offset;
      }
    }
    expect(moves.skip(2).reduce(math.min), greaterThan(10));
    await steps(tester);
    expect(scroll.offset, 500);
  });

  testWidgets('the wheel stops at the ends and turns back', (tester) async {
    await open(tester);
    await wheel(tester, 5000);
    await steps(tester);
    expect(scroll.offset, scroll.position.maxScrollExtent);
    await wheel(tester, -100);
    await steps(tester);
    expect(scroll.offset, scroll.position.maxScrollExtent - 100);
  });

  testWidgets('reduce motion moves at once', (tester) async {
    await open(tester, still: true);
    await wheel(tester, 120);
    await tester.pump();
    expect(scroll.offset, 120);
  });

  test('shared elements scroll with NamaaScroll', () {
    // The line of tabs moves sideways, with a motion of its own.
    const others = ['namaa_scroll.dart', 'namaa_tabs.dart'];
    final files = Directory('lib/app')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !others.any(f.path.endsWith));
    for (final file in files) {
      expect(
        file.readAsStringSync(),
        isNot(contains('SingleChildScrollView(')),
        reason: file.path,
      );
    }
  });
}
