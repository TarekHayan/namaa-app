import 'package:flutter/widgets.dart';

abstract final class NamaaMotion {
  /// Press and color change.
  static const Duration fastEnter = Duration(milliseconds: 180);
  static const Duration fastExit = Duration(milliseconds: 180);

  /// An element moving to its place.
  static const Duration baseEnter = Duration(milliseconds: 360);
  static const Duration baseExit = Duration(milliseconds: 180);

  /// A card or window appearing, a progress bar filling, the theme spreading.
  static const Duration calmEnter = Duration(milliseconds: 640);
  static const Duration calmExit = Duration(milliseconds: 360);

  /// The mobile dock growing into the add panel.
  static const Duration morphEnter = Duration(milliseconds: 480);
  static const Duration morphExit = Duration(milliseconds: 360);

  /// The tiles of that panel rise one after the other: the wait before the
  /// first, and between each two.
  static const Duration tileLead = Duration(milliseconds: 40);
  static const Duration tileStep = Duration(milliseconds: 24);

  static const Curve easeEnter = Cubic(0.16, 1, 0.3, 1);
  static const Curve easeExit = Cubic(0.7, 0, 0.84, 0);

  /// The dock growing, and what moves from one place to another on Welcome and
  /// the screens of the account.
  static const Curve easeMorph = Cubic(0.4, 0, 0.1, 1);

  /// The theme change, and the app opening as a circle.
  static const Curve easeSpread = Cubic(0.45, 0, 0.2, 1);

  /// A step of the mouse wheel: most of the way in about 150ms, with no bounce.
  static final SpringDescription wheel = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 1000,
  );

  /// [duration], or zero when the user asked to reduce motion.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Waiting times, not motion: reduce motion does not change them.
abstract final class NamaaTiming {
  static const Duration longPress = Duration(milliseconds: 500);
  static const Duration toast = Duration(seconds: 4);

  /// Errors, and anything the user can still undo.
  static const Duration toastLong = Duration(seconds: 6);

  /// How long a button shows that its action is done.
  static const Duration done = Duration(milliseconds: 1600);

  /// The same inside a dialog, before it closes.
  static const Duration dialogDone = Duration(milliseconds: 700);

  /// Signing out: each number of what is being saved stays at least this long,
  /// and the drop of each falls this long after it shows.
  static const Duration numberStays = Duration(milliseconds: 900);
  static const Duration dropLeaves = Duration(milliseconds: 260);

  /// The plant falls asleep, then the account is left.
  static const Duration fallsAsleep = Duration(milliseconds: 900);

  /// A single choice closes after its icon has moved.
  static const Duration choiceClose = Duration(milliseconds: 560);

  /// A desktop choice shows its icon first, then the check mark.
  static const Duration choiceCheck = Duration(milliseconds: 720);

  /// The pencil of a row moves, then what it opens comes.
  static const Duration actionOpen = Duration(milliseconds: 300);

  /// The moment the lid of the trash shuts.
  static const Duration trashShut = Duration(milliseconds: 820);

  /// A command shows what its icon means, then the menu closes.
  static const Duration commandClose = Duration(milliseconds: 240);
  static const Duration hapticGap = Duration(milliseconds: 40);

  /// Typing has stopped, and the rules of a new password are read out.
  static const Duration rulesRead = Duration(milliseconds: 900);
}
