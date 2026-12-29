import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_faces.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';
import 'package:namaa/core/welcome/stage/welcome_names.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_world.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The mark of Namaa, alive: it grows, leans and sways.
class WelcomePlant extends StatelessWidget {
  const WelcomePlant({super.key, required this.world});

  final WelcomeWorld world;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final ink = NamaaPlantInk.of(NamaaColors.of(context));
    final plant = world.plant;
    return ListenableBuilder(
      listenable: plant,
      builder: (context, _) => Positioned.fromRect(
        rect: Rect.fromCircle(center: world.plan.center, radius: plant.box / 2),
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: AnimatedScale(
              scale: plant.shown ? 1 : 0.5,
              duration: NamaaMotion.of(context, NamaaMotion.morphEnter),
              curve: NamaaMotion.easeMorph,
              child: AnimatedOpacity(
                opacity: plant.shown ? 1 : 0,
                duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                child: Transform(
                  alignment: FractionalOffset(
                    NamaaPlant.foot.dx,
                    NamaaPlant.foot.dy,
                  ),
                  transform: Matrix4.translationValues(0, -plant.rise, 0)
                    ..scaleByDouble(plant.scale, plant.scale, 1, 1),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      // Its parts grow one by one, and then they are one shape.
                      painter: plant.awake || still
                          ? NamaaPlantPainter(pose: plant.pose, ink: ink)
                          : NamaaMarkPainter(
                              animation: plant.grown,
                              still: false,
                              fades: false,
                              upper: ink.light,
                              lower: ink.dark,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The eight services round the plant, and the thin line they go on.
class WelcomeServices extends StatelessWidget {
  const WelcomeServices({super.key, required this.world, required this.state});

  final WelcomeWorld world;
  final WelcomeState state;

  @override
  Widget build(BuildContext context) {
    if (state.scene != WelcomeScene.end) return const SizedBox.shrink();
    final colors = NamaaColors.of(context);
    final plan = world.plan, orbit = world.orbit;
    final size = plan.service;
    final children = [
      for (final piece in WelcomePiece.numbered)
        RepaintBoundary(child: _service(context, piece, size)),
    ];
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ListenableBuilder(
          listenable: orbit,
          builder: (context, _) => Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fromRect(
                rect: Rect.fromCenter(
                  center: plan.center,
                  width: plan.orbit.width * 2,
                  height: plan.orbit.height * 2,
                ),
                child: WelcomeTurn(
                  on: !state.leaving,
                  ms: 640,
                  builder: (context, t) => _LineAppears(
                    shown: t,
                    child: CustomPaint(
                      painter: _OrbitPainter(colors.softPress),
                    ),
                  ),
                ),
              ),
              for (final (i, service) in orbit.services.indexed)
                Positioned(
                  left: 0,
                  top: 0,
                  width: size,
                  height: size,
                  child: Transform.translate(
                    offset: service.at - Offset(size / 2, size / 2),
                    child: Transform.scale(
                      scale: service.scale,
                      child: Opacity(
                        opacity: service.opacity.clamp(0.0, 1.0),
                        child: children[i],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _service(BuildContext context, WelcomePiece piece, double size) {
    final colors = NamaaColors.of(context);
    final bare = world.plan.bareServices;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.fill,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: bare ? 0 : size * 0.04,
        children: [
          NamaaIcon(
            piece.icon,
            size: size * (bare ? 0.5 : 0.4),
            color: colors.text,
          ),
          if (!bare)
            Text(
              piece.name(NamaaStrings.of(context)),
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: NamaaText.family,
                fontSize: math.max(12, size * 0.175),
                height: 1.5,
                fontWeight: FontWeight.w500,
                leadingDistribution: TextLeadingDistribution.even,
                color: colors.text,
              ),
            ),
        ],
      ),
    );
  }
}

/// The line comes 1500 after the scene opens.
class _LineAppears extends StatelessWidget {
  const _LineAppears({required this.shown, required this.child});

  final double shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(begin: 0, end: 1),
    duration: NamaaMotion.of(context, const Duration(milliseconds: 2140)),
    curve: const Interval(1500 / 2140, 1, curve: Curves.ease),
    builder: (context, t, child) => Opacity(opacity: t * shown, child: child),
    child: child,
  );
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawOval(
    (Offset.zero & size).deflate(0.5),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );

  @override
  bool shouldRepaint(_OrbitPainter old) => old.color != color;
}

/// The drawn computer and the drawn phone of the scene without internet.
class WelcomeDevice extends StatelessWidget {
  const WelcomeDevice({
    super.key,
    required this.world,
    required this.shown,
    required this.computer,
  });

  final WelcomeWorld world;
  final bool shown;
  final bool computer;

  static const _icons = [
    WelcomePiece.tasks,
    WelcomePiece.training,
    WelcomePiece.worship,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final plan = world.plan, f = plan.factor;
    final box = computer ? plan.computer : plan.phone;
    // Inside the line of its edge.
    final side = (box.width - 2) * 0.2;
    Widget part({double? top, double? bottom, double? height}) =>
        PositionedDirectional(
          start: 10,
          width: side,
          top: top,
          bottom: bottom,
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.fill,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
    return Positioned.fromRect(
      rect: box,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: AnimatedOpacity(
            opacity: shown ? 1 : 0,
            duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
            child: Container(
              decoration: BoxDecoration(
                color: colors.bg,
                border: Border.all(color: colors.line),
                borderRadius: BorderRadius.circular(
                  computer ? NamaaRadius.md : 36,
                ),
              ),
              child: Stack(
                children: computer
                    ? [
                        part(top: 10, height: 16),
                        part(top: 34, bottom: 44),
                        part(bottom: 10, height: 24),
                        PositionedDirectional(
                          start: 10,
                          width: side,
                          top: 34,
                          bottom: 44,
                          child: _iconsOf(colors, f, plan.mobile),
                        ),
                      ]
                    : [
                        Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            margin: const EdgeInsets.only(top: 10),
                            width: 32,
                            height: 8,
                            decoration: BoxDecoration(
                              color: colors.softPress,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 14 * f,
                          height: (plan.mobile ? 56 : 76) * f,
                          child: _iconsOf(colors, f, plan.mobile),
                        ),
                      ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconsOf(NamaaColors colors, double f, bool mobile) {
    final size = (mobile ? 21 : 28) * f;
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        runAlignment: WrapAlignment.center,
        spacing: 5 * f,
        runSpacing: 5 * f,
        children: [
          for (final (i, piece) in _icons.indexed)
            WelcomeTurn(
              on: shown,
              wait: 700 + i * 60,
              builder: (context, t) => Transform.scale(
                scale: t,
                child: Container(
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.text,
                    borderRadius: BorderRadius.circular((mobile ? 7 : 9) * f),
                  ),
                  child: NamaaIcon(
                    piece.icon,
                    size: size * 0.66,
                    color: colors.bg,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The sign that cuts the internet of the scene, and brings it back.
class WelcomeInternet extends StatelessWidget {
  const WelcomeInternet({super.key, required this.parts, required this.state});

  final WelcomeParts parts;
  final WelcomeState state;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    final shown = state.scene == WelcomeScene.offline;
    final online = state.online, waiting = state.waiting;
    final counts = !online && waiting > 0;
    return Positioned(
      left: parts.world.plan.internet.left - 40,
      top: parts.world.plan.internet.top,
      width: parts.world.plan.internet.width + 80,
      child: IgnorePointer(
        ignoring: !shown,
        child: ExcludeSemantics(
          excluding: !shown,
          child: AnimatedOpacity(
            opacity: shown ? 1 : 0,
            duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                NamaaPressable(
                  key: parts.internet,
                  onTap: () => parts.cubit.setOnline(!state.online),
                  enabled: shown,
                  label: strings.welcomeInternetLabel,
                  toggled: online,
                  scale: 0.94,
                  builder: (context, press) => WelcomeTurn(
                    on: online,
                    builder: (context, t) => _sign(colors, t, counts, waiting),
                  ),
                ),
                ExcludeSemantics(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      for (final (on, words) in [
                        (!online, strings.welcomeOffline),
                        (online, strings.welcomeOnline),
                      ])
                        AnimatedOpacity(
                          opacity: on ? 1 : 0,
                          duration: NamaaMotion.of(
                            context,
                            NamaaMotion.fastEnter,
                          ),
                          child: Text(
                            words,
                            maxLines: 1,
                            style: WelcomeText.piece.copyWith(
                              fontWeight: FontWeight.w400,
                              color: colors.text2,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sign(NamaaColors colors, double t, bool counts, int waiting) {
    final color = Color.lerp(colors.text, colors.bg, t)!;
    Widget icon(IconData icon, double shown, double from) => Opacity(
      opacity: shown,
      child: Transform.translate(
        offset: Offset(0, from * (1 - shown)),
        child: NamaaIcon(icon, size: NamaaIconSize.tile, color: color),
      ),
    );
    return SizedBox.square(
      dimension: 56,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (counts) const Positioned.fill(child: _Calling()),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.lerp(colors.fill, colors.text, t),
              ),
            ),
          ),
          icon(PhosphorIconsLight.wifiSlash, 1 - t, -8),
          icon(PhosphorIconsLight.wifiHigh, t, 8),
          PositionedDirectional(
            top: -8,
            end: -8,
            child: WelcomeTurn(
              on: counts,
              builder: (context, t) => Transform.scale(
                scale: t,
                child: Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.text,
                    border: Border.all(color: colors.bg, width: 2),
                  ),
                  child: Text(
                    '${math.max(1, waiting)}',
                    textScaler: TextScaler.noScaling,
                    style: WelcomeText.count.copyWith(
                      height: 1,
                      color: colors.bg,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A ring that leaves the sign again and again while something waits.
class _Calling extends StatefulWidget {
  const _Calling();

  @override
  State<_Calling> createState() => _CallingState();
}

class _CallingState extends State<_Calling>
    with SingleTickerProviderStateMixin {
  late final _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _ring.reset() : _ring.repeat();
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = NamaaColors.of(context).text;
    return AnimatedBuilder(
      animation: _ring,
      builder: (context, _) {
        final t = NamaaMotion.easeEnter.transform(_ring.value);
        return Transform.scale(
          scale: 1 + 0.5 * t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.7 * (1 - t))),
            ),
          ),
        );
      },
    );
  }
}

/// The friends to race with.
class WelcomeFriends extends StatelessWidget {
  const WelcomeFriends({super.key, required this.parts, required this.state});

  final WelcomeParts parts;
  final WelcomeState state;

  static const double _size = 72;

  @override
  Widget build(BuildContext context) {
    final shown = state.scene == WelcomeScene.friends;
    final room = parts.world.plan.friends;
    return Positioned(
      // Its pieces may be narrower than the row.
      left: 0,
      width: parts.world.plan.size.width,
      top: room.center.dy - _size / 2,
      height: _size,
      child: IgnorePointer(
        ignoring: !shown,
        child: ExcludeSemantics(
          excluding: !shown,
          child: WelcomeTurn(
            on: shown,
            wait: shown ? 200 : 0,
            curve: Curves.ease,
            builder: (context, t) => Opacity(
              opacity: t,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 16,
                children: [
                  for (final (i, friend) in WelcomeRacer.friends.indexed)
                    _friend(context, friend, i + 1, shown),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _friend(
    BuildContext context,
    WelcomeRacer friend,
    int number,
    bool shown,
  ) {
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    final on = state.friends.contains(friend);
    return NamaaPressable(
      onTap: () => parts.cubit.befriend(friend),
      enabled: shown,
      label: friend.name(strings),
      toggled: on,
      scale: 1,
      radius: NamaaRadius.row,
      builder: (context, press) => SizedBox.square(
        dimension: _size,
        child: WelcomeTurn(
          on: on,
          builder: (context, t) => Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    AnimatedScale(
                      scale: press.pressed ? 0.92 : 1,
                      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                      curve: NamaaMotion.easeEnter,
                      child: Container(
                        key: parts.avatars[friend],
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color.lerp(colors.fill, colors.text, t),
                        ),
                        child: Text(
                          friend.initial(strings),
                          textScaler: TextScaler.noScaling,
                          style: NamaaText.label.copyWith(
                            height: 1,
                            color: Color.lerp(colors.text, colors.bg, t),
                          ),
                        ),
                      ),
                    ),
                    Text(
                      friend.name(strings),
                      maxLines: 1,
                      textScaler: MediaQuery.textScalerOf(context)
                          .clamp(maxScaleFactor: 1.2),
                      style: WelcomeText.friend.copyWith(
                        color: Color.lerp(colors.text2, colors.text, t),
                      ),
                    ),
                  ],
                ),
              ),
              PositionedDirectional(
                top: 0,
                end: 10,
                child: _badge(colors, number, t),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(NamaaColors colors, int number, double t) => Container(
    width: NamaaSize.badge,
    height: NamaaSize.badge,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: colors.bg,
      border: Border.all(color: colors.line),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        if (parts.cubit.mobile)
          _icon(PhosphorIconsLight.plus, 1 - t, colors)
        else
          Opacity(
            opacity: 1 - t,
            child: Text(
              '$number',
              textScaler: TextScaler.noScaling,
              style: WelcomeText.count.copyWith(
                height: 1,
                fontWeight: FontWeight.w400,
                color: colors.text2,
              ),
            ),
          ),
        _icon(PhosphorIconsLight.check, t, colors),
      ],
    ),
  );

  Widget _icon(IconData icon, double shown, NamaaColors colors) => Opacity(
    opacity: shown,
    child: Transform.rotate(
      angle: -math.pi / 2 * (1 - shown),
      child: Transform.scale(
        scale: 0.4 + 0.6 * shown,
        child: NamaaIcon(icon, size: 12, color: colors.text),
      ),
    ),
  );
}

/// The hand that does the scene for a person who has not tried it.
class WelcomeHandView extends StatefulWidget {
  const WelcomeHandView({super.key, required this.parts, required this.hand});

  final WelcomeParts parts;
  final WelcomeHand? hand;

  @override
  State<WelcomeHandView> createState() => _WelcomeHandViewState();
}

class _WelcomeHandViewState extends State<WelcomeHandView>
    with SingleTickerProviderStateMixin {
  late final _glide = AnimationController(vsync: this, value: 1);
  Offset _from = Offset.zero, _to = Offset.zero;

  Offset get _at =>
      Offset.lerp(_from, _to, NamaaMotion.easeSpread.transform(_glide.value))!;

  @override
  void didUpdateWidget(WelcomeHandView old) {
    super.didUpdateWidget(old);
    final hand = widget.hand;
    if (hand == null || hand == old.hand) return;
    final before = old.hand;
    if (before != null && before.spot == hand.spot && !before.pulls) return;
    final spot = widget.parts.middleOfSpot(hand.spot);
    if (spot == null) return;
    if (before == null || before.pulls) {
      _from = _to = spot;
      _glide.value = 1;
    } else {
      _from = _at;
      _to = spot;
      _glide
        ..duration = hand.glide
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _glide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hand = widget.hand;
    final pulled = hand != null && hand.pulls
        ? widget.parts.world.pieces[hand.spot]
        : null;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedOpacity(
          opacity: hand == null ? 0 : 1,
          duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
          child: AnimatedBuilder(
            animation: Listenable.merge([_glide, ?pulled]),
            builder: (context, child) => Transform.translate(
              offset: pulled?.pose.rect.center ?? _at,
              child: child,
            ),
            child: _shape(context, hand?.pressed ?? false),
          ),
        ),
      ),
    );
  }

  Widget _shape(BuildContext context, bool pressed) {
    final colors = NamaaColors.of(context);
    if (widget.parts.cubit.mobile) {
      return Align(
        alignment: Alignment.topLeft,
        child: Transform.translate(
          offset: const Offset(-22, -22),
          child: AnimatedScale(
            scale: pressed ? 0.74 : 1,
            duration: NamaaMotion.fastEnter,
            child: AnimatedContainer(
              duration: NamaaMotion.fastEnter,
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.text.withValues(alpha: pressed ? 0.34 : 0.16),
                border: Border.all(
                  color: colors.text.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Align(
      alignment: Alignment.topLeft,
      child: Transform.translate(
        offset: const Offset(-4, -3),
        child: AnimatedScale(
          scale: pressed ? 0.84 : 1,
          alignment: Alignment.topLeft,
          duration: const Duration(milliseconds: 120),
          child: Icon(
            PhosphorIconsLight.cursor,
            size: NamaaIconSize.tile,
            color: colors.text,
            textDirection: TextDirection.ltr,
            shadows: [
              Shadow(color: colors.bg, blurRadius: 1),
              const Shadow(
                color: Color(0x47000000),
                offset: Offset(0, 3),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Draws what comes and goes over the stage: the seed, rings, leaves and the
/// marks that fly between the devices.
class WelcomeSparksPainter extends CustomPainter {
  WelcomeSparksPainter(this.world, this.colors)
    : super(repaint: world.sparksChanged);

  final WelcomeWorld world;
  final NamaaColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    for (final spark in world.sparks) {
      final t = (world.now - spark.start) / spark.length;
      if (t < 0 || t > 1) continue;
      switch (spark) {
        case WelcomeSeed():
          _seed(canvas, spark, t);
        case WelcomeRing():
          paintNamaaRing(
            canvas,
            spark.at,
            t: t,
            grows: spark.grows,
            color: colors.text,
          );
        case WelcomeLeaf():
          _leaf(canvas, spark, t);
        case WelcomeDot():
          _dot(canvas, spark, t);
      }
    }
  }

  void _seed(Canvas canvas, WelcomeSeed seed, double t) {
    double leg(double from, double to) =>
        ((t - from) / (to - from)).clamp(0.0, 1.0);
    final double y, opacity, width, height;
    if (t < 0.15) {
      final u = WelcomeCurves.falls.transform(leg(0, 0.15));
      (y, opacity, width, height) = (-0.62 + 0.02 * u, u, 1, 1);
    } else if (t < 0.72) {
      final u = WelcomeCurves.falls.transform(leg(0.15, 0.72));
      (y, opacity, width, height) = (-0.6 * (1 - u), 1, 1, 1);
    } else if (t < 0.82) {
      final u = leg(0.72, 0.82);
      (y, opacity, width, height) = (0, 1, 1 + 0.5 * u, 1 - 0.5 * u);
    } else {
      final u = leg(0.82, 1);
      (y, opacity, width, height) = (0, 1 - u, 1.5 - 0.9 * u, 0.5 - 0.2 * u);
    }
    canvas
      ..save()
      ..translate(seed.ground.dx, seed.ground.dy + y * seed.fall)
      ..scale(width, height)
      ..drawRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTWH(-7, -9, 14, 18),
          topLeft: const Radius.elliptical(7, 10.8),
          topRight: const Radius.elliptical(7, 10.8),
          bottomLeft: const Radius.elliptical(7, 7.2),
          bottomRight: const Radius.elliptical(7, 7.2),
        ),
        Paint()..color = colors.text.withValues(alpha: opacity),
      )
      ..restore();
  }

  void _leaf(Canvas canvas, WelcomeLeaf leaf, double t) {
    final color = [colors.text, colors.line, colors.softPress][leaf.color];
    final scale = math.min(1.0, t * 10);
    canvas
      ..save()
      ..translate(
        leaf.at.dx + leaf.by.dx * t,
        leaf.at.dy + leaf.by.dy * t + 260 * t * t,
      )
      ..rotate(leaf.turn * t * math.pi / 180)
      ..scale(scale)
      ..drawRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTWH(-4, -7, 8, 14),
          topLeft: const Radius.circular(8),
          bottomRight: const Radius.circular(8),
        ).scaleRadii(),
        Paint()..color = color.withValues(alpha: t > 0.7 ? (1 - t) / 0.3 : 1),
      )
      ..restore();
  }

  void _dot(Canvas canvas, WelcomeDot dot, double t) {
    final q = WelcomeCurves.flies.transform(t), m = 1 - q;
    final top = Offset(
      (dot.from.dx + dot.to.dx) / 2,
      math.min(dot.from.dy, dot.to.dy) - 46,
    );
    final at = dot.from * (m * m) + top * (2 * m * q) + dot.to * (q * q);
    final scale = q < 0.1 ? q * 10 : (q > 0.92 ? 0.6 : 1.0);
    canvas.drawCircle(at, 6 * scale, Paint()..color = colors.text);
  }

  @override
  bool shouldRepaint(WelcomeSparksPainter old) =>
      old.world != world || old.colors != colors;
}
