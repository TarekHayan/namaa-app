import 'dart:math' as math;
import 'dart:ui' show ClipOp;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_text.dart';

/// The size that a word is laid out at, once. Painting scales it.
const double _layoutSize = 100;

/// The kashida as a share of the size: how high it goes above the baseline, and
/// how far the bar goes into each side so that no hair line shows.
const double _barTop = 0.133;
const double _barOverlap = 0.014;

const String _kashida = 'ـ';

final RegExp _high = RegExp('[سشصض]');
final RegExp _middle = RegExp('[بتنيمكه]');
final RegExp _low = RegExp('[ثجحخطظعغفقلئ]');
final RegExp _arabic = RegExp('[ؠ-ي]');

/// The letters that join to the one before them: all but the lone hamza, as at
/// the end of هانيء.
final RegExp _joined = RegExp('[\u0620\u0622-\u064A]');
final RegExp _alef = RegExp('[اأإآ]');
final RegExp _letter = RegExp(r'\p{L}', unicode: true);

/// The UTF-16 index of the letter to stretch [word] after, or null when it
/// cannot be stretched: the last letter of the highest grade that joins to an
/// Arabic letter right after it, never inside a lam alef.
int? stretchSpot(String word) {
  int? spot;
  var best = 0;
  for (var i = 0; i + 1 < word.length; i++) {
    final letter = word[i], next = word[i + 1];
    final grade = _high.hasMatch(letter)
        ? 3
        : _middle.hasMatch(letter)
        ? 2
        : _low.hasMatch(letter)
        ? 1
        : 0;
    if (grade == 0 || !_joined.hasMatch(next)) continue;
    if (letter == 'ل' && _alef.hasMatch(next)) continue;
    if (grade >= best) {
      best = grade;
      spot = i;
    }
  }
  return spot;
}

final RegExp _latin = RegExp(r'\p{Script=Latin}', unicode: true);

/// How wide and how big a word is in a room of [room] by [maxSize]. [natural]
/// is its width at size 1. A word that cannot stretch is drawn as written, at
/// [grow] times the size: see [StretchShape.grow].
({double width, double size}) fitWord({
  required double natural,
  required bool stretches,
  required double room,
  required double maxSize,
  double grow = 1,
}) {
  if (natural <= 0) return (width: 0, size: maxSize);
  if (natural * maxSize > room) return (width: room, size: room / natural);
  if (stretches) return (width: room, size: maxSize);
  final size = math.min(maxSize * grow, room / natural);
  return (width: natural * size, size: size);
}

/// A word measured once, and drawn at any width and size with no more layout.
class StretchShape {
  StretchShape._(this.text, this.after, this._plain, this._long, this._cut);

  /// [after] forces the letter to stretch after, in place of [stretchSpot].
  /// Without [stretch] the word is only ever as written.
  factory StretchShape.measure(String text, {int? after, bool stretch = true}) {
    final plain = _layOut(text);
    // Only Arabic letters of the font stretch: others fall to the device's.
    final arabic = _letter
        .allMatches(text)
        .every((match) => _arabic.hasMatch(match[0]!));
    final spot = arabic && stretch ? after ?? stretchSpot(text) : null;
    if (spot == null) return StretchShape._(text, null, plain, null, null);
    final long = _layOut(
      text.substring(0, spot + 1) + _kashida + text.substring(spot + 1),
    );
    final boxes = long.getBoxesForSelection(
      TextSelection(baseOffset: spot + 1, extentOffset: spot + 2),
    );
    if (boxes.length != 1 || boxes.single.right <= boxes.single.left) {
      long.dispose();
      return StretchShape._(text, null, plain, null, null);
    }
    return StretchShape._(text, spot, plain, long, boxes.single.toRect());
  }

