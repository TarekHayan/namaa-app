import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/foundation/account/open_account.dart';

/// Gives every place inside it the account that is open:
/// `context.read<OpenAccount>()`.
class AccountPlaces extends StatefulWidget {
  const AccountPlaces({super.key, required this.account, required this.child});

  /// Asked once: the places on their way out still have their account.
  final OpenAccount Function() account;
  final Widget child;

  @override
  State<AccountPlaces> createState() => _AccountPlacesState();
}

class _AccountPlacesState extends State<AccountPlaces> {
  late final OpenAccount _account;

  @override
  void initState() {
    super.initState();
    _account = widget.account()..entered();
  }

  @override
  void dispose() {
    _account.left();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepositoryProvider.value(value: _account, child: widget.child);
}
