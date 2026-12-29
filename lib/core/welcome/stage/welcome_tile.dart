import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/core/welcome/logic/welcome_cubit.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_faces.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';
import 'package:namaa/core/welcome/stage/welcome_names.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_world.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Puts [child] where [body] is.
class WelcomeBodyView extends StatelessWidget {
  const WelcomeBodyView({super.key, required this.body, required this.child});

  final WelcomeBody body;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: body,
    child: RepaintBoundary(child: child),
    builder: (context, child) {
      final pose = body.pose, size = pose.rect.size;
      return Positioned(
        left: 0,
        top: 0,
        width: size.width,
        height: size.height,
        // Outermost, or a touch would miss the piece where it is drawn.
        child: Transform(
          transform:
              Matrix4.translationValues(
                  pose.rect.center.dx,
                  pose.rect.center.dy,
                  0,
                )
                ..rotateZ(pose.turn * math.pi / 180)
                ..scaleByDouble(
                  pose.scale * body.landing,
                  pose.scale * body.landing,
                  1,
                  1,
                )
                ..translateByDouble(-size.width / 2, -size.height / 2, 0, 1),
          child: Offstage(
            offstage: body.opacity == 0,
            child: Opacity(opacity: body.opacity, child: child),
          ),
        ),
      );
    },
  );
}

/// One piece of the stage, in every scene: loose, chosen, a race, or tasks on a
/// device.
class WelcomeTile extends StatelessWidget {
  const WelcomeTile(
    this.piece, {
    super.key,
    required this.state,
    this.second = false,
  });

  final WelcomePiece piece;
  final WelcomeState state;

  /// The tasks on the drawn computer.
  final bool second;

  static const double _corner = NamaaRadius.md;

  bool get _choosing => state.scene == WelcomeScene.choose;
  bool get _racing =>
      state.scene == WelcomeScene.friends && piece == WelcomePiece.training;
  bool get _shared =>
      state.scene == WelcomeScene.friends && piece == WelcomePiece.tasks;

  /// The tasks on the device of the user.
  bool _mine(bool mobile) =>
      state.scene == WelcomeScene.offline &&
      piece == WelcomePiece.tasks &&
      second != mobile;