  static TextPainter _layOut(String text) => TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(
        fontFamily: NamaaText.family,
        fontSize: _layoutSize,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        fontFeatures: [FontFeature.disable('liga')],
        // Painting gives the color.
        color: Color(0xFF000000),
      ),
    ),
    textDirection: _direction(text),
  )..layout();

  static TextDirection _direction(String text) {
    final first = _letter.firstMatch(text)?[0]?.codeUnitAt(0) ?? 0x0627;
    return first >= 0x0590 && first <= 0x08FF
        ? TextDirection.rtl
        : TextDirection.ltr;
  }

  final String text;

  /// The letter that it stretches after. Null when it does not stretch.
  final int? after;
  final TextPainter _plain;
  final TextPainter? _long;

  /// Where the one kashida is in [_long].
  final Rect? _cut;

  bool get stretches => after != null;

  /// How much bigger than the others it is when it cannot stretch: only a
  /// Latin word grows.
  late final double grow = () {
    final letters = _letter.allMatches(text);
    return letters.isNotEmpty &&
            letters.every((match) => _latin.hasMatch(match[0]!))
        ? 1.12
        : 1.0;
  }();

  /// The parts beside the kashida, at size 1. Zero when it does not stretch.
  double get leftPart => stretches ? _cut!.left / _layoutSize : 0;
  double get rightPart =>
      stretches ? (_long!.maxIntrinsicWidth - _cut!.right) / _layoutSize : 0;

  /// The width of the word as it is written, at size 1.
  double get natural =>
      stretches ? leftPart + rightPart : _plain.maxIntrinsicWidth / _layoutSize;

  /// Draws the word around [middle], [width] wide. Its baseline is a quarter of
  /// [size] under the middle. A word is never narrower than it is written.
  void paint(
    Canvas canvas, {
    required Offset middle,
    required double width,
    required double size,
    required Color color,
  }) {
    if (text.isEmpty || size <= 0) return;
    final scale = size / _layoutSize;
    final normal = natural * _layoutSize;
    final wide = stretches ? math.max(width / scale, normal) : normal;
    canvas
      ..save()
      ..translate(middle.dx, middle.dy + size * 0.25)
      ..scale(scale)
      // One layer, so the pieces take the color as one word.
      ..saveLayer(
        Rect.fromLTRB(
          -wide / 2 - _layoutSize,
          -2 * _layoutSize,
          wide / 2 + _layoutSize,
          2 * _layoutSize,
        ),
        Paint()..colorFilter = ColorFilter.mode(color, BlendMode.srcIn),
      );
    if (wide - normal < 0.05) {
      _draw(canvas, _plain, -_plain.maxIntrinsicWidth / 2);
    } else {
      _drawStretched(canvas, wide);
    }
    canvas
      ..restore()
      ..restore();
  }

  void _drawStretched(Canvas canvas, double wide) {
    final long = _long!, cut = _cut!;
    final left = leftPart * _layoutSize, right = rightPart * _layoutSize;
    final half = cut.width / 2;
    final added = wide - left - right;
    // How much of each half of the kashida the added width has room for.
    final kept = math.min(half, added / 2);
    final leftAt = -wide / 2;
    final rightAt = wide / 2 - long.maxIntrinsicWidth;
    const far = 10 * _layoutSize;
    const top = -_barTop * _layoutSize;

    // Each half is cut at the middle of the kashida. Where the word is barely
    // longer than written, the rest of the bar is taken out too, or it would
    // cross into the letters of the other half.
    void piece(double at, Rect keep, double from, double to) {
      canvas
        ..save()
        ..clipRect(keep);
      if (to > from) {
        canvas.clipRect(
          Rect.fromLTRB(from, top - 0.5, to, 0.5),
          clipOp: ClipOp.difference,
        );
      }
      _draw(canvas, long, at);
      canvas.restore();
    }

    final leftCut = leftAt + cut.center.dx;
    piece(
      leftAt,
      Rect.fromLTRB(leftAt - far, -far, leftCut, far),
      leftAt + left + kept,
      leftCut,
    );
    final rightCut = rightAt + cut.center.dx;
    piece(
      rightAt,
      Rect.fromLTRB(rightCut, -far, wide / 2 + far, far),
      rightCut,
      rightAt + cut.right - kept,
    );
    canvas.drawRect(
      Rect.fromLTRB(
        leftAt + left - _barOverlap * _layoutSize,
        top,
        wide / 2 - right + _barOverlap * _layoutSize,
        0,
      ),
      Paint()..color = const Color(0xFF000000),
    );
  }

  static void _draw(Canvas canvas, TextPainter painter, double x) {
    final baseline = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    painter.paint(canvas, Offset(x, -baseline));
  }

  void dispose() {
    _plain.dispose();
    _long?.dispose();
  }
}
