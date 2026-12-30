import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/stage/account_stage.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// What shows while Google asks the person in the browser.
class BrowserForm {
  const BrowserForm({required this.onAgain, required this.onCancel});

  final VoidCallback onAgain;
  final VoidCallback onCancel;

  AccountContent content(BuildContext context) {
    final strings = NamaaStrings.of(context);
    return AccountContent(
      id: SignInScreen.browser,
      title: strings.googleTitle,
      sentence: strings.googleText,
      needs: 500,
      parts: (context, plan) => [
        AccountPart(
          Wrap(
            spacing: NamaaSpace.s2,
            runSpacing: NamaaSpace.s2,
            children: [
              NamaaButton(
                key: const Key('google_again'),
                label: strings.googleAgain,
                kind: NamaaButtonKind.secondary,
                onPressed: onAgain,
                style: plan.readyButton,
              ),
              NamaaButton(
                key: const Key('google_cancel'),
                label: strings.googleCancel,
                kind: NamaaButtonKind.text,
                onPressed: onCancel,
                style: plan.readyButton,
              ),
            ],
          ),
          gap: NamaaSpace.s4,
        ),
      ],
    );
  }
}
