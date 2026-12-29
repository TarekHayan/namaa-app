import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/pieces/form_news.dart';
import 'package:namaa/core/sign_in/pieces/other_ways.dart';
import 'package:namaa/core/sign_in/stage/account_plan.dart';
import 'package:namaa/core/sign_in/stage/account_stage.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// What creating an account and signing in are both made of.

NamaaField emailField(
  BuildContext context,
  AccountPlan plan,
  SignInState state, {
  required TextEditingController controller,
  required FocusNode focusNode,
  required ValueChanged<String> onChanged,
  required ValueChanged<String> onSubmitted,
  Widget? noteEnd,
}) {
  final strings = NamaaStrings.of(context);
  return NamaaField(
    key: const Key('field_email'),
    label: strings.accountEmail,
    kind: NamaaFieldKind.email,
    controller: controller,
    focusNode: focusNode,
    placeholder: strings.accountEmailHint,
    showsIcon: false,
    autofillHints: const [AutofillHints.username],
    textInputAction: TextInputAction.next,
    readOnly: state.busy,
    error: switch (state.emailProblem) {
      EmailProblem.malformed => strings.accountEmailWrongForm,
      EmailProblem.taken => strings.accountEmailTaken,
      null => null,
    },
    noteEnd: noteEnd,
    style: plan.field,
    labelStyle: plan.label,
    labelWidth: plan.labelWidth,
    labelGap: plan.labelGap,
    noteStyle: plan.mobile ? null : NamaaText.small,
    noteIndent: plan.noteIndent,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
  );
}

NamaaField passwordField(
  BuildContext context,
  AccountPlan plan,
  SignInState state, {
  required TextEditingController controller,
  required FocusNode focusNode,
  required String autofillHint,
  required ValueChanged<String> onChanged,
  required VoidCallback onSubmitted,
  String? help,
  String? error,
  Widget? noteEnd,
}) => NamaaField(
  key: const Key('field_password'),
  label: NamaaStrings.of(context).accountPassword,
  kind: NamaaFieldKind.password,
  controller: controller,
  focusNode: focusNode,
  autofillHints: [autofillHint],
  readOnly: state.busy,
  help: help,
  error: error,
  noteEnd: noteEnd,
  style: plan.field,
  labelStyle: plan.label,
  labelWidth: plan.labelWidth,
  labelGap: plan.labelGap,
  noteStyle: plan.mobile ? null : NamaaText.small,
  noteIndent: plan.noteIndent,
  onChanged: onChanged,
  onSubmitted: (_) => onSubmitted(),
);

/// The news of the screen, and the button under it.
List<AccountPart> mainButton(
  AccountPlan plan,
  SignInState state, {
  required String label,
  required String busyLabel,
  required VoidCallback onPressed,
}) => [
  AccountPart(FormNews(state.news), rises: false),
  AccountPart(
    NamaaButton(
      key: const Key('main_button'),
      label: label,
      onPressed: onPressed,
      expand: true,
      work: NamaaWork.other,
      busyLabel: busyLabel,
      status: state.busy ? NamaaButtonStatus.busy : NamaaButtonStatus.idle,
      style: plan.button,
    ),
    gap: state.news == null ? plan.beforeButton : plan.buttonAfterNews,
    eases: !plan.mobile,
  ),
];

/// The "or" line, and Google and Apple.
List<AccountPart> otherWays(
  BuildContext context,
  AccountPlan plan, {
  required bool apple,
}) {
  final strings = NamaaStrings.of(context);
  return [
    AccountPart(
      OrLine(
        offersApple(context, shown: apple) && plan.mobile
            ? strings.accountOrWith
            : strings.accountOr,
        key: const Key('or_line'),
      ),
      gap: plan.aroundOr,
      folds: true,
    ),
    AccountPart(
      // Signing in with them comes later.
      OtherWays(
        onGoogle: () {},
        onApple: () {},
        apple: apple,
        style: plan.social,
      ),
      gap: plan.aroundOr,
      folds: true,
    ),
  ];
}

/// The last line: the way to the other screen. Null [onPressed] keeps its look.
Widget otherScreen(
  BuildContext context, {
  required String words,
  required String link,
  required VoidCallback? onPressed,
}) => KeyedSubtree(
  key: const Key('bottom_line'),
  child: AccountFoot(
    children: [
      Text(words, style: AccountFoot.style(context)),
      NamaaLink(
        label: link,
        onPressed: onPressed,
        style: const NamaaStyle(text: NamaaText.label),
      ),
    ],
  ),
);
