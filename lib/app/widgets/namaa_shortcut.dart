import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A keyboard shortcut of the desktop design. [command] is Ctrl, or ⌘ on Mac.
@immutable
class NamaaShortcut {
  const NamaaShortcut(this.key, {this.command = true, this.shift = false});

  static const save = NamaaShortcut(LogicalKeyboardKey.keyS);

  final LogicalKeyboardKey key;
  final bool command;
  final bool shift;

  static bool _isMac(BuildContext context) =>
      Theme.of(context).platform == TargetPlatform.macOS;

  bool matches(BuildContext context, KeyEvent event) => SingleActivator(
    // The key that deletes on a Mac is the one that Windows calls Backspace.
    key == LogicalKeyboardKey.delete && _isMac(context)
        ? LogicalKeyboardKey.backspace
        : key,
    control: command && !_isMac(context),
    meta: command && _isMac(context),
    shift: shift,
    includeRepeats: false,
  ).accepts(event, HardwareKeyboard.instance);

  /// How the shortcut is written beside its name.
  String text(BuildContext context) {
    final mac = _isMac(context);
    final name = key == LogicalKeyboardKey.delete
        ? (mac ? '⌫' : 'Delete')
        : key.keyLabel.toUpperCase();
    return mac
        ? '${command ? '⌘' : ''}${shift ? '⇧' : ''}$name'
        : '${command ? 'Ctrl ' : ''}${shift ? 'Shift ' : ''}$name';
  }
}

/// Runs [onInvoke] for [shortcut] wherever the focus is, as long as this part
/// of the app is on the front page.
class NamaaShortcutListener extends StatefulWidget {
  const NamaaShortcutListener({
    super.key,
    required this.shortcut,
    required this.onInvoke,
    required this.child,
  });

  final NamaaShortcut? shortcut;
  final VoidCallback? onInvoke;
  final Widget child;

  @override
  State<NamaaShortcutListener> createState() => _NamaaShortcutListenerState();
}

class _NamaaShortcutListenerState extends State<NamaaShortcutListener> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    final shortcut = widget.shortcut;
    if (shortcut == null || widget.onInvoke == null) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    if (!shortcut.matches(context, event)) return false;
    widget.onInvoke!();
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
