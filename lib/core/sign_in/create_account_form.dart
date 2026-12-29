import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/pieces/form_parts.dart';
import 'package:namaa/core/sign_in/pieces/password_dots.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/sign_in/stage/account_plan.dart';
import 'package:namaa/core/sign_in/stage/account_stage.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// The line about the terms is built and stays hidden until there are terms.
const termsShown = false;

/// Where a person makes their account.
class CreateAccountForm {
  const CreateAccountForm({
    required this.cubit,
    required this.email,
    required this.password,
    required this.emailFocus,
    required this.passwordFocus,
    required this.pot,
    required this.onCreate,
    required this.onEmailDone,
    required this.onSignIn,
    required this.apple,
    required this.terms,
  });

  final SignInCubit cubit;
  final TextEditingController email;
  final TextEditingController password;
  final FocusNode emailFocus;
  final FocusNode passwordFocus;
  final PottedPlantController pot;
  final VoidCallback onCreate;
  final ValueChanged<String> onEmailDone;
  final VoidCallback onSignIn;
  final bool apple;
  final bool terms;

  AccountContent content(BuildContext context, SignInState state) {
    final strings = NamaaStrings.of(context);
    return AccountContent(
      id: SignInScreen.create,
      title: strings.accountCreateTitle,
      sentence: strings.accountCreateText,
      needs: terms ? 720 : 680,
      parts: (context, plan) => _parts(context, plan, state),
      foot: otherScreen(
        context,
        words: strings.accountHaveOne,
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
        emailField(
          context,
          plan,
          state,
          controller: email,
          focusNode: emailFocus,
          noteEnd: state.emailProblem == EmailProblem.taken
              ? NamaaLink(
                  label: strings.accountEmailTakenGo,
                  onPressed: state.busy ? null : onSignIn,
                  style: const NamaaStyle(text: NamaaText.labelSmall),
                )
              : null,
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
          onSubmitted: onCreate,
        ),
        gap: plan.between,
      ),
      ...mainButton(
        plan,
        state,
        label: strings.accountCreateButton,
        busyLabel: strings.accountCreateBusy,
        onPressed: onCreate,
      ),
      if (terms) AccountPart(const _Terms(), folds: true),
      ...otherWays(context, plan, apple: apple),
    ];
  }
}

class _Terms extends StatelessWidget {
  const _Terms();

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final colors = NamaaColors.of(context);
    final style = NamaaText.small.copyWith(color: colors.text2);
    // The Arabic "and" is written onto the word after it.
    final space = Localizations.localeOf(context).languageCode == 'ar'
        ? ''
        : ' ';
    InlineSpan link(String label) => WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      // The line around it already scales it.
      child: MediaQuery.withNoTextScaling(
        child: NamaaLink(
          label: label,
          onPressed: () {},
          style: const NamaaStyle(text: NamaaText.labelSmall),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${strings.accountTermsStart} '),
            link(strings.accountTerms),
            TextSpan(text: ' ${strings.accountTermsAnd}$space'),
            link(strings.accountPrivacy),
          ],
        ),
        key: const Key('terms'),
        style: style,
        textAlign: NamaaDevice.isMobile(context)
            ? TextAlign.center
            : TextAlign.start,
      ),
    );
  }
}
