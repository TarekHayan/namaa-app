import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/core/welcome/desktop/welcome_desktop.dart';
import 'package:namaa/core/welcome/logic/welcome_cubit.dart';
import 'package:namaa/core/welcome/logic/welcome_senses.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/logic/welcome_times.dart';
import 'package:namaa/core/welcome/mobile/welcome_mobile.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_touch.dart';
import 'package:namaa/core/welcome/stage/welcome_warm_up.dart';
import 'package:namaa/core/welcome/stage/welcome_world.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';

/// The first thing a person sees of Namaa: a story of six scenes that they
/// play. It shows until its start button is pressed.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.onStart});

  /// Opens the next page, out of the middle of the start button.
  final ValueChanged<Offset> onStart;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with TickerProviderStateMixin {
  WelcomeParts? _parts;
  StreamSubscription<WelcomeState>? _states;
  StreamSubscription<WelcomeEvent>? _events;
  WelcomeSenses? _senses;
  final _leaving = <Timer>[];
  int _asked = 0;

  /// The longest wait for the first picture.
  static const _slowest = Duration(milliseconds: 600);
  bool _begun = false;

  /// A phone stays upright here. A tablet turns as it likes.
  static const double _tablet = 600;
  bool _upright = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    final parts = _parts ??= _open(still);
    parts.cubit.still = still;
    parts.world.still = still;
    if (parts.cubit.mobile) _senses?.feelMovement(!still);
  }

  WelcomeParts _open(bool still) {
    final mobile = NamaaDevice.isMobile(context);
    final parts = WelcomeParts(
      WelcomeCubit(mobile: mobile, still: still),
      WelcomeWorld(this),
    );
    _states = parts.cubit.stream.listen(parts.world.follow);
    _events = parts.cubit.events.listen(_on);
    if (mobile && MediaQuery.sizeOf(context).shortestSide < _tablet) {
      _upright = true;
      unawaited(
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
      );
    }
    _senses = WelcomeSenses(
      onPeak: () {
        if (parts.cubit.state.scene == WelcomeScene.friends) parts.cubit.run();
      },
      onShake: () {
        final scene = parts.cubit.state.scene;
        // In the race each peak is a step, and the sign has its own touch.
        if (scene == WelcomeScene.friends || scene == WelcomeScene.offline) {
          return;
        }
        parts.cubit.wholeScene();
      },
      onTilt: parts.world.tiltTo,
      onOnline: parts.cubit.setOnline,
    );
    unawaited(_senses!.followConnection());
    // The story needs the size of its stage, and a computer draws its first
    // picture slowly, which would swallow the seed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mobile || still) return _begin();
      _leaving.add(Timer(_slowest, _begin));
      unawaited(
        WidgetsBinding.instance.waitUntilFirstFrameRasterized.then(
          (_) => _begin(),
        ),
      );
    });
    return parts;
  }

  @override
  void dispose() {
    for (final timer in _leaving) {
      timer.cancel();
    }
    final parts = _parts!;
    if (_upright) {
      unawaited(SystemChrome.setPreferredOrientations([]));
    }
    _senses?.close();
    unawaited(_states?.cancel());
    unawaited(_events?.cancel());
    unawaited(parts.cubit.close());
    parts.world.dispose();
    parts.dispose();
    super.dispose();
  }

  void _begin() {
    if (!mounted || _begun) return;
    _begun = true;
    _parts!.cubit.start();
  }

  void _on(WelcomeEvent event) {
    final parts = _parts!, world = parts.world;
    switch (event) {
      case WelcomeBuzzed(:final buzz):
        switch (buzz) {
          case WelcomeBuzz.tick:
            NamaaHaptics.tick(context);
          case WelcomeBuzz.light:
            NamaaHaptics.light(context);
          case WelcomeBuzz.medium:
            NamaaHaptics.medium(context);
          case WelcomeBuzz.success:
            NamaaHaptics.success(context);
        }
      case WelcomeNotYet():
        setState(() => _asked++);
      case WelcomeSown():
        world.sow();
      case WelcomePoked(:final direction):
        world.poke(direction, parts.cubit.state.pokes);
      case WelcomeGathered():
        world.wave();
      case WelcomeRan():
        parts.steps.value++;
      case WelcomeWon():
        if (parts.middleOf(parts.flag) case final flag?) world.leaves(flag);
      case WelcomeSent(:final task):
        final from = parts.middleOf(parts.here[task]);
        final to = parts.middleOf(parts.there[task]);
        if (from != null && to != null) world.send(from, to);
      case WelcomeReady():
        world.ring(4.4, ms: 1500);
    }
  }

  void _language() => unawaited(
    context.read<DeviceSettingsCubit>().change(
      (now) => now.copyWith(
        language: Localizations.localeOf(context).languageCode == 'ar'
            ? 'en'
            : 'ar',
      ),
    ),
  );

  void _start() {
    final parts = _parts!, cubit = parts.cubit;
    if (cubit.state.scene != WelcomeScene.end || cubit.state.leaving) return;
    cubit.leave();
    // It counts as passed from this moment, also if the app closes now.
    unawaited(
      context.read<DeviceSettingsCubit>().change(
        (now) => now.copyWith(welcomePassed: true),
      ),
    );
    void go() {
      final box = parts.start.currentContext?.findRenderObject() as RenderBox?;
      final size = MediaQuery.sizeOf(context);
      widget.onStart(
        box?.localToGlobal(box.size.center(Offset.zero)) ??
            size.bottomCenter(Offset.zero),
      );
    }

    if (cubit.still) return go();
    _leaving
      ..add(Timer(const Duration(milliseconds: 520), parts.world.swell))
      ..add(Timer(WelcomeTimes.leave, go));
  }

  @override
  Widget build(BuildContext context) {
    final parts = _parts!, cubit = parts.cubit;
    return Scaffold(
      body: Stack(
        children: [
          // The launch prepares the glass, and Welcome opens without it.
          const Positioned.fill(child: NamaaGlassWarmUp()),
          if (!cubit.mobile)
            BlocSelector<WelcomeCubit, WelcomeState, bool>(
              bloc: cubit,
              selector: (state) => state.opening,
              builder: (context, opening) =>
                  opening ? const WelcomeWarmUp() : const SizedBox.shrink(),
            ),
          Positioned.fill(child: ColoredBox(color: NamaaColors.of(context).bg)),
          WelcomeScope(
            parts: parts,
            child: BlocBuilder<WelcomeCubit, WelcomeState>(
              bloc: cubit,
              builder: (context, state) => PopScope(
                canPop: state.scene == WelcomeScene.plant,
                onPopInvokedWithResult: (left, _) {
                  if (!left) cubit.go(-1);
                },
                child: AbsorbPointer(
                  absorbing: state.leaving,
                  child: WelcomeTouch(
                    parts: parts,
                    onStart: _start,
                    child: _StillFade(
                      round: state.round,
                      child: cubit.mobile
                          ? WelcomeMobile(
                              state: state,
                              asked: _asked,
                              onLanguage: _language,
                              onStart: _start,
                            )
                          : WelcomeDesktop(
                              state: state,
                              asked: _asked,
                              onLanguage: _language,
                              onStart: _start,
                            ),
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

/// With less motion a scene only fades in.
class _StillFade extends StatelessWidget {
  const _StillFade({required this.round, required this.child});

  final int round;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    key: MediaQuery.disableAnimationsOf(context) ? ValueKey(round) : null,
    tween: Tween<double>(
      begin: MediaQuery.disableAnimationsOf(context) ? 0 : 1,
      end: 1,
    ),
    duration: NamaaMotion.fastEnter,
    child: child,
    builder: (context, t, child) => Opacity(opacity: t, child: child),
  );
}
