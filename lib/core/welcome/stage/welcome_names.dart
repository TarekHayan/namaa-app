import 'package:flutter/widgets.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// What the pieces, the friends and the scenes are called.
extension WelcomePieceNames on WelcomePiece {
  String name(NamaaStrings strings) => switch (this) {
    WelcomePiece.tasks => strings.welcomePieceTasks,
    WelcomePiece.worship => strings.welcomePieceWorship,
    WelcomePiece.money => strings.welcomePieceMoney,
    WelcomePiece.training => strings.welcomePieceTraining,
    WelcomePiece.dates => strings.welcomePieceDates,
    WelcomePiece.projects => strings.welcomePieceProjects,
    WelcomePiece.reading => strings.welcomePieceReading,
    WelcomePiece.habits => strings.welcomePieceHabits,
  };

  IconData get icon => switch (this) {
    WelcomePiece.tasks => PhosphorIconsLight.listChecks,
    WelcomePiece.worship => PhosphorIconsLight.mosque,
    WelcomePiece.money => PhosphorIconsLight.wallet,
    WelcomePiece.training => PhosphorIconsLight.barbell,
    WelcomePiece.dates => PhosphorIconsLight.calendarBlank,
    WelcomePiece.projects => PhosphorIconsLight.kanban,
    WelcomePiece.reading => PhosphorIconsLight.bookOpen,
    WelcomePiece.habits => PhosphorIconsLight.repeat,
  };
}

extension WelcomeRacerNames on WelcomeRacer {
  String name(NamaaStrings strings) => switch (this) {
    WelcomeRacer.me => strings.welcomeMe,
    WelcomeRacer.sara => strings.welcomeFriendSara,
    WelcomeRacer.marwan => strings.welcomeFriendMarwan,
    WelcomeRacer.laila => strings.welcomeFriendLaila,
  };

  String initial(NamaaStrings strings) => switch (this) {
    WelcomeRacer.me => strings.welcomeMe,
    WelcomeRacer.sara => strings.welcomeFriendSaraInitial,
    WelcomeRacer.marwan => strings.welcomeFriendMarwanInitial,
    WelcomeRacer.laila => strings.welcomeFriendLailaInitial,
  };
}

extension WelcomeSceneWords on WelcomeScene {
  String title(NamaaStrings strings) => switch (this) {
    WelcomeScene.plant => strings.welcomePlantTitle,
    WelcomeScene.pieces => strings.welcomePiecesTitle,
    WelcomeScene.choose => strings.welcomeChooseTitle,
    WelcomeScene.friends => strings.welcomeFriendsTitle,
    WelcomeScene.offline => strings.welcomeOfflineTitle,
    WelcomeScene.end => strings.welcomeEndTitle,
  };

  /// Every line the scene can say. The first is the one it opens with.
  List<String> lines(NamaaStrings strings) => switch (this) {
    WelcomeScene.plant => [strings.welcomePlantText],
    WelcomeScene.pieces => [
      strings.welcomePiecesText,
      strings.welcomePiecesDone,
    ],
    WelcomeScene.choose => [
      strings.welcomeChooseText,
      for (var i = 1; i < WelcomePiece.values.length; i++)
        strings.welcomeChoosePicked(i),
      strings.welcomeChoosePickedAll,
    ],
    WelcomeScene.friends => [
      strings.welcomeFriendsText,
      strings.welcomeRaceWonAlone,
      strings.welcomeRaceWonFirst,
      strings.welcomeRaceLostSara,
      strings.welcomeRaceLostMarwan,
      strings.welcomeRaceLostLaila,
    ],
    WelcomeScene.offline => [
      strings.welcomeOfflineText,
      strings.welcomeOfflineBack,
    ],
    WelcomeScene.end => [strings.welcomeEndText],
  };
}

extension WelcomeLine on WelcomeState {
  /// The line of [scene] that shows now, by its place in the lines of it.
  int lineOf(WelcomeScene scene) => scene != this.scene
      ? 0
      : switch (scene) {
          WelcomeScene.plant || WelcomeScene.end => 0,
          WelcomeScene.pieces || WelcomeScene.offline => told ? 1 : 0,
          WelcomeScene.choose => chosen.length,
          WelcomeScene.friends => switch (winner) {
            null => 0,
            WelcomeRacer.me => friends.isEmpty ? 1 : 2,
            WelcomeRacer.sara => 3,
            WelcomeRacer.marwan => 4,
            WelcomeRacer.laila => 5,
          },
        };
}
