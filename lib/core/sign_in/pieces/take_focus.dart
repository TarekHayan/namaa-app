import 'package:flutter/widgets.dart';

/// Gives [node] the focus. A screen takes none before its fields are in place,
/// and on a slow device the time for the focus may come before the frame that
/// lets them have it: then it waits for that frame, while it is [wanted].
void takeFocus(
  FocusNode node, {
  required bool Function() wanted,
  VoidCallback? then,
}) {
  if (!wanted()) return;
  if (node.canRequestFocus) {
    node.requestFocus();
    then?.call();
    return;
  }
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => takeFocus(node, wanted: wanted, then: then),
  );
}
