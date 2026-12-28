import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_popup.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_select.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

@immutable
class NamaaSearchResult {
  const NamaaSearchResult({
    required this.label,
    required this.onChosen,
    this.icon,
  });

  final String label;
  final VoidCallback onChosen;
  final Widget? icon;
}

/// Searches while the user types. On desktop the results drop below the field.
/// On mobile the screen shows them itself.
class NamaaSearchField extends StatefulWidget {
  const NamaaSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
    this.searching = false,
    this.results = const [],
    this.emptyMessage,
    this.nothingFound = false,
    this.slashOpens = true,
    this.onCancel,
    this.style = const NamaaStyle(),
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool searching;
  final List<NamaaSearchResult> results;

  /// Set it when nothing was found. It suggests what to do next.
  final String? emptyMessage;

  /// The same for a page that shows the results and the message itself.
  final bool nothingFound;

  /// Whether the slash key of a desktop keyboard comes here.
  final bool slashOpens;

  /// The mobile cancel button was pressed. The text is empty already.
  final VoidCallback? onCancel;

  /// The same as in [NamaaField].
  final NamaaStyle style;

  @override
  State<NamaaSearchField> createState() => _NamaaSearchFieldState();
}

class _NamaaSearchFieldState extends State<NamaaSearchField> {
  final FocusNode _focus = FocusNode();
  TextEditingController? _own;
  int _current = 0;
  int _shakes = 0;
  bool _closed = false;

  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());

  static bool _isEmpty(NamaaSearchField field) =>
      field.nothingFound || field.emptyMessage != null;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
    _controller.addListener(_refresh);
    HardwareKeyboard.instance.addHandler(_onAnyKey);
  }

  @override
  void didUpdateWidget(NamaaSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _own)?.removeListener(_refresh);
      _controller.addListener(_refresh);
    }
    if (old.results != widget.results) _current = 0;
    if (!_isEmpty(old) && _isEmpty(widget)) _shakes++;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onAnyKey);
    _controller.removeListener(_refresh);
    _focus.dispose();
    _own?.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _focusChanged() => setState(() => _closed = false);

  bool _onAnyKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        !widget.slashOpens ||
        event.logicalKey != LogicalKeyboardKey.slash &&
            event.physicalKey != PhysicalKeyboardKey.slash ||
        NamaaDevice.isMobile(context) ||
        !(ModalRoute.of(context)?.isCurrent ?? true) ||
        FocusManager.instance.primaryFocus?.context
                ?.findAncestorWidgetOfExactType<EditableText>() !=
            null) {
      return false;
    }
    _focus.requestFocus();
    return true;
  }

  void _clear() {
    _controller.clear();
    widget.onChanged('');
  }

  void _choose(NamaaSearchResult result) {
    setState(() => _closed = true);
    result.onChosen();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || NamaaDevice.isMobile(context)) {
      return KeyEventResult.ignored;
    }
    final results = widget.results;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.escape:
        _controller.text.isEmpty ? _focus.unfocus() : _clear();
      case LogicalKeyboardKey.arrowDown when results.isNotEmpty:
        setState(() {
          _current = (_current + 1) % results.length;
          _closed = false;
        });
      case LogicalKeyboardKey.arrowUp when results.isNotEmpty:
        setState(() {
          _current = (_current - 1) % results.length;
          _closed = false;
        });
      case LogicalKeyboardKey.enter when results.isNotEmpty && _open:
        _choose(results[_current]);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  bool get _open =>
      _focus.hasFocus &&
      !_closed &&
      _controller.text.isNotEmpty &&
      (widget.results.isNotEmpty || widget.emptyMessage != null);

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = widget.style.holding(NamaaColors.of(context));
    final strings = NamaaStrings.of(context);
    final empty = _controller.text.isEmpty;
    final box = NamaaFieldBox(
      focusNode: _focus,
      style: widget.style,
      leading: [
        NamaaActionIcon(
          _isEmpty(widget)
              ? NamaaActionIcons.searchEmpty
              : NamaaActionIcons.search,
          loop: widget.searching && !_isEmpty(widget),
          play: _shakes,
          playOnShow: _shakes > 0 && _isEmpty(widget),
        ),
      ],
      trailing: (hovered, focused) => [
        if (!empty && (mobile || hovered || focused))
          NamaaFieldAction(
            icon: const NamaaIcon(PhosphorIconsLight.x),
            label: strings.clear,
            onPressed: () {
              _clear();
              _focus.requestFocus();
            },
          )
        else if (!mobile && widget.slashOpens && empty && !focused)
          const Padding(
            padding: EdgeInsetsDirectional.only(end: 6),
            child: _SlashKey(),
          ),
      ],
      child: NamaaTextInput(
        controller: _controller,
        focusNode: _focus,
        semanticLabel: widget.hint,
        placeholder: widget.hint,
        style: widget.style
            .words(mobile ? NamaaText.body : NamaaText.small)
            .copyWith(color: colors.text),
        cursor: widget.style.accent,
        textInputAction: TextInputAction.search,
        onChanged: (text) {
          _closed = false;
          widget.onChanged(text);
        },
      ),
    );
    if (mobile) return _mobile(context, box, strings);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: NamaaPopup(
        open: _open,
        onClose: () => setState(() => _closed = true),
        menu: (context) => TextFieldTapRegion(
          child: widget.emptyMessage != null
              ? Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: NamaaSpace.s3,
                      vertical: NamaaSpace.s2,
                    ),
                    child: Text(
                      widget.emptyMessage!,
                      style: NamaaText.small.copyWith(
                        color: NamaaColors.of(context).text2,
                      ),
                    ),
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 2,
                  children: [
                    for (final (i, result) in widget.results.indexed)
                      NamaaMenuRow(
                        label: result.label,
                        icon: result.icon,
                        current: i == _current,
                        onTap: () => _choose(result),
                      ),
                  ],
                ),
        ),
        child: box,
      ),
    );
  }

  Widget _mobile(BuildContext context, Widget box, NamaaStrings strings) {
    final colors = NamaaColors.of(context);
    final open = _focus.hasFocus || _controller.text.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: box),
            ClipRect(
              child: AnimatedAlign(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: open ? 1 : 0,
                duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                curve: NamaaMotion.easeEnter,
                child: AnimatedOpacity(
                  opacity: open ? 1 : 0,
                  duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                  curve: NamaaMotion.easeEnter,
                  child: ExcludeSemantics(
                    excluding: !open,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: NamaaSpace.s2,
                      ),
                      child: NamaaPressable(
                        canFocus: false,
                        onTap: () {
                          _clear();
                          _focus.unfocus();
                          widget.onCancel?.call();
                        },
                        builder: (context, state) => Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: NamaaSpace.s2,
                          ),
                          child: Text(
                            strings.cancel,
                            style: NamaaText.label.copyWith(color: colors.text),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        NamaaFieldNote(text: widget.emptyMessage),
      ],
    );
  }
}

/// The key that opens the search, drawn inside the empty field.
class _SlashKey extends StatelessWidget {
  const _SlashKey();

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minWidth: NamaaSize.badge),
        padding: const EdgeInsets.symmetric(horizontal: NamaaSpace.s1),
        decoration: BoxDecoration(
          border: Border.all(color: colors.line),
          borderRadius: BorderRadius.circular(NamaaRadius.desktopCheck),
        ),
        child: Text(
          '/',
          textAlign: TextAlign.center,
          style: NamaaText.caption.copyWith(color: colors.text2),
        ),
      ),
    );
  }
}
