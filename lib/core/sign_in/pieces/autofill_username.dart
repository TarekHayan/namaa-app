import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Tells the password manager whose password is written in [child], on a screen
/// that shows no field for the email. It has no look and takes no focus.
class AutofillUsername extends StatefulWidget {
  const AutofillUsername(this.username, {super.key, required this.child});

  final String username;
  final Widget child;

  @override
  State<AutofillUsername> createState() => _AutofillUsernameState();
}

class _AutofillUsernameState extends State<AutofillUsername>
    implements AutofillClient {
  AutofillGroupState? _group;

  @override
  String get autofillId => 'AutofillUsername-$hashCode';

  @override
  TextInputConfiguration get textInputConfiguration => TextInputConfiguration(
    autofillConfiguration: AutofillConfiguration(
      uniqueIdentifier: autofillId,
      autofillHints: const [AutofillHints.username],
      currentEditingValue: TextEditingValue(text: widget.username),
    ),
  );

  // The email is the one that the code went to.
  @override
  void autofill(TextEditingValue value) {}

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _group = AutofillGroup.maybeOf(context)?..register(this);
  }

  @override
  void dispose() {
    _group?.unregister(autofillId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
