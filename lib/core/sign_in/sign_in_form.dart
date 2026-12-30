import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/pieces/form_parts.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/sign_in/stage/account_plan.dart';
import 'package:namaa/core/sign_in/stage/account_stage.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Where a person with an account goes in.
class SignInForm {
  const SignInForm({
    required this.cubit,
    required this.email,
    required this.password,
    required this.emailFocus,
    required this.passwordFocus,
    required this.pot,
    required this.onSignIn,
    required this.onEmailDone,
    required this.onGoogle,
    required this.onForgot,
    required this.onCreate,
    required this.apple,
  });

  final SignInCubit cubit;
  final TextEditingController email;
  final TextEditingController password;
  final FocusNode emailFocus;
  final FocusNode passwordFocus;
  final PottedPlantController pot;

  /// The main button.
  final VoidCallback onSignIn;
  final ValueChanged<String> onEmailDone;
  final VoidCallback onGoogle;
  final VoidCallback onForgot;

  /// To the screen that makes an account.
  final VoidCallback onCreate;
  final bool apple;

  AccountContent content(BuildContext context, SignInState state) {
    final strings = NamaaStrings.of(context);
    return AccountContent(
      id: SignInScreen.signIn,
      title: strings.signInTitle,
      sentence: state.safety ? strings.signInSafety : strings.signInText,
      needs: 690,
      parts: (context, plan) => _parts(context, plan, state),
      foot: otherScreen(
        context,
        words: strings.signInNoAccount,
        link: strings.signInGoCreate,
        onPressed: state.busy ? null : onCreate,
      ),
    );
  }

  List<AccountPart> _parts(
    BuildContext context,
    AccountPlan plan,
    SignInState state,
  ) {
    final strings = NamaaStrings.of(context);
    return [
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
      AccountPart(
        passwordField(
          context,
          plan,
          state,
          controller: password,
          focusNode: passwordFocus,
          autofillHint: AutofillHints.password,
          error: state.passwordProblem == PasswordProblem.empty
              ? strings.signInPasswordEmpty
              : null,
          // Large words wrap inside the line.
          noteEnd: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: plan.width - plan.noteIndent * 2 - NamaaSpace.s3,
            ),
            child: NamaaLink(
              key: const Key('forgot_link'),
              label: strings.signInForgot,
              onPressed: state.busy ? null : onForgot,
              style: const NamaaStyle(text: NamaaText.labelSmall),
            ),
          ),
          onChanged: (text) {
            cubit.passwordChanged(text);
            pot.stir();
          },
          onSubmitted: onSignIn,
        ),
        gap: plan.between,
      ),
      ...mainButton(
        plan,
        state,
        label: strings.signInButton,
        busyLabel: strings.signInBusy,
        onPressed: onSignIn,
      ),
      ...otherWays(
        context,
        plan,
        apple: apple,
        onGoogle: onGoogle,
        googleBusy: state.googleChosen,
      ),
    ];
  }
}
