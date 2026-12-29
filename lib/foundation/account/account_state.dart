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

final class SignedOut extends AccountState {
  const SignedOut();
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
