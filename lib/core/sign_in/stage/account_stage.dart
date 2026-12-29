import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/app/widgets/namaa_upright.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/core/sign_in/plant_voyage.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/sign_in/stage/account_plan.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';

/// One thing of a form, under the title and the sentence.
class AccountPart {
  const AccountPart(
    this.child, {
    this.gap = 0,
    this.folds = false,
    this.rises = true,
    this.moves = true,
    this.eases = false,
  });

  final Widget child;

  /// From the thing above.
  final double gap;

  /// Gone while the keyboard of the phone is open.
  final bool folds;

  /// Arrives in its turn when the page opens.
  final bool rises;

  /// It comes from below as it arrives, and not only into sight.
  final bool moves;

  /// A change of [gap] takes its time.
  final bool eases;
}

/// What one screen of the account puts on the stage.
class AccountContent {
  const AccountContent({
    required this.id,
    required this.title,
    required this.sentence,
    required this.needs,
    required this.parts,
    this.foot,
    this.footFolds = true,
  }) : alone = null;

  /// The plant in the middle of the page, and only [alone] under it.
  const AccountContent.alone({required this.id, required this.alone})
    : title = '',
      sentence = '',
      needs = 0,
      parts = _none,
      foot = null,
      footFolds = false;

  static List<AccountPart> _none(BuildContext context, AccountPlan plan) =>
      const [];

  final Widget Function(BuildContext context, AccountPlan plan)? alone;

  /// Another one means another screen.
  final Object id;
  final String title;
  final String sentence;

  /// The height that the screen of the phone needs without its plant.
  final double needs;

  /// The form, from top to bottom.
  final List<AccountPart> Function(BuildContext context, AccountPlan plan)
  parts;

  /// The last line, if the screen has one. On the phone it stays at the bottom
  /// of the screen.
  final Widget? foot;

  /// The last line goes while the keyboard of the phone is open.
  final bool footFolds;
}

/// The frame of the screens of the account: the plant in its pot, the language,
/// and the content of one screen. The plant goes on between two screens.
class AccountStage extends StatefulWidget {
  const AccountStage({
    super.key,
    required this.content,
    required this.growth,
    required this.pot,
    this.sleep = 0,
    this.thirst = 0,
    this.rings = true,
    this.loading = false,
    this.stopped = false,
    this.plant,
  });

  final AccountContent content;

  /// How much of the plant is out.
  final double growth;

  /// How deep the plant sleeps, and whether it is celebrated when it is whole.
  final double sleep;
  final bool rings;

  /// How thirsty the plant is.
  final double thirst;

  /// The loader grows in the pot, or what it waited for stopped.
  final bool loading;
  final bool stopped;
  final PottedPlantController pot;

  /// The plant of Welcome, when the page opens from there.
  final NamaaPlantOnItsWay? plant;

  @override
  State<AccountStage> createState() => _AccountStageState();
}

/// A screen on the stage: the one that shows, or the one before as it leaves.
class _Screen {
  _Screen(this.content);

  AccountContent content;
  final scroll = ScrollController();
  Timer? wait;
  Timer? leave;
  bool shown = false;
  bool leaving = false;

  /// The room of the plant of a screen without a form, before any scrolling.
  final slot = GlobalKey();
  Rect? plantAt;

  bool keyboard = false;

  /// Where the page was when the keyboard last opened or closed.
  double from = 0;

  void dispose() {
    wait?.cancel();
    leave?.cancel();
    scroll.dispose();
  }
}

