import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_text.dart';

/// What one field of a step has besides what is drawn for it.
typedef StepInput = ({TextEditingController text, FocusNode focus});

/// An input for each of [of].
Map<T, StepInput> stepInputs<T extends Enum>(List<T> of) => {
  for (final one in of)
    one: (
      text: TextEditingController(),
      focus: FocusNode(debugLabel: one.name),
    ),
};

void disposeInputs(Iterable<StepInput> inputs) {
  for (final input in inputs) {
    input.text.dispose();
    input.focus.dispose();
  }
}

/// The real text field of a step, unseen: what is drawn over or under it shows
/// what it holds. It carries the keyboard and the screen reader, and the caret
/// stays at its end.
class HiddenTextField extends StatefulWidget {
  const HiddenTextField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.hint,
    required this.keyboardType,
    required this.autofillHint,
    required this.action,
    required this.onChanged,
    required this.onSubmitted,
    this.isRequired,
    this.locked = false,
    this.textDirection,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;

  /// What is said about the field, or null.
  final String? hint;
  final bool? isRequired;

  /// While the answers are saved it takes nothing.
  final bool locked;
  final TextInputType keyboardType;
  final TextCapitalization textCapitalization;
  final TextDirection? textDirection;
  final String autofillHint;
  final TextInputAction action;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  State<HiddenTextField> createState() => _HiddenTextFieldState();
}

class _HiddenTextFieldState extends State<HiddenTextField> {
  final _editable = GlobalKey<EditableTextState>();
  final _menu = ContextMenuController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_toEnd);
    _toEnd();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_toEnd);
    if (_menu.isShown) _menu.remove();
    super.dispose();
  }

  /// No caret in the middle, and no selection. The composing range stays.
  void _toEnd() {
    final value = widget.controller.value;
    final end = TextSelection.collapsed(offset: value.text.length);
    if (value.selection != end) {
      widget.controller.value = value.copyWith(selection: end);
    }
  }

  void _press() {
    if (widget.locked) return;
    widget.focusNode.requestFocus();
    // Opens the keyboard again when it was put away.
    _editable.currentState?.requestKeyboard();
  }

  /// A menu with pasting alone, since there is no selection.
  void _offerPaste(LongPressStartDetails details) {
    _press();
    _menu.show(
      context: context,
      contextMenuBuilder: (context) => TapRegion(
        onTapOutside: (_) => _menu.remove(),
        child: AdaptiveTextSelectionToolbar.buttonItems(
          anchors: TextSelectionToolbarAnchors(
            primaryAnchor: details.globalPosition,
          ),
          buttonItems: [
            ContextMenuButtonItem(
              type: ContextMenuButtonType.paste,
              onPressed: () {
                _menu.remove();
                _editable.currentState?.pasteText(
                  SelectionChangedCause.toolbar,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final clear = NamaaColors.of(context).text.withValues(alpha: 0);
    // One region with every other text field: a press here, or on another of
    // them, does not leave the one being written in. The real field cannot say
    // so itself, since it takes no press.
    return TextFieldTapRegion(
      child: MouseRegion(
        cursor: SystemMouseCursors.text,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _press,
          onLongPressStart: mobile ? _offerPaste : null,
          child: Semantics(
            label: widget.label,
            hint: widget.hint,
            isRequired: widget.isRequired,
            onTap: _press,
            child: IgnorePointer(
              child: Center(
                child: EditableText(
                  key: _editable,
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  readOnly: widget.locked,
                  textDirection: widget.textDirection,
                  style: NamaaText.body.copyWith(color: clear),
                  cursorColor: clear,
                  backgroundCursorColor: clear,
                  showCursor: false,
                  rendererIgnoresPointer: true,
                  keyboardType: widget.keyboardType,
                  textCapitalization: widget.textCapitalization,
                  autocorrect: false,
                  autofillHints: [widget.autofillHint],
                  textInputAction: widget.action,
                  onChanged: widget.onChanged,
                  // The default would leave the field.
                  onEditingComplete: () {},
                  onSubmitted: (_) => widget.onSubmitted(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
