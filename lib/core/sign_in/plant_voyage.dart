import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';

enum _Way {
  /// In the question before signing out.
  asking,

  /// Back to where it was.
  staying,

  /// To its place in signing in.
  leaving,
}

/// The one plant of the app while it is not in its page: in the question before
/// signing out, above the glass, and on its way from and to a page. It is drawn
/// over everything, so a change of page under it does not lose it.
class PlantVoyage extends ChangeNotifier {
  PlantVoyage._(this.motion, this.home);

  /// Takes the plant of [page], or brings a new one that stands awake and full.
  factory PlantVoyage.begin(PottedPlantController? page) {
    final home = page?.place;
    var motion = page?.lend();
    motion ??= PottedPlantMotion(onTouch: () {})
      ..lent = true
      ..growth = 1
      ..sleep = 0
      ..stand();
    return underway.value = PlantVoyage._(motion, home);
  }

  /// The plant that is away, or null. Pages do not draw theirs meanwhile.
  static final underway = ValueNotifier<PlantVoyage?>(null);

  final PottedPlantMotion motion;

  /// Its place in the page that it left, in the window.
  final Rect? home;

  _Way _way = _Way.asking;
  bool get asking => _way == _Way.asking;
  bool get leaving => _way == _Way.leaving;

  double growth = 1;
  double thirst = 0;
  double _sleep = 0;
  double get sleep => _sleep;
  set sleep(double value) {
    if (value == _sleep) return;
    _sleep = value;
    notifyListeners();
  }

  GlobalKey? _room;
  Animation<double>? _message;
  Rect Function()? _to;

  /// The room that the question keeps for it, and how much of it shows.
  void seat(GlobalKey room, Animation<double>? message) {
    _room = room;
    _message = message;
    notifyListeners();
  }

  /// The question is left: it goes back.
  void stay() => _set(_Way.staying);

  /// The account is left: it goes on to signing in.
  void depart() => _set(_Way.leaving);

  void _set(_Way way) {
    if (_way != _Way.asking) return;
    _way = way;
    notifyListeners();
  }

  /// A page says where [to] is, and how it has the plant.
  void arrive(
    Rect Function() to, {
    required double growth,
    required double sleep,
    required double thirst,
  }) {
    final first = _to == null;
    _to = to;
    if (!first &&
        growth == this.growth &&
        sleep == _sleep &&
        thirst == this.thirst) {
      return;
    }
    this.growth = growth;
    _sleep = sleep;
    this.thirst = thirst;
    notifyListeners();
  }
}

/// Draws [voyage] over the app until the plant is in a page again.
class PlantVoyageLayer extends StatefulWidget {
  const PlantVoyageLayer({
    super.key,
    required this.voyage,
    required this.onOver,
  });

  final PlantVoyage voyage;
  final VoidCallback onOver;

  @override
  State<PlantVoyageLayer> createState() => _PlantVoyageLayerState();
}

class _PlantVoyageLayerState extends State<PlantVoyageLayer>
    with TickerProviderStateMixin {
  late final _travel = AnimationController(vsync: this);
  late final _glass = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
  );
  Curve _curve = NamaaMotion.easeMorph;

  /// Where it started from, and where it was drawn last.
  Rect? _from;
  Rect? _last;
  _Way _way = _Way.asking;
  bool _began = false;
  bool _travels = false;
  bool _over = false;

  PlantVoyage get _voyage => widget.voyage;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _from = _last = _voyage.home;
    _voyage.addListener(_changed);
    SchedulerBinding.instance.addPostFrameCallback(_watch);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_began) return;
    _began = true;
    if (_still) {
      _glass.value = 1;
      _from = null;
    } else {
      _glass.forward();
    }
    _travel.value = _from == null ? 1 : 0;
  }

  /// Repaints a plant that does not move itself, when its place does.
  void _watch(Duration _) {
    if (!mounted || _over) return;
    final before = _last;
    if (_still && _place() != before) setState(() {});
    SchedulerBinding.instance.addPostFrameCallback(_watch);
  }

  void _changed() {
    if (_voyage._way != _way) {
      _way = _voyage._way;
      _from = _last;
      _travels = false;
      _travel
        ..stop()
        ..value = 0;
      _still ? _glass.value = 0 : _glass.reverse();
    }
    switch (_way) {
      case _Way.asking:
        if (_voyage._room != null) _go(NamaaMotion.calmEnter);
      case _Way.staying:
        // Back to its place as it came, or away with the message.
        _curve = NamaaMotion.easeMorph;
        _go(
          _voyage.home == null ? NamaaMotion.fastExit : NamaaMotion.calmEnter,
        );
      case _Way.leaving:
        _curve = NamaaMotion.easeMorph;
        if (_voyage._to != null) _go(NamaaMotion.calmEnter);
    }
    setState(() {});
  }

  void _go(Duration duration) {
    if (_travels) return;
    _travels = true;
    final there = _way != _Way.asking;
    void end() {
      if (there) _end();
    }

    if (_still) {
      _travel.value = 1;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) end();
      });
      SchedulerBinding.instance.scheduleFrame();
    } else {
      _travel.animateTo(1, duration: duration).whenComplete(() {
        if (mounted) end();
      });
    }
  }

  void _end() {
    if (_over) return;
    _over = true;
    if (_way == _Way.leaving) NamaaHaptics.light(context);
    if (PlantVoyage.underway.value == _voyage) {
      PlantVoyage.underway.value = null;
    }
    widget.onOver();
  }

  Rect? _roomPlace() {
    final room = _voyage._room?.currentContext?.findRenderObject();
    return room is RenderBox && room.attached && room.hasSize
        ? room.localToGlobal(Offset.zero) & room.size
        : null;
  }

  Rect _place() {
    final to = switch (_way) {
      _Way.asking => _roomPlace(),
      _Way.staying => _voyage.home ?? _roomPlace(),
      _Way.leaving => _voyage._to?.call(),
    };
    if (to == null) return _last ?? Rect.zero;
    final from = _from;
    return _last = from == null
        ? to
        : Rect.lerp(from, to, _curve.transform(_travel.value))!;
  }

  /// One that came with the message also goes with it.
  double get _seen {
    if (_voyage.home != null || _way == _Way.leaving) return 1;
    if (_way == _Way.staying) {
      return 1 - NamaaMotion.easeExit.transform(_travel.value);
    }
    final message = _voyage._message?.value;
    return message == null ? 0 : NamaaMotion.easeEnter.transform(message);
  }

  @override
  void dispose() {
    _voyage.removeListener(_changed);
    _travel.dispose();
    _glass.dispose();
    // The app is gone with the plant still away.
    if (!_over && PlantVoyage.underway.value == _voyage) {
      PlantVoyage.underway.value = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_travel, _glass, _voyage._message]),
    builder: (context, _) => Opacity(
      opacity: _seen.clamp(0.0, 1.0),
      child: PottedPlant(
        motion: _voyage.motion,
        box: _place(),
        follow: _place,
        glass: _glass.value,
        growth: _voyage.growth,
        sleep: _voyage.sleep,
        thirst: _voyage.thirst,
        stopped: _voyage.motion.stopped,
        rings: false,
      ),
    ),
  );
}
