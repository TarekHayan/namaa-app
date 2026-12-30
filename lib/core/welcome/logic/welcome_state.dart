import 'package:freezed_annotation/freezed_annotation.dart';

part 'welcome_state.freezed.dart';

/// The six scenes of Welcome, in order.
enum WelcomeScene {
  plant,
  pieces,
  choose,
  friends,
  offline,
  end;

  /// The scene [by] places after this one, or null when there is none.
  WelcomeScene? step(int by) {
    final to = index + by;
    return to < 0 || to >= values.length ? null : values[to];
  }
}

/// What the hand can touch.
sealed class WelcomeTarget {}

/// The eight parts of a life that Welcome shows.
enum WelcomePiece implements WelcomeTarget {
  tasks,
  worship,
  money,
  training,
  dates,
  projects,
  reading,
  habits;

  /// The order of the number keys, from 1 to 8.
  static const List<WelcomePiece> numbered = [
    tasks,
    training,
    worship,
    dates,
    money,
    projects,
    reading,
    habits,
  ];
}

/// Who runs in the race. They are examples, not Friends of the user.
enum WelcomeRacer implements WelcomeTarget {
  me,
  sara,
  marwan,
  laila;

  static const List<WelcomeRacer> friends = [sara, marwan, laila];
}

/// What a scene asks for. It goes once it is done.
enum WelcomeHint { plant, pieces, choose, friends, race, tick, internet }

/// The rest of what the hand touches. The task is the second one on the device
/// of the user.
enum WelcomeSpot implements WelcomeTarget { plant, internet, task }

/// The hand that does the scene for a person who has not tried anything.
@freezed
abstract class WelcomeHand with _$WelcomeHand {
  const factory WelcomeHand(
    WelcomeTarget spot, {
    @Default(Duration(milliseconds: 480)) Duration glide,
    @Default(false) bool pressed,

    /// It pulls the piece to its place, on the computer.
    @Default(false) bool pulls,
  }) = _WelcomeHand;
}

/// Where the story is, and what was tried in its scene. Nothing of it is saved.
@freezed
abstract class WelcomeState with _$WelcomeState {
  const WelcomeState._();

  const factory WelcomeState({
    @Default(WelcomeScene.plant) WelcomeScene scene,

    /// Grows each time a scene starts, also when it is the same one again.
    @Default(0) int round,

    /// The furthest scene that opens at once.
    @Default(WelcomeScene.plant) WelcomeScene reached,

    /// The seed has not grown yet: only the plant shows.
    @Default(false) bool opening,

    /// The plant answers to the finger, the mouse and the phone.
    @Default(false) bool awakePlant,

    /// What the scene asks for is done, so the story can go on.
    @Default(false) bool done,
    @Default(false) bool touched,

    /// The scene says its second line.
    @Default(false) bool told,
    WelcomeHint? hint,
    WelcomeHand? hand,

    /// The hand is on the Space key.
    @Default(false) bool handOnSpace,

    /// Touches of the plant, up to 4.
    @Default(0) int pokes,

    /// Pieces that are not in their place, and those that came to life in it.
    @Default(<WelcomePiece>{}) Set<WelcomePiece> loose,
    @Default(<WelcomePiece>{}) Set<WelcomePiece> settled,
    @Default(<WelcomePiece>{}) Set<WelcomePiece> chosen,

    /// Only the chosen pieces show, and they fill the stage.
    @Default(false) bool onlyChosen,
    @Default(<WelcomeRacer>[]) List<WelcomeRacer> friends,

    /// From 0, the start, to 1, the flag.
    @Default(<WelcomeRacer, double>{}) Map<WelcomeRacer, double> race,
    WelcomeRacer? winner,

    /// The tasks of the shared project.
    @Default([false, false, false]) List<bool> project,
    @Default(false) bool online,

    /// The tasks on the device of the user, and on the other one.
    @Default([false, false, false]) List<bool> here,
    @Default([false, false, false]) List<bool> there,

    /// The start button was pressed.
    @Default(false) bool leaving,
  }) = _WelcomeState;

  /// Tasks that the other device does not have yet.
  int get waiting => [
    for (var i = 0; i < here.length; i++)
      if (here[i] != there[i]) i,
  ].length;
}

/// How the phone answers. These are more than the rest of the app uses, and
/// approved for Welcome only.
enum WelcomeBuzz { tick, light, medium, success }

/// What happens once and leaves nothing in the state.
sealed class WelcomeEvent {
  const WelcomeEvent();
}

class WelcomeBuzzed extends WelcomeEvent {
  const WelcomeBuzzed(this.buzz);
  final WelcomeBuzz buzz;
}

/// Going on was asked for before the scene was tried.
class WelcomeNotYet extends WelcomeEvent {
  const WelcomeNotYet();
}

/// The seed reached the ground.
class WelcomeSown extends WelcomeEvent {
  const WelcomeSown();
}

/// 1 pushes the plant to the right, and -1 to the left.
class WelcomePoked extends WelcomeEvent {
  const WelcomePoked(this.direction);
  final int direction;
}

/// All pieces are in place, and a wave goes over them.
class WelcomeGathered extends WelcomeEvent {
  const WelcomeGathered();
}

/// The user took a step in the race.
class WelcomeRan extends WelcomeEvent {
  const WelcomeRan();
}

/// The user reached the flag first.
class WelcomeWon extends WelcomeEvent {
  const WelcomeWon();
}

/// The services are round the plant and the start button is there.
class WelcomeReady extends WelcomeEvent {
  const WelcomeReady();
}

/// The task with this number leaves for the other device.
class WelcomeSent extends WelcomeEvent {
  const WelcomeSent(this.task);
  final int task;
}