  VoidCallback? _action(WelcomeParts parts) {
    final cubit = parts.cubit;
    if (state.loose.contains(piece)) return () => cubit.place(piece);
    if (_choosing) {
      return state.onlyChosen && !state.chosen.contains(piece)
          ? null
          : () => cubit.choose(piece);
    }
    if (_racing) return cubit.run;
    if (_shared) {
      final next = state.project.indexOf(false);
      return () => next < 0 ? null : cubit.tickProject(next);
    }
    if (_mine(cubit.mobile)) {
      final next = state.here.indexOf(false);
      return () => cubit.tick(next < 0 ? 2 : next);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final parts = WelcomeScope.of(context);
    final strings = NamaaStrings.of(context);
    final action = _action(parts);
    final chosen = state.chosen.contains(piece);
    final name = _racing
        ? strings.welcomeRaceToGoal
        : _shared
        ? strings.welcomeSharedProject
        : piece.name(strings);
    Widget tile = _Runner(
      enabled: _racing,
      onRun: action,
      child: (onTap) => NamaaPressable(
        onTap: onTap,
        enabled: action != null,
        canFocus: action != null && !state.loose.contains(piece),
        label: name,
        toggled: _choosing ? chosen : null,
        scale: 1,
        minTouch: false,
        cursor: state.loose.contains(piece) ? SystemMouseCursors.grab : null,
        builder: (context, press) => _surface(context, parts, press, chosen),
      ),
    );
    if (action == null) {
      tile = IgnorePointer(child: ExcludeSemantics(child: tile));
    }
    return WelcomeBodyView(
      body: second ? parts.world.secondTasks : parts.world.pieces[piece]!,
      child: tile,
    );
  }

  Widget _surface(
    BuildContext context,
    WelcomeParts parts,
    NamaaPressState press,
    bool chosen,
  ) {
    final colors = NamaaColors.of(context);
    final loose = state.loose.contains(piece);
    final surface = NamaaSurface(
      duration: NamaaMotion.baseEnter,
      color: chosen
          ? colors.text
          : _choosing && press.hovered || _racing && press.pressed
          ? colors.softHover
          : colors.fill,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_corner),
        child: WelcomeTurn(
          on: chosen,
          builder: (context, t) =>
              _content(context, parts, WelcomeInk.of(colors, t), t),
        ),
      ),
    );
    return ValueListenableBuilder(
      valueListenable: parts.world.held,
      child: parts.cubit.mobile || state.scene.index < 2
          ? surface
          : _Lit(chosen: chosen, child: surface),
      builder: (context, held, child) => AnimatedContainer(
        duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_corner),
          boxShadow: !loose
              ? const []
              : held == piece
              ? WelcomeShadows.dragged
              : WelcomeShadows.loose,
        ),
        child: child,
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WelcomeParts parts,
    WelcomeInk ink,
    double chosen,
  ) {
    final mobile = parts.cubit.mobile, compact = parts.world.plan.compact;
    final strings = NamaaStrings.of(context);
    final offline = state.scene == WelcomeScene.offline;
    final dim = state.chosen.isNotEmpty && !state.chosen.contains(piece);
    final (top, bottom, low) = compact
        ? (10.0, 34.0, 9.0)
        : offline
        ? (8.0, 30.0, 6.0)
        : mobile
        ? (8.0, 32.0, 8.0)
        : (16.0, 44.0, 14.0);
    final live =
        state.scene.index >= WelcomeScene.choose.index ||
        state.settled.contains(piece);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final bare = size.height <= 58;
        var style = mobile || compact
            ? WelcomeText.piece
            : WelcomeText.pieceWide;
        if (size.width <= 60 || offline && !compact) {
          style = WelcomeText.count.copyWith(height: style.height);
        }
        Widget name(String text, bool shown) => AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              maxLines: 1,
              style: style.copyWith(color: ink.ink),
            ),
          ),
        );
        final names = AnimatedOpacity(
          opacity: dim ? 0.66 : 1,
          duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
          child: Stack(
            alignment: Alignment.center,
            children: [
              name(piece.name(strings), !_shared && !_racing),
              if (piece == WelcomePiece.tasks)
                name(strings.welcomeSharedProject, _shared),
              if (piece == WelcomePiece.training)
                name(strings.welcomeRaceToGoal, _racing),
            ],
          ),
        );
        if (bare) return Center(child: names);
        final room = Size(size.width, math.max(0, size.height - top - bottom));
        return Stack(
          children: [
            Positioned.fill(
              top: top,
              bottom: bottom,
              child: _Tilted(
                on: mobile && state.scene.index > 1,
                child: AnimatedOpacity(
                  opacity: dim ? 0.38 : 1,
                  duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                  child: _drawing(context, parts, ink, room, live),
                ),
              ),
            ),
            Positioned(left: 0, right: 0, bottom: low, child: names),
            if (_choosing || chosen > 0)
              PositionedDirectional(
                top: 10,
                end: 10,
                child: _corner20(ink, chosen, mobile),
              ),
          ],
        );
      },
    );
  }

  Widget _corner20(WelcomeInk ink, double chosen, bool mobile) => Builder(
    builder: (context) {
      final colors = NamaaColors.of(context);
      return Stack(
        alignment: Alignment.center,
        children: [
          if (!mobile)
            Opacity(
              opacity: 1 - chosen,
              child: WelcomeNumber(
                WelcomePiece.numbered.indexOf(piece) + 1,
                surface: ink.empty,
                color: ink.ink,
              ),
            ),
          Transform.scale(
            scale: chosen,
            child: Container(
              width: NamaaSize.badge,
              height: NamaaSize.badge,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.bg,
              ),
              child: NamaaIcon(
                PhosphorIconsLight.check,
                size: 14,
                color: colors.text,
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _drawing(
    BuildContext context,
    WelcomeParts parts,
    WelcomeInk ink,
    Size room,
    bool live,
  ) {
    if (piece == WelcomePiece.training) {
      return _training(parts, ink, room, live);
    }
    if (piece != WelcomePiece.tasks) {
      return WelcomeFace(piece, live: live, ink: ink);
    }
    final cubit = parts.cubit;
    final mine = _mine(cubit.mobile);
    final tasks = switch (state.scene) {
      WelcomeScene.friends => state.project,
      WelcomeScene.offline => mine ? state.here : state.there,
      _ => [live, false, false],
    };
    final compact = parts.world.plan.compact;
    final avatar = compact ? 26.0 : (room.height <= 84 ? 24.0 : 36.0);
    return Stack(
      children: [
        AnimatedAlign(
          duration: NamaaMotion.of(context, NamaaMotion.calmEnter),
          curve: NamaaMotion.easeMorph,
          alignment: _shared
              ? AlignmentDirectional.centerStart
              : Alignment.center,
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: _shared ? 24 : 0),
            child: WelcomeTasks(
              room: room,
              width: math.min(room.width * (_shared ? 0.5 : 0.78), 240),
              ink: ink,
              ticked: tasks,
              boxes: state.scene == WelcomeScene.offline
                  ? (mine ? parts.here : parts.there)
                  : null,
              onTick: _shared
                  ? cubit.tickProject
                  : mine
                  ? cubit.tick
                  : null,
            ),
          ),
        ),
        if (!second)
          PositionedDirectional(
            top: 8,
            end: 16,
            child: _People(
              shown: _shared,
              friends: state.friends,
              size: avatar,
              edge: ink.surface,
            ),
          ),
      ],
    );
  }

  Widget _training(WelcomeParts parts, WelcomeInk ink, Size room, bool live) =>
      Stack(
        children: [
          Center(
            child: WelcomeTurn(
              on: !_racing,
              builder: (context, t) => Opacity(
                opacity: t,
                child: Transform.scale(
                  scale: 0.7 + 0.3 * t,
                  child: WelcomeTraining(room: room, live: live, ink: ink),
                ),
              ),
            ),
          ),
          if (_racing)
            TweenAnimationBuilder(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: const Interval(0.4, 1),
              builder: (context, t, child) => Opacity(
                opacity: MediaQuery.disableAnimationsOf(context) ? 1 : t,
                child: child,
              ),
              child: ValueListenableBuilder(
                valueListenable: parts.steps,
                builder: (context, steps, _) => WelcomeRace(
                  room: room,
                  state: state,
                  ink: ink,
                  ran: steps,
                  flag: parts.flag,
                ),
              ),
            ),
        ],
      );
}

/// The key that chooses a thing, in its corner.
class WelcomeNumber extends StatelessWidget {
  const WelcomeNumber(
    this.number, {
    super.key,
    required this.surface,
    required this.color,
    this.line,
  });

  final int number;
  final Color surface;
  final Color color;

  /// Its edge makes it round.
  final Color? line;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      constraints: const BoxConstraints.tightFor(
        width: NamaaSize.badge,
        height: NamaaSize.badge,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(
          line == null ? 6 : NamaaSize.badge / 2,
        ),
        border: line == null ? null : Border.all(color: line!),
      ),
      child: Text(
        '$number',
        textScaler: TextScaler.noScaling,
        style: WelcomeText.count.copyWith(
          height: 1,
          color: color,
          fontWeight: FontWeight.w400,
        ),
      ),
    ),
  );
}

/// Runs at once when it is pressed, and as long as it stays pressed. A screen
/// reader and the keyboard run one step.
class _Runner extends StatefulWidget {
  const _Runner({
    required this.enabled,
    required this.onRun,
    required this.child,
  });

  final bool enabled;
  final VoidCallback? onRun;
  final Widget Function(VoidCallback? onTap) child;

  @override
  State<_Runner> createState() => _RunnerState();
}

class _RunnerState extends State<_Runner> {
  late WelcomeCubit _cubit;
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cubit = WelcomeScope.of(context).cubit;
  }

  /// The finger may leave after the scene did, when this is gone.
  void _end() {
    _cubit.letGo();
    // The tap of the same press comes right after this.
    scheduleMicrotask(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child(widget.onRun);
    return Listener(
      onPointerDown: (_) {
        _pressed = true;
        _cubit.holdRun();
      },
      onPointerUp: (_) => _end(),
      onPointerCancel: (_) => _end(),
      child: widget.child(() {
        if (!_pressed) widget.onRun?.call();
      }),
    );
  }
}

/// The user and the friends who share the project.
class _People extends StatelessWidget {
  const _People({
    required this.shown,
    required this.friends,
    required this.size,
    required this.edge,
  });

  final bool shown;
  final List<WelcomeRacer> friends;
  final double size;
  final Color edge;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: WelcomeTurn(
        on: shown,
        builder: (context, t) => Opacity(
          opacity: math.min(1, t * 2),
          child: Transform.scale(
            scale: 0.6 + 0.4 * t,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                WelcomeAvatar(WelcomeRacer.me, size: size, edge: edge),
                for (final friend in WelcomeRacer.friends)
                  WelcomeTurn(
                    on: friends.contains(friend),
                    // Each covers a part of the one before it.
                    builder: (context, t) => SizedBox(
                      width: (size + WelcomeAvatar.edgeWidth * 2 - 8) * t,
                      height: size + WelcomeAvatar.edgeWidth * 2,
                      child: OverflowBox(
                        alignment: AlignmentDirectional.centerEnd,
                        maxWidth: double.infinity,
                        child: Opacity(
                          opacity: t,
                          child: Transform.scale(
                            scale: t,
                            child: WelcomeAvatar(
                              friend,
                              size: size,
                              edge: edge,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Moves a drawing a little as the phone turns.
class _Tilted extends StatelessWidget {
  const _Tilted({required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!on) return child;
    return ValueListenableBuilder(
      valueListenable: WelcomeScope.of(context).world.tilt,
      child: child,
      builder: (context, tilt, child) => Transform.translate(
        offset: Offset(tilt.dx * 7, tilt.dy * 5),
        child: child,
      ),
    );
  }
}

/// The mouse leaves light on what it touches, and the piece leans to it.
class _Lit extends StatefulWidget {
  const _Lit({required this.chosen, required this.child});

  final bool chosen;
  final Widget child;

  @override
  State<_Lit> createState() => _LitState();
}

class _LitState extends State<_Lit> {
  /// From 0 to 1 on each side.
  Offset _at = const Offset(0.5, 0.5);
  bool _on = false;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final light = switch ((dark, widget.chosen)) {
      (false, false) => const Color(0xFFFFFFFF),
      (true, false) => const Color(0x1AFFFFFF),
      (false, true) => const Color(0x33FFFFFF),
      (true, true) => const Color(0xE6FFFFFF),
    };
    final lean = Offset(0.5 - _at.dy, _at.dx - 0.5);
    return LayoutBuilder(
      builder: (context, box) => MouseRegion(
        opaque: false,
        onHover: (event) => setState(() {
          _on = true;
          _at = Offset(
            (event.localPosition.dx / box.maxWidth).clamp(0, 1),
            (event.localPosition.dy / box.maxHeight).clamp(0, 1),
          );
        }),
        onExit: (_) => setState(() => _on = false),
        child: TweenAnimationBuilder(
          tween: Tween<Offset>(
            begin: Offset.zero,
            end: !_on || lean.distance == 0
                ? Offset.zero
                : lean /
                      lean.distance *
                      math.min(1, lean.distance * 2) *
                      (box.maxWidth > 360 ? 3.0 : 7.0),
          ),
          duration: NamaaMotion.fastEnter,
          curve: Curves.easeOut,
          builder: (context, turn, child) => Transform(
            alignment: Alignment.center,
            transform: _leaning(turn),
            child: child,
          ),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              widget.child,
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _on ? 1 : 0,
                    duration: NamaaMotion.baseEnter,
                    child: CustomPaint(painter: _LightPainter(_at, light)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Matrix4 _leaning(Offset degrees) {
    final matrix = Matrix4.identity();
    if (degrees == Offset.zero) return matrix;
    return matrix
      ..setEntry(3, 2, -1 / 900)
      ..rotateX(degrees.dx * math.pi / 180)
      ..rotateY(degrees.dy * math.pi / 180);
  }
}

class _LightPainter extends CustomPainter {
  const _LightPainter(this.at, this.color);

  final Offset at;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(at.dx * size.width, at.dy * size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        const Radius.circular(NamaaRadius.md),
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0, 0.7],
        ).createShader(Rect.fromCircle(center: center, radius: 220)),
    );
  }

  @override
  bool shouldRepaint(_LightPainter old) => old.at != at || old.color != color;
}
