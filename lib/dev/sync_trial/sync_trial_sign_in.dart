import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/failure.dart';

String tr(BuildContext context, String ar, String en) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

/// Where the trial begins on a new device, and after signing out.
class TrialSignIn extends StatelessWidget {
  const TrialSignIn({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: NamaaPage(
      title: tr(context, 'تجربة المزامنة', 'The sync trial'),
      reading: true,
      child: const TrialSignInForm(),
    ),
  );
}

class TrialSignInForm extends StatefulWidget {
  const TrialSignInForm({super.key});

  @override
  State<TrialSignInForm> createState() => _TrialSignInFormState();
}

class _TrialSignInFormState extends State<TrialSignInForm> {
  final _email = TextEditingController(), _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy) return;
    setState(() => _busy = true);
    final failure = await context.read<AccountCubit>().signIn(
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure == null) return;
    NamaaHaptics.error(context);
    NamaaToasts.show(
      context,
      NamaaToast(switch (failure) {
        Failure.offline => tr(
          context,
          'مفيش اتصال بالسيرفر، جرّب تاني',
          'No connection to the server, try again',
        ),
        Failure.notAllowed => tr(
          context,
          'الإيميل أو كلمة السر غلط',
          'Wrong email or password',
        ),
        _ => tr(context, 'حصلت مشكلة: $failure', 'A problem: $failure'),
      }, kind: NamaaToastKind.error),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: NamaaSpace.s3,
    children: [
      NamaaField(
        label: tr(context, 'إيميل حساب التجربة', 'Email of the trial account'),
        controller: _email,
        kind: NamaaFieldKind.email,
        textInputAction: TextInputAction.next,
      ),
      NamaaField(
        label: tr(context, 'كلمة السر', 'Password'),
        controller: _password,
        kind: NamaaFieldKind.password,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _signIn(),
      ),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: NamaaButton(
          label: tr(context, 'ادخل', 'Sign in'),
          expand: NamaaDevice.isMobile(context),
          work: NamaaWork.other,
          status: _busy ? NamaaButtonStatus.busy : NamaaButtonStatus.idle,
          onPressed: _signIn,
        ),
      ),
    ],
  );
}
