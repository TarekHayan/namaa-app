import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/pieces/code_boxes.dart';
import 'package:namaa/core/sign_in/pieces/code_message.dart';
import 'package:namaa/core/sign_in/pieces/form_news.dart';
import 'package:namaa/core/sign_in/stage/account_plan.dart';
import 'package:namaa/core/sign_in/stage/account_stage.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Where a person writes the code that came to their email.
class CodeForm {
  const CodeForm({
    required this.code,
    required this.focus,
    required this.emailKey,
    required this.slow,
    required this.flew,
    required this.flying,
    required this.onBack,
    required this.onResend,
    required this.onTyped,
    required this.onGathered,
  });

  final TextEditingController code;
  final FocusNode focus;

  /// Where the email is, for the one that flies there.
  final Key emailKey;

  /// The check has taken long enough to be told.
  final bool slow;

  /// The email comes by flying, so its line does not move as the others do.
  final bool flew;

  /// It is still on its way.
  final bool flying;
  final VoidCallback onBack;
  final VoidCallback onResend;
  final void Function(String digits, {required bool grew}) onTyped;
  final ValueChanged<Offset> onGathered;

  AccountContent content(BuildContext context, SignInState state) {
    final strings = NamaaStrings.of(context);
    return AccountContent(
      id: SignInScreen.code,
      title: strings.codeTitle,
      sentence: switch (state.flow) {
        CodeFlow.create => strings.codeTextCreate,
        CodeFlow.confirm => strings.codeTextConfirm,
        CodeFlow.forgot => strings.codeTextForgot,
      },
      needs: 470,
      footFolds: false,
      parts: (context, plan) => _parts(context, plan, state),
      foot: KeyedSubtree(
        key: const Key('bottom_line'),
        child: _CodeFoot(
          kind: state.codeKind,
          email: state.email,
          expired: state.message == CodeMessage.expired,
          held: state.codeHeld,
          onResend: state.resending || state.codeHeld ? null : onResend,
        ),
      ),
    );
  }

  List<AccountPart> _parts(
    BuildContext context,
    AccountPlan plan,
    SignInState state,
  ) => [
    AccountPart(
      _EmailLine(
        state.email.trim(),
        plan: plan,
        emailKey: emailKey,
        hidden: flying,
        onChange: state.codeHeld ? null : onBack,
      ),
      // Where the flying email lands does not move.
      moves: !flew,
    ),
    AccountPart(
      CodeBoxes(
        controller: code,
        focusNode: focus,
        plan: plan,
        message: state.message,
        slow: slow,
        accepted: state.accepted,
        refusals: state.refusals,
        resends: state.resends,
        onTyped: onTyped,
        onGathered: onGathered,
      ),
      gap: 32,
    ),
    AccountPart(
      CodeMessageLine(
        state.message == CodeMessage.checking && !slow
            ? CodeMessage.none
            : state.message,
        style: plan.message,
      ),
      gap: 12,
    ),
    AccountPart(FormNews(state.news), rises: false),
  ];
}

/// The email that the code went to, and the way to change it.
class _EmailLine extends StatelessWidget {
  const _EmailLine(
    this.email, {
    required this.plan,
    required this.emailKey,
    required this.hidden,
    required this.onChange,
  });

  final String email;
  final AccountPlan plan;
  final Key emailKey;
  final bool hidden;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    key: const Key('email_line'),
    constraints: const BoxConstraints(minHeight: 28),
    child: Row(
      mainAxisAlignment: NamaaDevice.isMobile(context)
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      spacing: 12,
      children: [
        Flexible(
          child: Opacity(
            opacity: hidden ? 0 : 1,
            alwaysIncludeSemantics: true,
            child: KeyedSubtree(
              key: const Key('email_text'),
              child: Text(
                email,
                key: emailKey,
                textDirection: TextDirection.ltr,
                style: codeEmailStyle(context, plan.email),
              ),
            ),
          ),
        ),
        NamaaLink(
          label: NamaaStrings.of(context).codeChangeEmail,
          onPressed: onChange,
          style: const NamaaStyle(text: NamaaText.label),
        ),
      ],
    ),
  );
}

/// The email is written in the font of the system, where each letter of an
/// address is told apart.
TextStyle codeEmailStyle(BuildContext context, TextStyle sizes) {
  final system = Typography.material2021(platform: Theme.of(context).platform)
      .black
      .bodyMedium!;
  return sizes.copyWith(
    fontFamily: system.fontFamily,
    fontFamilyFallback: system.fontFamilyFallback,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
    color: NamaaColors.of(context).text,
  );
}

/// The wait for another code, and then the way to ask for it.
class _CodeFoot extends StatefulWidget {
  const _CodeFoot({
    required this.kind,
    required this.email,
    required this.expired,
    required this.held,
    required this.onResend,
  });

  final CodeKind kind;
  final String email;

  /// An old code is not waited for.
  final bool expired;

  /// The code is being looked at, or was taken: the wait goes on as it was, and
  /// does not end because the code is used.
  final bool held;
  final VoidCallback? onResend;

  @override
  State<_CodeFoot> createState() => _CodeFootState();
}

class _CodeFootState extends State<_CodeFoot> {
  Timer? _second;
  DateTime? _ends;

  @override
  void dispose() {
    _second?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final codes = context.read<AccountCubit>().codes;
    final now = codes.now();
    if (!widget.held || _ends == null) {
      _ends = now.add(codes.untilNext(widget.kind, widget.email));
    }
    final left = _ends!.difference(now);
    final waits = !widget.expired && left > Duration.zero;
    if (!waits) {
      _second?.cancel();
      _second = null;
    } else if (!(_second?.isActive ?? false)) {
      _second = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    }
    final style = AccountFoot.style(context);
    return AccountFoot(
      children: waits
          ? [
              Text(strings.codeResendIn, style: style),
              _Counter(
                (left.inMilliseconds / 1000).ceil(),
                style: style.copyWith(color: NamaaColors.of(context).text),
              ),
            ]
          : [
              NamaaLink(
                label: strings.codeResend,
                onPressed: widget.onResend,
                style: const NamaaStyle(text: NamaaText.label),
              ),
            ],
    );
  }
}

/// Minutes and seconds in cells, so that the line stands still.
class _Counter extends StatelessWidget {
  const _Counter(this.seconds, {required this.style});

  final int seconds;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final time = '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';
    final em = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    return Semantics(
      key: const Key('counter'),
      label: time,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          for (final sign in time.split(''))
            SizedBox(
              width: em * (sign == ':' ? 0.35 : NamaaText.digitCell),
              child: Text(sign, textAlign: TextAlign.center, style: style),
            ),
        ],
      ),
    );
  }
}
