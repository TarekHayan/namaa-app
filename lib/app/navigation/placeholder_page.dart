import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/navigation/plain_page.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/core/sign_in/sign_out.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Stands where the first designed screens will be.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) => PlainPage(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: NamaaSpace.s3,
      children: [
        const Text('Namaa'),
        // Until Settings exist.
        NamaaButton(
          key: const Key('placeholder_out'),
          label: NamaaStrings.of(context).signOutButton,
          onPressed: () =>
              unawaited(askToSignOut(context, context.read<OpenAccount>())),
        ),
      ],
    ),
  );
}
