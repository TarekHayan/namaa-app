import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/pieces/form_parts.dart';
import 'package:namaa/core/sign_in/stage/account_stage.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Where a person with a forgotten password writes their email.
class ForgotForm {
  const ForgotForm({
    required this.cubit,
    required this.email,
    required this.emailFocus,
    required this.onSend,
    required this.onEmailDone,
    required this.onSignIn,
  });

  final SignInCubit cubit;
  final TextEditingController email;
  final FocusNode emailFocus;

  /// The main button.
  final VoidCallback onSend;
  final ValueChanged<String> onEmailDone;

  /// Back to signing in.
  final VoidCallback onSignIn;

  AccountContent content(BuildContext context, SignInState state) {
    final strings = NamaaStrings.of(context);
    return AccountContent(
      id: SignInScreen.forgot,
      title: strings.forgotTitle,
      sentence: strings.forgotText,
      needs: 500,
      parts: (context, plan) => [
        AccountPart(
          emailField(
            context,
            plan,
            state,
            controller: email,
            focusNode: emailFocus,
            onChanged: cubit.emailChanged,
            onSubmitted: onEmailDone,
          ),
          gap: plan.beforeFields,
        ),
        ...mainButton(
          plan,
          state,
          label: strings.forgotButton,
          busyLabel: strings.forgotBusy,
          onPressed: onSend,
        ),
      ],
      foot: otherScreen(
        context,
        words: strings.forgotRemembered,
        link: strings.accountGoSignIn,
        onPressed: state.busy ? null : onSignIn,
      ),
    );
  }
}
