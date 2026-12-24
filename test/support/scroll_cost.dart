import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The device copies the whole screen this many times in a frame, at most:
/// for the veil behind the clock, for the pieces of the top bar together, and
/// for the dock.
const mostScreenCopies = 3;

/// The scroll view, its scrollbar and what holds the content. The content
/// itself only moves: forty rows would be hundreds.
const mostPainted = 20;

typedef ScrollCost = ({int copies, double painted});

/// Drags [page] past the point where its bar turns to glass, then counts what
/// one more frame of the drag costs.
Future<ScrollCost> scrollCost(WidgetTester tester, Finder page) async {
  final finger = await tester.startGesture(tester.getCenter(page));
  for (var i = 0; i < 12; i++) {
    await finger.moveBy(const Offset(0, -10));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pump(const Duration(seconds: 1));
  const frames = 5;
  final painted = await paintedIn(() async {
    for (var i = 0; i < frames; i++) {
      await finger.moveBy(const Offset(0, -4));
      await tester.pump(const Duration(milliseconds: 16));
    }
  });
  final filters = _filters(tester.binding.renderViews.first.debugLayer);
  // Filters with the same key read one copy.
  final copies = {for (final filter in filters) filter.backdropKey ?? filter};
  await finger.up();
  await tester.pump(const Duration(seconds: 2));
  return (copies: copies.length, painted: painted.length / frames);
}

/// Everything that is drawn again while [run] runs.
Future<List<RenderObject>> paintedIn(Future<void> Function() run) async {
  final painted = <RenderObject>[];
  debugOnProfilePaint = painted.add;
  try {
    await run();
  } finally {
    debugOnProfilePaint = null;
  }
  return painted;
}

List<BackdropFilterLayer> _filters(Layer? layer) => [
  if (layer is BackdropFilterLayer) layer,
  if (layer is ContainerLayer)
    for (var child = layer.firstChild; child != null; child = child.nextSibling)
      ..._filters(child),
];