class _AccountStageState extends State<AccountStage>
    with SingleTickerProviderStateMixin {
  /// The first word of the title waits this long, when the plant is not coming.
  static const _lead = 120;

  /// The first thing after the title's start, and each one after it.
  static const _first = 80, _step = 50;

  /// A keyboard is this high at least.
  static const double _keyboardHeight = 140;

  /// The old screen is the last one that shows.
  late final _screens = [_Screen(widget.content)];
  _Screen get _now => _screens.last;

  /// The plant on its way to its place in the next screen.
  late final _move = AnimationController(
    vsync: this,
    duration: NamaaMotion.calmEnter,
    value: 1,
  );
  Rect? _plantAt;
  Rect? _plantFrom;

  /// The plant is away, in the question before signing out.
  PlantVoyage? _voyage;

  /// The plant that came back from there, or from another page.
  PottedPlantMotion? _carried;

  /// The language has arrived, and stays.
  bool _opened = false;
  bool _began = false;
  double _typing = 0;
  double _safeTop = 0;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_focusMoved);
    PlantVoyage.underway.addListener(_voyaged);
    _voyage = PlantVoyage.underway.value?..addListener(_redraw);
  }

  void _redraw() => setState(() {});

  void _voyaged() {
    final voyage = PlantVoyage.underway.value;
    _voyage?.removeListener(_redraw);
    // The plant is here again, in its place.
    if (voyage == null && _voyage != null) {
      _carried = _voyage!.motion;
      _plantFrom = null;
    }
    setState(() => _voyage = voyage?..addListener(_redraw));
  }

  /// Tells a plant that is coming where this screen has it.
  void _expect(PlantVoyage voyage, Rect target) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || voyage != PlantVoyage.underway.value) return;
        voyage.arrive(
          () {
            final page = context.findRenderObject()! as RenderBox;
            return page.localToGlobal(target.topLeft + _scrolled) & target.size;
          },
          growth: widget.growth,
          sleep: widget.sleep,
          thirst: widget.thirst,
        );
      });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _now.wait?.cancel();
      _now.shown = _opened = true;
      _move.value = 1;
    } else if (!_began) {
      _arrive(_now, widget.plant == null ? _lead : PlantArrival.words.toInt());
    }
    _began = true;
  }

  void _arrive(_Screen screen, int wait) => screen.wait = Timer(
    Duration(milliseconds: wait),
    () => setState(() => screen.shown = _opened = true),
  );

  @override
  void didUpdateWidget(AccountStage old) {
    super.didUpdateWidget(old);
    if (widget.content.id == _now.content.id) {
      _now.content = widget.content;
      return;
    }
    final before = _now;
    final still = MediaQuery.disableAnimationsOf(context);
    // Going back before it has left.
    for (final screen in [..._screens]) {
      if (still || screen.content.id == widget.content.id) _drop(screen);
    }
    final next = _Screen(widget.content);
    _screens.add(next);
    if (still) {
      next.shown = _opened = true;
      return;
    }
    before
      ..leaving = true
      ..wait?.cancel()
      ..leave = Timer(
        NamaaMotion.fastExit,
        () => setState(() => _drop(before)),
      );
    _arrive(next, _lead);
    _plantFrom = _plantAt;
    _move.forward(from: 0);
  }

  void _drop(_Screen screen) {
    _screens.remove(screen);
    // Its page lets go of the scroll in this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => screen.dispose());
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusMoved);
    PlantVoyage.underway.removeListener(_voyaged);
    _voyage?.removeListener(_redraw);
    for (final screen in _screens) {
      screen.dispose();
    }
    _move.dispose();
    super.dispose();
  }

  void _focusMoved() {
    if (_now.keyboard) _follow();
  }

  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_now.scroll.hasClients) return;
    final screen = _now;
    final most = screen.scroll.position.maxScrollExtent;
    final double to;
    if (screen.keyboard) {
      to = lerpDouble(screen.from, _inSight(most), _typing)!;
    } else if (screen.from > 0) {
      to = screen.from * _typing;
      if (_typing == 0) screen.from = 0;
    } else {
      return;
    }
    screen.scroll.jumpTo(to.clamp(0, most));
  });

  /// The end of the page, so the field and the main button show, or less when
  /// that would hide the field that is written in.
  double _inSight(double most) {
    RenderObject? field;
    FocusManager.instance.primaryFocus?.context?.visitAncestorElements((above) {
      if (above.widget is NamaaField) field = above.renderObject;
      return field == null;
    });
    if (field case final field?) {
      final viewport = RenderAbstractViewport.maybeOf(field);
      if (viewport != null) {
        final top = viewport.getOffsetToReveal(field, 0).offset - _safeTop;
        return math.min(most, math.max(0, top));
      }
    }
    return most;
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

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final media = MediaQuery.of(context);
    final keyboard = mobile && media.viewInsets.bottom > _keyboardHeight;
    if (keyboard != _now.keyboard) {
      _now.keyboard = keyboard;
      _now.from = _now.scroll.hasClients ? _now.scroll.offset : 0;
    }
    _safeTop = media.viewPadding.top;
    return NamaaUpright(
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          Widget page(AccountPlan Function(_Screen) plan) => Scaffold(
            body: FocusTraversalGroup(
              policy: OrderedTraversalPolicy(),
              child: _page(context, size, media, plan),
            ),
          );
          if (!mobile) {
            final desktop = AccountPlan.desktop(
              size,
              rtl: Directionality.of(context) == TextDirection.rtl,
            );
            return page((_) => desktop);
          }
          AccountPlan phone(_Screen screen, bool keyboard) =>
              AccountPlan.mobile(
                size,
                media.viewPadding,
                needs: screen.content.needs,
                keyboard: keyboard,
              );
          return TweenAnimationBuilder<double>(
            tween: Tween(end: keyboard ? 1 : 0),
            duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
            curve: NamaaMotion.easeEnter,
            builder: (context, t, _) {
              _typing = t;
              _follow();
              return page(
                (screen) => AccountPlan.lerp(
                  phone(screen, false),
                  phone(screen, true),
                  t,
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// The place of the plant in the screen that shows, before any scrolling.
  Rect _target(AccountPlan plan, Size size) {
    if (_now.content.alone == null) return plan.plant;
    return _now.plantAt ??
        Rect.fromCenter(
          center: size.center(Offset.zero),
          width: plan.readyPlant,
          height: plan.readyPlant,
        );
  }

  /// The room of the plant is known once its screen is laid out.
  void _measure(_Screen screen) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || screen.leaving) return;
        final slot = screen.slot.currentContext?.findRenderObject();
        if (slot is! RenderBox) return;
        final scrolled = screen.scroll.hasClients ? screen.scroll.offset : 0.0;
        final at =
            slot.localToGlobal(
              Offset(0, scrolled),
              ancestor: context.findRenderObject(),
            ) &
            slot.size;
        if (at != screen.plantAt) setState(() => screen.plantAt = at);
      });

  Offset get _scrolled =>
      Offset(0, _now.scroll.hasClients ? -_now.scroll.offset : 0);

  /// Where the plant is now: in its place, or on its way there.
  Rect _plantBox(Rect target) {
    var box = target.shift(_scrolled);
    if (_plantFrom != null && _move.value < 1) {
      box = Rect.lerp(
        _plantFrom,
        box,
        NamaaMotion.easeMorph.transform(_move.value),
      )!;
    }
    return _plantAt = box;
  }

  Widget _page(
    BuildContext context,
    Size size,
    MediaQueryData media,
    AccountPlan Function(_Screen) plans,
  ) {
    final plan = plans(_now);
    final mobile = plan.mobile;
    final beside = !mobile && NamaaWindowButtons.shows(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final target = _target(plan, size);
    // How far the language is on its way out, as the keyboard opens.
    final away = plan.languageLeaves ? _typing : 0.0;
    final language = _opened && away == 0;
    final voyage = _voyage;
    if (voyage != null) {
      _plantAt = target.shift(_scrolled);
      if (voyage.leaving && _now.content.alone == null) {
        _expect(voyage, target);
      }
    }
    Widget layer(_Screen screen) {
      final away = screen.leaving;
      final scrolls = IgnorePointer(
        ignoring: away,
        child: ExcludeFocus(
          excluding: screen.leaving,
          child: ExcludeSemantics(
            excluding: screen.leaving,
            child: AnimatedOpacity(
              // The words under the plant go with it into the question.
              opacity:
                  away ||
                      screen.content.alone != null && (voyage?.asking ?? false)
                  ? 0
                  : 1,
              duration: still ? Duration.zero : NamaaMotion.fastExit,
              child: FocusTraversalOrder(
                order: const NumericFocusOrder(1),
                child: FocusTraversalGroup(
                  child: screen.content.alone == null
                      ? _scrolls(context, media, plans(screen), screen)
                      : _alone(context, media, plans(screen), screen),
                ),
              ),
            ),
          ),
        ),
      );
      return mobile || screen.content.alone != null
          ? Positioned.fill(key: ObjectKey(screen), child: scrolls)
          : PositionedDirectional(
              key: ObjectKey(screen),
              top: 0,
              bottom: 0,
              start: 0,
              width: plan.column,
              child: scrolls,
            );
    }

    final page = Stack(
      children: [
        Positioned.fill(
          child: ListenableBuilder(
            listenable: Listenable.merge([_now.scroll, _move]),
            builder: (context, _) => voyage != null
                // There is one plant, and it is away.
                ? const SizedBox.expand()
                : PottedPlant(
                    motion: _carried,
                    box: _plantBox(target),
                    end: target.shift(_scrolled),
                    loading: widget.loading,
                    stopped: widget.stopped,
                    growth: widget.growth,
                    sleep: widget.sleep,
                    thirst: widget.thirst,
                    rings: widget.rings,
                    from: widget.plant,
                    controller: widget.pot,
                  ),
          ),
        ),
        for (final screen in _screens) layer(screen),
        if (!mobile) ...[
          // The phone has this inside the page, so a drag there scrolls.
          if (_now.content.alone == null)
            Positioned.fromRect(rect: plan.plant, child: _touch(plan.plant)),
          const Positioned(top: 0, left: 0, right: 0, child: NamaaWindowBar()),
        ],
        PositionedDirectional(
          top: mobile
              ? plan.top
              : beside
              ? (NamaaDesktop.topBar - NamaaDesktop.round) / 2
              : 16,
          end: beside
              ? NamaaDesktop.round * 3 + NamaaSpace.s1 * 2 + 14 + NamaaSpace.s3
              : !mobile && NamaaWindow.macButtonsAtEnd(context)
              ? NamaaDesktop.macButtons + NamaaSpace.s3
              : NamaaSpace.s4,
          child: FocusTraversalOrder(
            order: const NumericFocusOrder(2),
            child: ExcludeFocus(
              excluding: !language,
              child: ExcludeSemantics(
                excluding: away > 0,
                child: IgnorePointer(
                  ignoring: !language,
                  child: Opacity(
                    opacity: 1 - away,
                    child: AnimatedOpacity(
                      opacity: _opened ? 1 : 0,
                      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                      child: WelcomeLanguage(
                        key: const Key('language_button'),
                        onSwitch: _language,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    if (mobile) return page;
    // The plant leans towards the mouse.
    return MouseRegion(
      opaque: false,
      onHover: (event) => widget.pot.wants =
          ((event.localPosition.dx - target.center.dx) / size.width * 22).clamp(
            -9,
            9,
          ),
      onExit: (_) => widget.pot.wants = 0,
      child: page,
    );
  }

  /// A press on the plant pushes it away from the finger.
  Widget _touch(Rect plant) => Builder(
    builder: (context) => GestureDetector(
      key: const Key('plant_box'),
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapDown: (details) {
        // The loader is not to be played with.
        if (widget.pot.loading) return;
        widget.pot.push(1, details.localPosition.dx < plant.width / 2 ? 1 : -1);
        NamaaHaptics.tick(context);
      },
    ),
  );

  /// The room of the plant, and what is said under it, in the middle.
  Widget _alone(
    BuildContext context,
    MediaQueryData media,
    AccountPlan plan,
    _Screen screen,
  ) {
    _measure(screen);
    final side = plan.readyPlant;
    final edges = EdgeInsets.fromLTRB(
      NamaaSpace.s4,
      math.max(NamaaSpace.s4, media.padding.top),
      NamaaSpace.s4,
      math.max(NamaaSpace.s4, media.padding.bottom),
    );
    return LayoutBuilder(
      builder: (context, view) => SingleChildScrollView(
        controller: screen.scroll,
        child: Padding(
          padding: edges,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, view.maxHeight - edges.vertical),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox.square(
                  key: screen.slot,
                  dimension: side,
                  child: _touch(Rect.fromLTWH(0, 0, side, side)),
                ),
                screen.content.alone!(context, plan),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scrolls(
    BuildContext context,
    MediaQueryData media,
    AccountPlan plan,
    _Screen screen,
  ) {
    final content = screen.content;
    final mobile = plan.mobile;
    final short = plan.beforeFoot < 16;
    final edges = mobile
        ? EdgeInsets.fromLTRB(
            NamaaSpace.s4,
            plan.top,
            NamaaSpace.s4,
            math.max(16, media.padding.bottom + NamaaSpace.s2),
          )
        : EdgeInsets.fromLTRB(40, short ? 40 : 72, 40, short ? 16 : 32);
    var turn = 0;
    Widget arrives(Widget child, {bool moves = true}) => _Arrives(
      shown: screen.shown,
      wait: _first + _step * turn++,
      by: moves ? 12 : 0,
      child: child,
    );
    final colors = NamaaColors.of(context);
    final title = SizedBox(
      key: const Key('title'),
      width: plan.width,
      child: WelcomeTitle(
        lines: WelcomeLines.title(
          content.title,
          plan.title,
          plan.width,
          context,
        ),
        style: plan.title,
        color: colors.text,
        round: 0,
        shown: screen.shown,
        lead: 0,
        align: mobile ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      ),
    );
    final sentence = arrives(
      Padding(
        padding: const EdgeInsets.only(top: NamaaSpace.s1),
        child: Text(
          content.sentence,
          key: const Key('sentence'),
          textAlign: mobile ? TextAlign.center : TextAlign.start,
          style: plan.sentence.copyWith(color: colors.text2),
        ),
      ),
    );
    final form = [
      if (mobile)
        SizedBox(
          height: plan.header,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fromRect(
                // The form is in the middle of the page.
                rect: plan.plant.shift(
                  Offset(-(plan.column - plan.width) / 2, -plan.top),
                ),
                child: _touch(plan.plant),
              ),
            ],
          ),
        ),
      title,
      _folded(sentence),
      for (final part in content.parts(context, plan))
        _spaced(
          context,
          part,
          part.rises ? arrives(part.child, moves: part.moves) : part.child,
        ),
    ];
    final foot = switch (content.foot) {
      final foot? => arrives(foot),
      null => null,
    };
    Widget last(Widget child) => content.footFolds ? _folded(child) : child;
    return LayoutBuilder(
      builder: (context, view) => SingleChildScrollView(
        controller: screen.scroll,
        child: NamaaLinkReach(
          child: Padding(
            padding: edges,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, view.maxHeight - edges.vertical),
              ),
              child: Column(
                mainAxisAlignment: mobile
                    ? MainAxisAlignment.spaceBetween
                    : MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: plan.width,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...form,
                        if (!mobile && foot != null) ...[
                          SizedBox(height: plan.beforeFoot),
                          foot,
                        ],
                      ],
                    ),
                  ),
                  if (mobile && foot != null)
                    last(SizedBox(width: plan.width, child: foot)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _spaced(BuildContext context, AccountPart part, Widget child) {
    final spaced = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        part.eases
            ? AnimatedContainer(
                duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                curve: NamaaMotion.easeEnter,
                height: part.gap,
              )
            : SizedBox(height: part.gap),
        child,
      ],
    );
    return part.folds ? _folded(spaced) : spaced;
  }

  /// Closes up as the keyboard opens.
  Widget _folded(Widget child) {
    final t = _typing;
    return Offstage(
      offstage: t >= 1,
      child: ExcludeFocus(
        excluding: t > 0,
        child: ExcludeSemantics(
          excluding: t > 0,
          child: IgnorePointer(
            ignoring: t > 0,
            child: ClipRect(
              clipBehavior: t > 0 ? Clip.hardEdge : Clip.none,
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: 1 - t,
                child: Opacity(
                  opacity: 1 - t,
                  // [Align] would let it be narrower than the form.
                  child: SizedBox(width: double.infinity, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rises into its place after [wait], and takes nothing before that.
class _Arrives extends StatefulWidget {
  const _Arrives({
    required this.shown,
    required this.wait,
    required this.by,
    required this.child,
  });

  final bool shown;
  final int wait;
  final double by;
  final Widget child;

  @override
  State<_Arrives> createState() => _ArrivesState();
}

class _ArrivesState extends State<_Arrives> {
  Timer? _timer;
  bool _there = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _go();
  }

  @override
  void didUpdateWidget(_Arrives old) {
    super.didUpdateWidget(old);
    _go();
  }

  void _go() {
    if (!widget.shown || _there) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _timer?.cancel();
      _there = true;
    } else {
      _timer ??= Timer(
        Duration(milliseconds: widget.wait),
        () => setState(() => _there = true),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    excluding: !_there,
    child: IgnorePointer(
      ignoring: !_there,
      child: WelcomeRise(
        shown: widget.shown,
        by: widget.by,
        wait: widget.wait,
        child: widget.child,
      ),
    ),
  );
}

/// The last line of a screen: some words, and the way to another screen.
class AccountFoot extends StatelessWidget {
  const AccountFoot({super.key, required this.children});

  /// From the start of the line.
  final List<Widget> children;

  /// The words that are not the way on.
  static TextStyle style(BuildContext context) => NamaaText.label.copyWith(
    fontWeight: FontWeight.w400,
    color: NamaaColors.of(context).text2,
  );

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final line = Wrap(
      alignment: mobile ? WrapAlignment.center : WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: NamaaSpace.s2,
      children: children,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: mobile ? 48 : 40),
      child: mobile
          ? Padding(
              padding: const EdgeInsets.only(top: NamaaSpace.s2),
              child: Center(heightFactor: 1, child: line),
            )
          : Align(alignment: AlignmentDirectional.centerStart, child: line),
    );
  }
}
