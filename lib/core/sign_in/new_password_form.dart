import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/pieces/autofill_username.dart';
import 'package:namaa/core/sign_in/pieces/form_parts.dart';
import 'package:namaa/core/sign_in/pieces/password_dots.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/sign_in/stage/account_plan.dart';
import 'package:namaa/core/sign_in/stage/account_stage.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Where a new password takes the place of a forgotten one.
class NewPasswordForm {
  const NewPasswordForm({
    required this.cubit,
    required this.password,
    required this.passwordFocus,
    required this.pot,
    required this.onSave,
    required this.onSignIn,
  });

  final SignInCubit cubit;
  final TextEditingController password;
  final FocusNode passwordFocus;
  final PottedPlantController pot;

  /// The main button.
  final VoidCallback onSave;

  /// Gives it up.
  final VoidCallback onSignIn;

  AccountContent content(BuildContext context, SignInState state) {
    final strings = NamaaStrings.of(context);
    return AccountContent(
      id: SignInScreen.newPassword,
      title: strings.newPasswordTitle,
      sentence: strings.newPasswordText,
      needs: 500,
      parts: (context, plan) => _parts(context, plan, state),
      foot: otherScreen(
        context,
        words: strings.forgotRemembered,
        link: strings.accountGoSignIn,
        onPressed: state.busy ? null : onSignIn,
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
        AutofillUsername(
          state.email.trim(),
          child: passwordField(
            context,
            plan,
            state,
            controller: password,
            focusNode: passwordFocus,
            autofillHint: AutofillHints.newPassword,
            help: strings.accountPasswordRule,
            error: switch (state.passwordProblem) {
              PasswordProblem.short => strings.accountPasswordShort,
              PasswordProblem.leaked => strings.accountPasswordLeaked,
              PasswordProblem.empty || null => null,
            },
            noteEnd: state.passwordProblem == null
                ? PasswordDots(state.letters)
                : null,
            onChanged: (text) {
              cubit.passwordChanged(text);
              pot.stir();
            },
            onSubmitted: onSave,
          ),
        ),
        gap: plan.beforeFields,
      ),
      ...mainButton(
        plan,
        state,
        label: strings.newPasswordButton,
        busyLabel: strings.newPasswordBusy,
        onPressed: onSave,
      ),
    ];
  }
}
