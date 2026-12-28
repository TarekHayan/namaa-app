import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:namaa/core/welcome/logic/welcome_cubit.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_world.dart';

/// What the parts of Welcome share: the story, the world of its stage, and
/// where the things that are touched or flown over are.
class WelcomeParts {
  WelcomeParts(this.cubit, this.world);

  final WelcomeCubit cubit;
  final WelcomeWorld world;

  final stage = GlobalKey();
  final start = GlobalKey();
  final flag = GlobalKey();
  final internet = GlobalKey();
  final here = List.generate(3, (_) => GlobalKey());
  final there = List.generate(3, (_) => GlobalKey());
  final avatars = {
    for (final friend in WelcomeRacer.friends) friend: GlobalKey(),
  };

  /// The keys that are down now, for the ones that are drawn on the page.
  final ValueNotifier<Set<LogicalKeyboardKey>> keys = ValueNotifier({});

  /// Steps of the user in the race, for the jump of their circle.
  final ValueNotifier<int> steps = ValueNotifier(0);

  void dispose() {
    keys.dispose();
    steps.dispose();
  }

  RenderBox? get stageBox =>
      stage.currentContext?.findRenderObject() as RenderBox?;

  /// The middle of the widget with [key], on the stage.
  Offset? middleOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final stage = stageBox;
    if (box == null || stage == null || !box.hasSize) return null;
    return box.localToGlobal(box.size.center(Offset.zero), ancestor: stage);
  }

  /// Where the hand goes for a [WelcomeHand.spot].
  Offset? middleOfSpot(Object spot) => switch (spot) {
    WelcomeSpot.plant => world.plan.center,
    WelcomeSpot.internet => middleOf(internet),
    final WelcomePiece piece => world.pieces[piece]!.pose.rect.center,
    final WelcomeRacer friend => middleOf(avatars[friend]!),
    final int task => middleOf(here[task]),
    _ => null,
  };
}

class WelcomeScope extends InheritedWidget {
  const WelcomeScope({super.key, required this.parts, required super.child});

  final WelcomeParts parts;

  static WelcomeParts of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WelcomeScope>()!.parts;

  @override
  bool updateShouldNotify(WelcomeScope old) => old.parts != parts;
}
