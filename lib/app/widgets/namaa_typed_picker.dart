import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_popup.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The desktop field for a date or a time: the user types, or chooses from the
/// menu below. The owner reads the text and keeps the value.
class NamaaTypedPicker extends StatefulWidget {
  const NamaaTypedPicker({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    required this.openLabel,
    required this.menu,
    required this.onRead,
    this.placeholder,
    this.beside,
    this.help,
    this.error,
    this.enabled = true,
    this.onTyped,
    this.onArrow,
    this.style = const NamaaStyle(),
    this.menuStyle = const NamaaStyle(),
  });

  final String label;
  final TextEditingController controller;
  final Widget icon;
  final String openLabel;

  /// Builds the menu. `close` closes it and goes back to the field.
  final Widget Function(BuildContext context, VoidCallback close) menu;

  /// Understand the text now: the user pressed Enter or left the field.
  final VoidCallback onRead;
  final String? placeholder;

  /// Between the text and the icon.
  final Widget? beside;
  final String? help;
  final String? error;
  final bool enabled;
  final ValueChanged<String>? onTyped;

  /// The up and down arrows, when the menu is open. 1 is up.
  final ValueChanged<int>? onArrow;

  /// The same as in [NamaaField].
  final NamaaStyle style;
  final NamaaStyle menuStyle;

  @override
  State<NamaaTypedPicker> createState() => _NamaaTypedPickerState();
}

class _NamaaTypedPickerState extends State<NamaaTypedPicker> {
  final FocusNode _text = FocusNode();
  bool _open = false;

  /// Going back to the text after a choice must not open the menu again.
  bool _quiet = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(_focused);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _focused() {
    if (_text.hasFocus && !_quiet) _setOpen(true);
    _quiet = false;
  }

  void _setOpen(bool value) {
    if (mounted && _open != value) setState(() => _open = value);
  }

  void _close() {
    _setOpen(false);
    if (!_text.hasFocus) {
      _quiet = true;
      _text.requestFocus();
    }
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape && _open) {
      _close();
      return KeyEventResult.handled;
    }
    if (!_text.hasFocus) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.enter) {
      widget.onRead();
      _setOpen(false);
      return KeyEventResult.handled;
    }
    final step = switch (key) {
      LogicalKeyboardKey.arrowUp => 1,
      LogicalKeyboardKey.arrowDown => -1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    if (!_open) {
      _setOpen(true);
      // The menu is built in the next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && step < 0) widget.onArrow?.call(step);
      });
    } else {
      widget.onArrow?.call(step);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final enabled = widget.enabled;
    final colors = style.holding(NamaaColors.of(context), enabled: enabled);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      onFocusChange: (inside) {
        if (inside) return;
        widget.onRead();
        _setOpen(false);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          NamaaPopup(
            open: _open,
            onClose: () => _setOpen(false),
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            style: widget.menuStyle
                .openedBy(style)
                .or(const NamaaStyle(padding: EdgeInsets.zero)),
            menu: (context) =>
                TextFieldTapRegion(child: widget.menu(context, _close)),
            child: NamaaFieldBox(
              focusNode: _text,
              enabled: enabled,
              error: widget.error != null,
              style: style,
              leading: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: NamaaDesktop.fieldLabel,
                    maxWidth: 160,
                  ),
                  child: Text(
                    widget.label,
                    style: NamaaText.small.copyWith(
                      color: enabled ? colors.text2 : colors.text3,
                    ),
                  ),
                ),
              ],
              trailing: (_, _) => [
                ?widget.beside,
                if (enabled)
                  NamaaFieldAction(
                    icon: widget.icon,
                    label: widget.openLabel,
                    onPressed: () {
                      if (_open) {
                        _setOpen(false);
                      } else if (_text.hasFocus) {
                        _setOpen(true);
                      } else {
                        _text.requestFocus();
                      }
                    },
                  )
                else
                  NamaaFieldIcon(
                    child: NamaaIcon(
                      PhosphorIconsLight.lock,
                      color: colors.text3,
                    ),
                  ),
              ],
              child: Listener(
                onPointerDown: (_) {
                  if (enabled && _text.hasFocus) _setOpen(true);
                },
                child: NamaaTextInput(
                  controller: widget.controller,
                  focusNode: _text,
                  enabled: enabled,
                  semanticLabel: widget.label,
                  placeholder: widget.placeholder,
                  textAlign: rtl ? TextAlign.right : TextAlign.left,
                  style: style
                      .words(NamaaText.small)
                      .copyWith(color: enabled ? colors.text : colors.text3),
                  cursor: style.accent,
                  onChanged: widget.onTyped,
                ),
              ),
            ),
          ),
          NamaaFieldNote(text: widget.help, error: widget.error),
        ],
      ),
    );
  }
}
