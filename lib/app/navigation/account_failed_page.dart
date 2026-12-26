import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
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
  bool _trying = false;

  Future<void> _retry() async {
    final account = context.read<AccountCubit>();
    setState(() => _trying = true);
    await account.open();
    if (!mounted) return;
    setState(() => _trying = false);
    if (account.state is! AccountFailed) return;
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
    return Scaffold(
      body: Stack(
        children: [
          Center(
            child: NamaaErrorState(
              icon: const NamaaIcon(PhosphorIconsLight.lockKey),
              title: strings.accountFailed,
              description: strings.accountFailedHint,
              status: _trying ? NamaaRetryStatus.trying : NamaaRetryStatus.idle,
              onRetry: _retry,
            ),
          ),
          const NamaaWindowBar(),
        ],
      ),
    );
  }
}
