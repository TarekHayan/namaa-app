import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_card.dart';
import 'package:namaa/app/widgets/namaa_progress.dart';

import '../support/catalogue.dart';
import '../support/namaa_host.dart';

const _green = Color(0xFF0E5A43);

/// One change at a time, far from the approved value.
final _changes = <String, NamaaStyle>{
  'color': const NamaaStyle(color: _green),
  'accent': const NamaaStyle(accent: Color(0xFFB4470F)),
  'textColor': const NamaaStyle(textColor: Color(0xFF7A1FA2)),
  'line': const NamaaStyle(line: Color(0xFFB03080)),
  'corners': NamaaStyle(corners: BorderRadius.circular(1)),
  'padding': const NamaaStyle(padding: EdgeInsets.all(31)),
  'width': const NamaaStyle(width: 151),
  'height': const NamaaStyle(height: 93),
  'text': const NamaaStyle(text: TextStyle(fontSize: 23)),
  'iconSize': const NamaaStyle(iconSize: 37),
};

/// What a component has no part for, or the place around it decides. The
/// accent of a field is seen while it is written in.
const _leaves = <String, Set<String>>{
  'button secondary': {'accent'},
  'button text': {'accent'},
  'button delete': {'accent'},
  'button deleteConfirm': {'accent'},
  'icon button primary': {'padding', 'text'},
  'icon button secondary': {'accent', 'padding', 'text'},
  'icon button text': {'accent', 'padding', 'text'},
  'icon button delete': {'accent', 'padding', 'text'},
  'icon button deleteConfirm': {'accent', 'padding', 'text'},
  'row': {'width'},
  'toggle check': {'width'},
  'toggle radio': {'width'},
  'radio group': {'width', 'iconSize'},
  'tabs': {'width', 'iconSize'},
  'badge': {'iconSize'},
  'progress bar': {'textColor', 'padding', 'text', 'iconSize'},
  'progress ring': {'line', 'corners', 'width'},
  'progress line': {'padding', 'width'},
  'field': {'accent', 'width'},
  'search': {'accent', 'width'},
  'select': {'accent', 'width'},
  'date and time': {'accent', 'width'},
  'calendar': {'color', 'line', 'padding', 'width', 'iconSize'},
  'empty state': {'padding', 'height'},
  'error state': {'padding', 'height'},
  'more button': {'accent', 'padding', 'text'},
};

Future<Uint8List> _picture(WidgetTester tester) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() async {
    final image = await layer.toImage(
      Offset.zero & tester.view.physicalSize,
      pixelRatio: 0.5,
    );
    final bytes = await image.toByteData();
    image.dispose();
    return bytes!.buffer.asUint8List();
  }))!;
}

/// The color of one point of the screen.
Future<Color> _colorAt(WidgetTester tester, Offset point) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() async {
    final image = await layer.toImage(point & const Size(1, 1));
    final bytes = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    image.dispose();
    return Color.fromARGB(
      bytes!.getUint8(3),
      bytes.getUint8(0),
      bytes.getUint8(1),
      bytes.getUint8(2),
    );
  }))!;
}

Matcher _isColor(Color color) => predicate<Color>(
  (other) =>
      ((color.r - other.r).abs() +
          (color.g - other.g).abs() +
          (color.b - other.b).abs()) <
      0.02,
  'is $color',
);

void main() {
  for (final platform in [mobile, desktop]) {
    group(platform.name, () {
      for (final MapEntry(key: name, value: build) in catalogue.entries) {
        testWidgets('$name follows its style', (tester) async {
          Future<Uint8List> show(NamaaStyle style) async {
            await tester.pumpWidget(const SizedBox());
            await pumpNamaa(
              tester,
              SingleChildScrollView(child: build(style)),
              platform: platform,
              language: 'en',
              still: true,
              size: const Size(500, 900),
            );
            await tester.pump(const Duration(seconds: 1));
            return _picture(tester);
          }

          final approved = await show(const NamaaStyle());
          final same = {
            for (final MapEntry(key: change, value: style) in _changes.entries)
              if (listEquals(await show(style), approved)) change,
          };
          expect(same, _leaves[name] ?? const <String>{});
        });
      }
    });
  }

  testWidgets('a button in its own color, under the mouse and pressed', (
    tester,
  ) async {
    await pumpNamaa(
      tester,
      NamaaButton(
        label: 'Save',
        onPressed: () {},
        style: const NamaaStyle(color: _green),
      ),
      platform: desktop,
      language: 'en',
      still: true,
    );
    final button = tester.getRect(find.byType(NamaaButton));
    final point = button.centerLeft + const Offset(8, 0);
    expect(await _colorAt(tester, point), _isColor(_green));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(point);
    await tester.pump(const Duration(seconds: 1));
    final shade = NamaaColors.light.shade(_green, 0.16);
    expect(await _colorAt(tester, point), _isColor(shade));

    await mouse.down(point);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      await _colorAt(tester, point),
      _isColor(NamaaColors.light.shade(_green, 0.28)),
    );
    await mouse.cancel();
  });

  testWidgets('a progress bar shows its whole length', (tester) async {
    await pumpNamaa(
      tester,
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [NamaaProgressBar(value: 0.4)],
      ),
      platform: mobile,
    );
    await tester.pumpAndSettle();
    final column = tester.getSize(find.byType(Column)).width;
    expect(tester.getSize(find.byType(NamaaProgressBar)).width, column);
    expect(column, greaterThan(300));
  });

  testWidgets('a chosen day that is off is seen on another accent', (
    tester,
  ) async {
    await pumpNamaa(
      tester,
      catalogue['calendar']!(const NamaaStyle(accent: _green)),
      platform: desktop,
      still: true,
    );
    final day = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text('20'), matching: find.byType(RichText)),
    );
    expect(
      NamaaColors.contrast(day.text.style!.color!, _green),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('one that is off keeps the approved look and its new shape', (
    tester,
  ) async {
    Future<Color> inside(NamaaStyle style) async {
      await pumpNamaa(
        tester,
        NamaaCard(title: 'Off', enabled: false, style: style),
        platform: desktop,
        language: 'en',
        still: true,
      );
      await tester.pump(const Duration(seconds: 1));
      final card = tester.getRect(find.byType(NamaaCard));
      return _colorAt(tester, card.center);
    }

    expect(
      await inside(const NamaaStyle(color: _green)),
      _isColor(await inside(const NamaaStyle())),
    );
  });

  testWidgets('the keyboard ring takes the new shape', (tester) async {
    Future<Uint8List> focused(double corner) async {
      await tester.pumpWidget(const SizedBox());
      await pumpNamaa(
        tester,
        NamaaButton(
          label: 'Save',
          kind: NamaaButtonKind.text,
          onPressed: () {},
          style: NamaaStyle(corners: BorderRadius.circular(corner)),
        ),
        platform: desktop,
        still: true,
      );
      final without = await _picture(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(seconds: 1));
      final ring = await _picture(tester);
      expect(ring, isNot(without));
      return ring;
    }

    expect(await focused(2), isNot(await focused(18)));
  });
}
