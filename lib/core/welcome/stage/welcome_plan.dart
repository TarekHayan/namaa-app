import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';

/// Where a thing of the stage is, its turn in degrees and its size against the
/// one it has in place.
@immutable
class WelcomePose {
  const WelcomePose(this.rect, {this.turn = 0, this.scale = 1});

  final Rect rect;
  final double turn;
  final double scale;

  static WelcomePose lerp(WelcomePose a, WelcomePose b, double t) =>
      WelcomePose(
        Rect.fromLTWH(
          _between(a.rect.left, b.rect.left, t),
          _between(a.rect.top, b.rect.top, t),
          math.max(0, _between(a.rect.width, b.rect.width, t)),
          math.max(0, _between(a.rect.height, b.rect.height, t)),
        ),
        turn: _between(a.turn, b.turn, t),
        scale: _between(a.scale, b.scale, t),
      );

  static double _between(double a, double b, double t) => a + (b - a) * t;

  @override
  bool operator ==(Object other) =>
      other is WelcomePose &&
      other.rect == rect &&
      other.turn == turn &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(rect, turn, scale);
}

/// The places of everything on the stage, for one device, size and direction.
///
/// The design has a stage of a fixed size, drawn for English. It grows and
/// shrinks to fit, and Arabic mirrors it.
@immutable
class WelcomePlan {
  WelcomePlan({
    required this.mobile,
    required this.rtl,
    required this.size,
    this.side = 0,
    this.compact = false,
  }) : canvas = mobile ? const Size(342, 400) : const Size(600, 480);

  final bool mobile;
  final bool rtl;

  /// The whole stage, with the [side] margins that loose pieces may enter.
  final Size size;
  final double side;

  /// A small window of the computer.
  final bool compact;
  final Size canvas;

  static const double gap = 8;

  /// Kept for the words below the stage of the computer.
  double get _words => mobile ? 0 : 56;
  double get _width => size.width - side * 2;

  /// How much the stage of the design is enlarged.
  late final double factor = [
    _width * (mobile ? 1 : 0.86) / canvas.width,
    (size.height - _words) * (mobile ? 0.98 : 0.8) / canvas.height,
    mobile ? 1.2 : 1.35,
  ].reduce(math.min);

  late final Offset _origin = Offset(
    side + (_width - canvas.width * factor) / 2,
    (size.height - _words - canvas.height * factor) / 2,
  );

  Offset get center => size.center(Offset.zero);

  /// The middle of the pieces, which the words push up on the computer.
  Offset get heart =>
      _origin + Offset(canvas.width * factor / 2, canvas.height * factor / 2);

  Rect _place(Rect at) => Rect.fromLTWH(
    _origin.dx + (rtl ? canvas.width - at.right : at.left) * factor,
    _origin.dy + at.top * factor,
    at.width * factor,
    at.height * factor,
  );

  /// The place of a piece when all are gathered.
  Rect inPlace(WelcomePiece piece) => _place(design(piece));

  /// The same in the measures of the design.
  Rect design(WelcomePiece piece) {
    final (x, y, w, h) = (mobile ? _mobileCells : _desktopCells)[piece]!;
    final (columns, rows) = mobile ? (3, 4) : (4, 3);
    final cell = Size(
      (canvas.width - gap * (columns - 1)) / columns,
      (canvas.height - gap * (rows - 1)) / rows,
    );
    return Rect.fromLTWH(
      x * (cell.width + gap),
      y * (cell.height + gap),
      w * cell.width + (w - 1) * gap,
      h * cell.height + (h - 1) * gap,
    );
  }

  /// Where a piece floats before it is gathered.
  WelcomePose loose(WelcomePiece piece) {
    final (x, y, w, h, turn) = (mobile ? _mobileLoose : _desktopLoose)[piece]!;
    return WelcomePose(
      _place(Rect.fromLTWH(x, y, w, h)),
      turn: rtl ? -turn : turn,
    );
  }

  /// In the middle, where a piece that does not take part hides.
  WelcomePose hidden(WelcomePiece piece, double scale) {
    final size = design(piece).size;
    return WelcomePose(
      _place(
        Offset(
              (canvas.width - size.width) / 2,
              (canvas.height - size.height) / 2,
            ) &
            size,
      ),
      scale: scale,
    );
  }

  /// The stage shared by [count] pieces: two in a row, and an odd one first.
  List<Rect> shares(int count) {
    final rows = [if (count.isOdd) 1, for (var i = 0; i < count ~/ 2; i++) 2];
    final height = (canvas.height - gap * (rows.length - 1)) / rows.length;
    final half = (canvas.width - gap) / 2;
    return [
      for (final (y, many) in rows.indexed)
        for (var x = 0; x < many; x++)
          _place(
            Rect.fromLTWH(
              x * (half + gap),
              y * (height + gap),
              many == 1 ? canvas.width : half,
              height,
            ),
          ),
    ];
  }

  Rect get race =>
      _place(Rect.fromLTWH(0, 0, canvas.width, mobile ? 168 : 206));
  Rect get project {
    final top = mobile ? 256.0 : 296.0;
    return _place(Rect.fromLTWH(0, top, canvas.width, canvas.height - top));
  }

