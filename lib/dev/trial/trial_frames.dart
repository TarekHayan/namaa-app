import 'dart:developer';
import 'dart:ui';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:namaa/dev/trial/trial_data.dart';

/// Times the frames of every scroll, so that a phone without a cable can tell
/// how smooth it is. It draws nothing while the page moves.
class TrialFrames extends StatefulWidget {
  const TrialFrames({super.key, required this.child});

  final Widget child;

  static final FrameLog log = FrameLog();

  @override
  State<TrialFrames> createState() => _TrialFramesState();
}

class _TrialFramesState extends State<TrialFrames> {
  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_add);
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_add);
    super.dispose();
  }

  void _add(List<FrameTiming> timings) {
    for (final frame in timings) {
      TrialFrames.log.add(
        at: frame.timestampInMicroseconds(FramePhase.buildStart),
        build: frame.buildDuration,
        raster: frame.rasterDuration,
      );
    }
  }

  bool _onScroll(ScrollNotification note) {
    if (note is ScrollStartNotification) TrialFrames.log.start(Timeline.now);
    if (note is ScrollUpdateNotification) {
      TrialFrames.log.screen(View.of(context).display.refreshRate);
    }
    if (note is ScrollEndNotification) TrialFrames.log.end(Timeline.now);
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener(onNotification: _onScroll, child: widget.child);
}

/// The frames of the scrolls since the last [clear].
class FrameLog {
  final List<(int, int?)> _scrolls = [];
  final List<({int at, Duration build, Duration raster})> _frames = [];

  /// Enough for half a minute at 120 frames a second.
  static const int _most = 3600;

  /// The fastest that the screen was during the scrolls. A phone slows its
  /// screen down when nothing moves, so asking later gives another number.
  double? get rate => _rate;
  double? _rate;

  void screen(double rate) {
    if (rate > (_rate ?? 0)) _rate = rate;
  }

  void start(int now) {
    end(now);
    _scrolls.add((now, null));
  }

  void end(int now) {
    if (_scrolls.isEmpty || _scrolls.last.$2 != null) return;
    _scrolls.last = (_scrolls.last.$1, now);
  }

  /// The device tells about its frames up to a second late.
  void add({
    required int at,
    required Duration build,
    required Duration raster,
  }) {
    if (_frames.length == _most) _frames.removeAt(0);
    _frames.add((at: at, build: build, raster: raster));
  }

  void clear() {
    _rate = null;
    _scrolls.clear();
    _frames.clear();
  }

  /// [rate] is the number of frames that the screen shows in a second.
  FrameSummary read(double rate) {
    final room = Duration(microseconds: (1000000 / rate).round());
    final frames = [
      for (final frame in _frames)
        if (_scrolls.any(
          (s) => frame.at >= s.$1 && (s.$2 == null || frame.at <= s.$2!),
        ))
          frame,
    ];
    final raster = [for (final f in frames) f.raster]..sort();
    final gaps = [for (final scroll in _scrolls) ..._gaps(scroll, frames)]
      ..sort();
    Duration at(double part) => raster.isEmpty
        ? Duration.zero
        : raster[((raster.length - 1) * part).round()];
    return FrameSummary(
      rate: rate.round(),
      frames: frames.length,
      late: frames.where((f) => f.build > room || f.raster > room).length,
      usual: at(0.5),
      slow: at(0.99),
      speed: gaps.isEmpty ? null : (1000000 / gaps[gaps.length ~/ 2]).round(),
    );
  }

  /// The time from each frame of [scroll] to the next.
  static Iterable<int> _gaps(
    (int, int?) scroll,
    List<({int at, Duration build, Duration raster})> frames,
  ) sync* {
    int? last;
    for (final frame in frames) {
      if (frame.at < scroll.$1) continue;
      if (scroll.$2 != null && frame.at > scroll.$2!) return;
      if (last != null && frame.at > last) yield frame.at - last;
      last = frame.at;
    }
  }
}

@immutable
class FrameSummary {
  const FrameSummary({
    required this.rate,
    required this.frames,
    required this.late,
    required this.usual,
    required this.slow,
    required this.speed,
  });

  final int rate;
  final int frames;

  /// Took longer than the screen waits for one frame.
  final int late;

  /// The time to draw half of the frames, and all but one in a hundred.
  final Duration usual;
  final Duration slow;

  /// The number of frames that the app really drew in a second. A phone can
  /// have a fast screen and still hold the app back.
  final int? speed;

  /// Impeller, and not Skia, draws the app. Windows, Linux and Macs with an
  /// Intel chip use Skia: see `docs/adr/0004-desktops-draw-with-skia.md`.
  static bool get newEngine => ImageFilter.isShaderFilterSupported;

  static String _ms(Duration time) =>
      (time.inMicroseconds / 1000).toStringAsFixed(1);

  String of(BuildContext context) => frames == 0
      ? tr(
          context,
          'اعمل سكرول الأول، وبعد ثانية دوس هنا',
          'Scroll first, then press here after a second',
        )
      : tr(
          context,
          'اتأخر $late من $frames. الرسم ${_ms(usual)}، والأبطأ '
              '${_ms(slow)} مللي. السرعة ${speed ?? '-'}، والشاشة $rate، '
              'والمحرك ${newEngine ? 'الجديد' : 'القديم'}',
          '$late of $frames late. Drawing ${_ms(usual)}, slowest '
              '${_ms(slow)} ms. Speed ${speed ?? '-'}, screen $rate, '
              '${newEngine ? 'new' : 'old'} engine',
        );
}
