import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/open_account.dart';

/// Who uses the app on this device.
sealed class AccountState {
  const AccountState();
}

/// The app has just started and looks for the account it had.
final class AccountOpening extends AccountState {
  const AccountOpening();
}

/// The account is on this device, but its file could not be opened now.
final class AccountFailed extends AccountState {
  const AccountFailed();
}

/// Nobody is signed in on this device.
final class SignedOut extends AccountState {
  const SignedOut({this.byServer = false, this.usedBefore = false});

  /// The server signed this device out. Signing in says so until somebody
  /// enters, or signs out by themself.
  final bool byServer;

  /// An account was open here once.
  final bool usedBefore;

  @override
  bool operator ==(Object other) =>
      other is SignedOut &&
      other.byServer == byServer &&
      other.usedBefore == usedBefore;

  @override
  int get hashCode => Object.hash(byServer, usedBefore);
}

/// An account is open on this device.
sealed class AccountHere extends AccountState {
  const AccountHere(this.account);

  final OpenAccount account;
}

/// Its data is on its way here for the first time.
final class GettingReady extends AccountHere {
  const GettingReady(super.account);
}

/// Its data is here, so the account is open with it.
sealed class AccountWithData extends AccountHere {
  const AccountWithData(super.account, {this.about = const AboutUser()});

  /// What the account had saved when it was read.
  final AboutUser about;
}

/// It has not said who the user is. The app opens once it has.
final class Onboarding extends AccountWithData {
  const Onboarding(super.account, {this.googleName, super.about});

  /// Google's whole name of the user.
  final String? googleName;
}

final class SignedIn extends AccountWithData {
  const SignedIn(super.account, {super.about});
}