  Rect get friends =>
      Rect.fromLTRB(race.left, race.bottom, race.right, project.top);

  Rect get computer => _place(
    mobile
        ? const Rect.fromLTWH(0, 24, 276, 206)
        : const Rect.fromLTWH(0, 30, 470, 340),
  );
  Rect get computerPiece => _place(
    mobile
        ? const Rect.fromLTWH(74, 52, 184, 150)
        : const Rect.fromLTWH(122, 72, 316, 256),
  );
  Rect get phone => _place(
    mobile
        ? const Rect.fromLTWH(218, 112, 124, 248)
        : const Rect.fromLTWH(412, 130, 180, 340),
  );
  Rect get phonePiece => _place(
    mobile
        ? const Rect.fromLTWH(230, 142, 100, 130)
        : const Rect.fromLTWH(428, 172, 148, 170),
  );

  /// The sign of the internet keeps its own size.
  Rect get internet {
    const size = 56.0;
    final at = mobile ? const Offset(24, 280) : const Offset(40, 404);
    return _place(at & const Size.square(size)).topLeft &
        const Size.square(size);
  }

  // The circle of the end.

  /// The size of one service.
  late final double service = mobile
      ? math
            .min(_width * 0.2, size.height * 0.17)
            .clamp(42.0, 72.0)
            .roundToDouble()
      : (math.min(_width, size.height - 24) * 0.15)
            .clamp(72.0, 100.0)
            .roundToDouble();

  /// Too small for words.
  bool get bareServices => service < 48;

  late final Size orbit = () {
    final half = service / 2;
    if (mobile) {
      final rx = math.min(_width / 2 - half, 160.0);
      final ry = math.min(size.height / 2 - half - 4, math.max(rx, 150.0));
      return Size(rx, math.min(ry, rx * 1.06));
    }
    final r = [
      _width / 2 - half - 24,
      size.height / 2 - half - 16,
      270.0,
    ].reduce(math.min);
    return Size(r, r);
  }();

  /// The box of the plant when its size is 1.
  double plant({required bool short}) => mobile ? (short ? 148 : 200) : 300;

  /// How large the plant is inside the circle, so that no service passes over
  /// it.
  double plantInOrbit(double box) => math.min(
    1.04,
    (orbit.shortestSide - service * 0.62 - 10) * 2 / (box * 1.14),
  );

  static const _mobileCells = {
    WelcomePiece.tasks: (0, 0, 2, 1),
    WelcomePiece.training: (2, 0, 1, 1),
    WelcomePiece.worship: (0, 1, 1, 2),
    WelcomePiece.money: (1, 1, 2, 1),
    WelcomePiece.dates: (1, 2, 1, 1),
    WelcomePiece.reading: (2, 2, 1, 1),
    WelcomePiece.projects: (0, 3, 1, 1),
    WelcomePiece.habits: (1, 3, 2, 1),
  };
  static const _desktopCells = {
    WelcomePiece.tasks: (0, 0, 2, 1),
    WelcomePiece.training: (2, 0, 1, 1),
    WelcomePiece.worship: (3, 0, 1, 2),
    WelcomePiece.dates: (0, 1, 1, 1),
    WelcomePiece.money: (1, 1, 2, 1),
    WelcomePiece.projects: (0, 2, 1, 1),
    WelcomePiece.reading: (1, 2, 1, 1),
    WelcomePiece.habits: (2, 2, 2, 1),
  };
  static const Map<WelcomePiece, (double, double, double, double, double)>
  _mobileLoose = {
    WelcomePiece.tasks: (-20, 0, 152, 90, -9),
    WelcomePiece.training: (246, -14, 94, 98, 11),
    WelcomePiece.worship: (-28, 122, 92, 116, 8),
    WelcomePiece.money: (204, 118, 152, 88, -7),
    WelcomePiece.dates: (108, 106, 86, 92, 13),
    WelcomePiece.reading: (104, 226, 86, 92, -12),
    WelcomePiece.projects: (-10, 288, 108, 92, -6),
    WelcomePiece.habits: (214, 262, 154, 88, 9),
  };
  static const Map<WelcomePiece, (double, double, double, double, double)>
  _desktopLoose = {
    WelcomePiece.tasks: (-20, -20, 220, 120, -9),
    WelcomePiece.training: (424, 4, 140, 140, 11),
    WelcomePiece.worship: (-60, 170, 130, 150, 8),
    WelcomePiece.money: (388, 164, 230, 116, -7),
    WelcomePiece.dates: (196, 112, 120, 120, 13),
    WelcomePiece.reading: (200, 270, 126, 126, -12),
    WelcomePiece.projects: (-10, 370, 160, 120, -6),
    WelcomePiece.habits: (400, 330, 230, 112, 9),
  };

  @override
  bool operator ==(Object other) =>
      other is WelcomePlan &&
      other.mobile == mobile &&
      other.rtl == rtl &&
      other.size == size &&
      other.side == side &&
      other.compact == compact;

  @override
  int get hashCode => Object.hash(mobile, rtl, size, side, compact);
}
