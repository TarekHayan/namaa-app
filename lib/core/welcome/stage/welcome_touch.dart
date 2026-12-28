import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:namaa/core/welcome/logic/welcome_cubit.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_world.dart';

/// Fingers, the mouse, its wheel and the keyboard, for the whole page.
///
/// One touch does one thing. Space does all of it, as a shake of the phone does.
class WelcomeTouch extends StatefulWidget {
  const WelcomeTouch({
    super.key,
    required this.parts,
    required this.onStart,
    required this.child,
  });

  final WelcomeParts parts;
  final VoidCallback onStart;
  final Widget child;

  @override
  State<WelcomeTouch> createState() => _WelcomeTouchState();
}

class _WelcomeTouchState extends State<WelcomeTouch> {
  final _page = FocusNode(debugLabel: 'Welcome');

  WelcomeCubit get _cubit => widget.parts.cubit;
  WelcomeWorld get _world => widget.parts.world;
  WelcomeState get _now => _cubit.state;
  bool get _mobile => _cubit.mobile;
  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  /// The finger that may be a swipe to another scene.
  int? _pointer;
  Offset _from = Offset.zero;

  /// The finger did something on the stage, so it is not a swipe.
  bool _took = false;

  WelcomePiece? _dragged;
  double _far = 0;
  Duration _last = Duration.zero;
  double? _hold;

  double _wheel = 0;
  Duration _wheelRests = Duration.zero, _wheelLast = Duration.zero;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Offset _onStage(Offset global) =>
      widget.parts.stageBox?.globalToLocal(global) ?? Offset.zero;

  bool _inPlant(Offset at) {
    final size = Size.square(_world.plant.box);
    return Rect.fromCenter(
      center: _world.plan.center - Offset(0, _world.plant.rise),
      width: size.width,
      height: size.height,
    ).contains(at);
  }

  void _down(PointerDownEvent event) {
    if (event.buttons & kPrimaryButton == 0) return;
    // A click leaves no focus behind, so the keys do what the page says.
    if (event.kind == PointerDeviceKind.mouse) _page.requestFocus();
    if (_pointer != null) return;
    final at = _onStage(event.position);
    _pointer = event.pointer;
    _from = event.position;
    _took = false;
    _last = event.timeStamp;
    switch (_now.scene) {
      case WelcomeScene.plant:
        if (_inPlant(at) && !_now.opening) {
          _took = true;
          _cubit.poke(at.dx < _world.plan.center.dx ? 1 : -1);
        }
      case WelcomeScene.pieces:
        final piece = _world.looseAt(at);
        if (piece == null) return;
        _took = true;
        if (_mobile) return _cubit.place(piece);
        _cubit.hold(piece);
        _world.hold(piece);
        _dragged = piece;
        _far = 0;
      case WelcomeScene.friends:
        _took = _world.plan.race.contains(at);
      case WelcomeScene.end:
        if (!(Offset.zero & _world.plan.size).contains(at)) return;
        _took = true;
        _world.orbit.holds = true;
        _hold = (at - _world.orbit.center).direction;
        if (_inPlant(at)) {
          _cubit.poke(at.dx < _world.plan.center.dx ? 1 : -1);
        }
      case WelcomeScene.choose || WelcomeScene.offline:
        break;
    }
  }

  void _move(PointerMoveEvent event) {
    final at = _onStage(event.position);
    if (!_mobile) _mouse(at, event.kind);
    if (event.pointer != _pointer) return;
    final seconds = (event.timeStamp - _last).inMicroseconds / 1e6;
    _last = event.timeStamp;
    if (_dragged case final piece?) {
      _far = math.max(_far, (event.position - _from).distance);
      return _world.drag(piece, event.delta, seconds);
    }
    if (_mobile && _now.scene == WelcomeScene.pieces) {
      if (_world.looseAt(at) case final piece?) {
        _took = true;
        _cubit.place(piece);
      }
    }
    if (_hold case final before? when !_cubit.still) {
      final from = at - _world.orbit.center;
      final by = from.direction - before;
      if (from.distance > 40) {
        _world.orbit.spin(math.atan2(math.sin(by), math.cos(by)), seconds);
      }
      _hold = from.direction;
    }
    _lean(at);
  }

  void _hover(PointerHoverEvent event) {
    if (_mobile) return;
    final at = _onStage(event.position);
    _mouse(at, event.kind);
    _lean(at);
  }

  void _mouse(Offset at, PointerDeviceKind kind) {
    if (kind == PointerDeviceKind.mouse) _world.mouse = at;
  }

  /// The plant leans to the finger or the mouse.
  void _lean(Offset at) {
    if (!_now.awakePlant) return;
    final width = _world.plan.size.width;
    _world.plant.wants = ((at.dx - width / 2) / width * 26).clamp(-14, 14);
  }

