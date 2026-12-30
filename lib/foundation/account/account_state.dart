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

/// The account is open, and its data is on its way here for the first time.
final class GettingReady extends AccountState {
  const GettingReady(this.account);

  final OpenAccount account;
}

final class SignedIn extends AccountState {
  const SignedIn(this.account);

  final OpenAccount account;
}
