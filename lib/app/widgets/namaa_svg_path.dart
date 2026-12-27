import 'dart:ui';

/// Turns SVG path data into a [Path]. Covers the commands our icons use:
/// M, L, H, V, C, Q, A and Z, absolute and relative.
Path namaaSvgPath(String data) {
  final path = Path();
  final tokens = RegExp(r'[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)')
      .allMatches(data)
      .map((m) => m[0]!)
      .toList();
  var at = Offset.zero;
  var start = Offset.zero;
  var i = 0;
  var command = '';

  double number() => double.parse(tokens[i++]);
  Offset point(Offset from) => from + Offset(number(), number());

  while (i < tokens.length) {
    if (RegExp('[a-zA-Z]').hasMatch(tokens[i])) command = tokens[i++];
    final upper = command.toUpperCase();
    final from = command == upper ? Offset.zero : at;
    switch (upper) {
      case 'M':
        at = start = point(from);
        path.moveTo(at.dx, at.dy);
        // More pairs after a move are lines.
        command = command == 'M' ? 'L' : 'l';
      case 'L':
        at = point(from);
        path.lineTo(at.dx, at.dy);
      case 'H':
        at = Offset(from.dx + number(), at.dy);
        path.lineTo(at.dx, at.dy);
      case 'V':
        at = Offset(at.dx, from.dy + number());
        path.lineTo(at.dx, at.dy);
      case 'C':
        final a = point(from), b = point(from);
        at = point(from);
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, at.dx, at.dy);
      case 'Q':
        final a = point(from);
        at = point(from);
        path.quadraticBezierTo(a.dx, a.dy, at.dx, at.dy);
      case 'A':
        final radius = Radius.elliptical(number(), number());
        final rotation = number();
        final large = number() == 1;
        final clockwise = number() == 1;
        at = point(from);
        path.arcToPoint(
          at,
          radius: radius,
          rotation: rotation,
          largeArc: large,
          clockwise: clockwise,
        );
      case 'Z':
        path.close();
        at = start;
      default:
        throw FormatException('Unknown path command $command', data);
    }
  }
  return path;
}