  void _up(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _world.orbit.holds = false;
    _hold = null;
    if (_mobile) _world.plant.wants = 0;
    final canceled = event is PointerCancelEvent;
    if (_dragged case final piece?) {
      _dragged = null;
      final near = _world.near.value;
      _world.release(piece);
      if (!canceled && (_far < 5 || near)) _cubit.place(piece);
      return;
    }
    if (!_mobile || _took || canceled) return;
    final by = event.position - _from;
    if (by.dx.abs() > 48 && by.dx.abs() > by.dy.abs() * 1.4) {
      _cubit.go(by.dx > 0 == _rtl ? 1 : -1);
    }
  }

  void _leave() {
    _world
      ..mouse = null
      ..plant.wants = 0;
  }

  /// One notch of the wheel is one scene.
  void _scroll(double by, Duration time) {
    if (_mobile) return;
    if (time - _wheelLast > const Duration(milliseconds: 180)) _wheel = 0;
    _wheelLast = time;
    if (time < _wheelRests) return;
    _wheel += by;
    if (_wheel.abs() <= 50) return;
    _wheelRests = time + const Duration(milliseconds: 650);
    _cubit.go(_wheel > 0 ? 1 : -1);
    _wheel = 0;
  }

  static final _numbers = {
    for (final (i, keys) in [
      (LogicalKeyboardKey.digit1, LogicalKeyboardKey.numpad1),
      (LogicalKeyboardKey.digit2, LogicalKeyboardKey.numpad2),
      (LogicalKeyboardKey.digit3, LogicalKeyboardKey.numpad3),
      (LogicalKeyboardKey.digit4, LogicalKeyboardKey.numpad4),
      (LogicalKeyboardKey.digit5, LogicalKeyboardKey.numpad5),
      (LogicalKeyboardKey.digit6, LogicalKeyboardKey.numpad6),
      (LogicalKeyboardKey.digit7, LogicalKeyboardKey.numpad7),
      (LogicalKeyboardKey.digit8, LogicalKeyboardKey.numpad8),
    ].indexed) ...{keys.$1: i, keys.$2: i},
  };

  /// The same keys by where they are, for a keyboard that writes Arabic
  /// numbers.
  static final _numberPlaces = {
    PhysicalKeyboardKey.digit1: 0,
    PhysicalKeyboardKey.digit2: 1,
    PhysicalKeyboardKey.digit3: 2,
    PhysicalKeyboardKey.digit4: 3,
    PhysicalKeyboardKey.digit5: 4,
    PhysicalKeyboardKey.digit6: 5,
    PhysicalKeyboardKey.digit7: 6,
    PhysicalKeyboardKey.digit8: 7,
  };

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final keys = widget.parts.keys;
    if (event is KeyUpEvent) {
      keys.value = {...keys.value}..remove(key);
      return KeyEventResult.ignored;
    }
    final board = HardwareKeyboard.instance;
    if (board.isControlPressed || board.isMetaPressed || board.isAltPressed) {
      return KeyEventResult.ignored;
    }
    if (_now.leaving) return KeyEventResult.handled;
    final first = event is KeyDownEvent;
    if (first) keys.value = {...keys.value, key};
    final by = switch (key) {
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowLeft => _rtl ? 1 : -1,
      LogicalKeyboardKey.arrowRight => _rtl ? -1 : 1,
      _ => 0,
    };
    if (by != 0) {
      if (first) _cubit.go(by);
      return KeyEventResult.handled;
    }
    // What the user moved to with Tab answers by itself.
    if (!node.hasPrimaryFocus &&
        (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space)) {
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.space) {
      if (first || _now.scene == WelcomeScene.friends) _cubit.wholeScene();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (first) {
        _now.scene == WelcomeScene.end ? widget.onStart() : _cubit.go(1);
      }
      return KeyEventResult.handled;
    }
    final number = _numbers[key] ?? _numberPlaces[event.physicalKey];
    if (number == null || !first) return KeyEventResult.ignored;
    switch (_now.scene) {
      case WelcomeScene.choose:
        _cubit.choose(WelcomePiece.numbered[number]);
      case WelcomeScene.friends when number < 3:
        _cubit.befriend(WelcomeRacer.friends[number]);
      case WelcomeScene.offline when number < 3:
        _cubit.tick(number);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _page,
    autofocus: true,
    onKeyEvent: _key,
    child: MouseRegion(
      opaque: false,
      onExit: (_) => _leave(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerHover: _hover,
        onPointerUp: _up,
        onPointerCancel: _up,
        onPointerSignal: (event) {
          if (event is PointerScrollEvent) {
            _scroll(event.scrollDelta.dy, event.timeStamp);
          }
        },
        onPointerPanZoomUpdate: (event) =>
            _scroll(-event.panDelta.dy, event.timeStamp),
        child: widget.child,
      ),
    ),
  );
}
