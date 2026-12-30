import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_extras.dart';
import 'package:namaa/core/welcome/stage/welcome_plan.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_tile.dart';
import 'package:namaa/core/welcome/stage/welcome_world.dart';

/// Where the story plays. Both designs use it: [WelcomePlan] says where things
/// are in each.
class WelcomeStage extends StatefulWidget {
  const WelcomeStage({
    super.key,
    required this.state,
    this.side = 0,
    this.short = false,
    this.compact = false,
  });

  final WelcomeState state;

  /// Margins of the page inside the stage, for loose pieces.
  final double side;

  /// A phone with little height.
  final bool short;

  /// A small window of the computer.
  final bool compact;

  @override
  State<WelcomeStage> createState() => _WelcomeStageState();
}

class _WelcomeStageState extends State<WelcomeStage> {
  WelcomePlan? _plan;

  void _fit(WelcomeWorld world, Size size) {
    final plan = WelcomePlan(
      mobile: WelcomeScope.of(context).cubit.mobile,
      rtl: Directionality.of(context) == TextDirection.rtl,
      size: size,
      side: widget.side,
      compact: widget.compact,
    );
    final before = _plan;
    if (plan == before) return;
    _plan = plan;
    if (before != null && before.size == size && before.rtl != plan.rtl) {
      world.turn(plan);
    } else {
      world.fit(plan, short: widget.short);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parts = WelcomeScope.of(context), world = parts.world;
    final colors = NamaaColors.of(context);
    final state = widget.state;
    final offline = state.scene == WelcomeScene.offline;
    return MediaQuery.withClampedTextScaling(
      // The pieces have their own size, so large words only grow a little.
      maxScaleFactor: 1.3,
      child: _StillFade(
        round: state.round,
        child: LayoutBuilder(
          key: parts.stage,
          builder: (context, box) {
            _fit(world, box.biggest);
            return ValueListenableBuilder(
              valueListenable: world.held,
              builder: (context, held, _) {
                Widget tile(WelcomePiece piece) =>
                    WelcomeTile(piece, key: ValueKey(piece), state: state);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: WelcomeServices(world: world, state: state),
                    ),
                    WelcomePlant(world: world),
                    WelcomeDevice(world: world, shown: offline, computer: true),
                    for (final piece in WelcomePiece.values)
                      if (piece != WelcomePiece.tasks && piece != held)
                        tile(piece),
                    WelcomeTile(
                      WelcomePiece.tasks,
                      key: const ValueKey('second'),
                      state: state,
                      second: true,
                    ),
                    WelcomeDevice(
                      world: world,
                      shown: offline,
                      computer: false,
                    ),
                    if (held != WelcomePiece.tasks) tile(WelcomePiece.tasks),
                    WelcomeFriends(parts: parts, state: state),
                    WelcomeInternet(parts: parts, state: state),
                    _Place(world: world, piece: held),
                    if (held != null) tile(held),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: WelcomeSparksPainter(world, colors),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: WelcomeHandView(parts: parts, hand: state.hand),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// With less motion a scene only fades in, and only on the stage: the words and
/// the buttons around it stay as they are.
class _StillFade extends StatefulWidget {
  const _StillFade({required this.round, required this.child});

  final int round;
  final Widget child;

  @override
  State<_StillFade> createState() => _StillFadeState();
}

class _StillFadeState extends State<_StillFade>
    with SingleTickerProviderStateMixin {
  late final _shown = AnimationController(
    vsync: this,
    duration: NamaaMotion.fastEnter,
    value: 1,
    // Flutter would cut it short, just when it is all that moves.
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void didUpdateWidget(_StillFade old) {
    super.didUpdateWidget(old);
    if (old.round != widget.round && MediaQuery.disableAnimationsOf(context)) {
      _shown.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _shown, child: widget.child);
}

/// The place that waits for the piece that is dragged.
class _Place extends StatefulWidget {
  const _Place({required this.world, required this.piece});

  final WelcomeWorld world;
  final WelcomePiece? piece;

  @override
  State<_Place> createState() => _PlaceState();
}

class _PlaceState extends State<_Place> {
  Rect _at = Rect.zero;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    if (widget.piece case final piece?) _at = widget.world.plan.inPlace(piece);
    return Positioned.fromRect(
      rect: _at,
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: widget.piece == null ? 0 : 1,
          duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
          child: ValueListenableBuilder(
            valueListenable: widget.world.near,
            builder: (context, near, _) => NamaaSurface(
              line: near ? colors.text : colors.line,
              dashed: !near,
              corners: BorderRadius.circular(NamaaRadius.md),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}
