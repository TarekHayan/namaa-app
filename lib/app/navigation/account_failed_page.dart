import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/navigation/plain_page.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The account is on this device, but could not be opened now.
class AccountFailedPage extends StatefulWidget {
  const AccountFailedPage({super.key});

  @override
  State<AccountFailedPage> createState() => _AccountFailedPageState();
}

class _AccountFailedPageState extends State<AccountFailedPage> {
  NamaaRetryStatus _retrying = NamaaRetryStatus.idle;

  Future<void> _retry() async {
    final account = context.read<AccountCubit>();
    setState(() => _retrying = NamaaRetryStatus.trying);
    await account.open();
    if (!mounted) return;
    final failed = account.state is AccountFailed;
    // The place that opens fades in over the check.
    setState(
      () =>
          _retrying = failed ? NamaaRetryStatus.idle : NamaaRetryStatus.solved,
    );
    if (!failed) return;
    NamaaToasts.show(
      context,
      NamaaToast(
        NamaaStrings.of(context).accountFailed,
        kind: NamaaToastKind.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    return PlainPage(
      child: NamaaErrorState(
        icon: const NamaaIcon(PhosphorIconsLight.lockKey),
        title: strings.accountFailed,
        description: strings.accountFailedHint,
        status: _retrying,
        onRetry: _retry,
      ),
    );
  }
}
