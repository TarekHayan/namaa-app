/// The times of the story, as approved in the design.
abstract final class WelcomeTimes {
  static const seed = Duration(milliseconds: 260);
  static const sown = Duration(milliseconds: 910);
  static const words = Duration(milliseconds: 2100);

  /// The plant answers this long after it starts to grow, counted from
  /// [plantStart] when a seed came first.
  static const plantReady = Duration(milliseconds: 1600);
  static const plantStart = Duration(milliseconds: 1900);

  static const hint = Duration(milliseconds: 700);
  static const piecesHint = Duration(milliseconds: 900);

  /// Without a touch the hand shows how after this. With less motion there is
  /// no hand, and the scene is done for the user.
  static const hand = Duration(milliseconds: 6000);

  /// A scene that was tried and left ends by itself after this.
  static const quiet = Duration(milliseconds: 7000);

  /// From the end of a scene to the next one.
  static const onAfterPlay = Duration(milliseconds: 9000);
  static const onAlone = Duration(milliseconds: 2800);
  static const onAlonePlant = Duration(milliseconds: 1800);

  static const settles = Duration(milliseconds: 300);
  static const gathered = Duration(milliseconds: 480);
  static const betweenPieces = Duration(milliseconds: 70);

  static const choiceRests = Duration(milliseconds: 1700);
  static const choiceRestsStill = Duration(milliseconds: 1200);

  static const holdStep = Duration(milliseconds: 210);
  static const friendStep = Duration(milliseconds: 120);
  static const afterRace = Duration(milliseconds: 900);

  static const sendLead = Duration(milliseconds: 320);
  static const betweenSends = Duration(milliseconds: 160);
  static const flight = Duration(milliseconds: 560);

  static const orbit = Duration(milliseconds: 900);
  static const betweenServices = Duration(milliseconds: 75);
  static const desktopStart = Duration(milliseconds: 1500);
  static const startReady = Duration(milliseconds: 2100);

  /// From pressing start until the services are in the plant.
  static const swells = Duration(milliseconds: 520);

  /// From pressing start to the next page, where the plant goes on.
  static const leave = Duration(milliseconds: 760);
}
