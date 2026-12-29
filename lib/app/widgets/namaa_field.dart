import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_glass_tokens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_password_rules.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/foundation/account/password_rule.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

enum NamaaFieldKind { text, number, email, password, amount, note }

enum NamaaFieldStatus { none, checking, ok }

/// Writes ١٢٣ and ۱۲۳ as 123, and the Arabic decimal mark as a dot.
String namaaWesternDigits(String text) =>
    text.replaceAllMapped(RegExp('[٠-٩۰-۹٫]'), (match) {
      final code = match[0]!.codeUnitAt(0);
      if (code == 0x66B) return '.';
      return '${code - (code >= 0x6F0 ? 0x6F0 : 0x660)}';
    });

/// Applies [namaaWesternDigits] while the user types.
class NamaaDigitsFormatter extends TextInputFormatter {
  const NamaaDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: namaaWesternDigits(newValue.text));
}

/// What a field that makes a new password shows of its rules.
class NamaaNewPassword {
  const NamaaNewPassword({
    required this.met,
    required this.letters,
    this.missing = false,
  });

  /// The rules that the password has.
  final Set<PasswordRule> met;

  /// How many characters it has. Never the password itself.
  final int letters;

  /// What is not met was asked for, and shows as missing.
  final bool missing;
}

/// A text field. Inside a [Form] it validates with the other fields.
class NamaaField extends StatefulWidget {
  const NamaaField({
    super.key,
    required this.label,
    this.controller,
    this.kind = NamaaFieldKind.text,
    this.optional = false,
    this.placeholder,
    this.help,
    this.error,
    this.validator,
    this.status = NamaaFieldStatus.none,
    this.statusText,
    this.enabled = true,
    this.icon,
    this.unit,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.focusNode,
    this.autofocus = false,
    this.style = const NamaaStyle(),
    this.readOnly = false,
    this.autofillHints,
    this.showsIcon = true,
    this.labelStyle,
    this.labelWidth,
    this.labelGap,
    this.noteStyle,
    this.noteIndent,
    this.noteEnd,
    this.newPassword,
  });

  final String label;
  final TextEditingController? controller;
  final NamaaFieldKind kind;

  /// Says beside the label that it may stay empty.
  final bool optional;
  final String? placeholder;

  /// Stays below the field. For a disabled field it says why.
  final String? help;

  /// An error from outside, such as a server. It stays until it is removed.
  final String? error;

  /// Returns the problem and how to fix it, or null. It runs when the user
  /// leaves the field or saves, and its message goes as soon as it is fixed.
  final String? Function(String text)? validator;
  final NamaaFieldStatus status;

  /// Replaces [help] while [status] is not none.
  final String? statusText;
  final bool enabled;

  /// An email has its envelope without asking.
  final Widget? icon;

  /// The currency of an amount.
  final String? unit;

  /// Shows a counter below a note.
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final bool autofocus;

  /// The box, what is typed in it, and its accent: the edge and the cursor while
  /// the user writes. The words around the box keep the colors of the page.
  final NamaaStyle style;

  /// Keeps what is written from changing, while a form is busy. Unlike a field
  /// that is not [enabled], it keeps its look.
  final bool readOnly;

  /// Takes the place of what [kind] says to a password manager, such as a new
  /// password.
  final Iterable<String>? autofillHints;

  /// False for a field with no [icon] at all, not even the envelope of an email.
  final bool showsIcon;

  /// Desktop only: added to the label inside the box, for a form that is larger
  /// than the rest of the app.
  final TextStyle? labelStyle;

  /// Desktop only: the room of the label and its icon.
  final double? labelWidth;

  /// Desktop only: from the label to what is typed.
  final double? labelGap;

  /// Added to the help, the error and the counter below the field.
  final TextStyle? noteStyle;

  /// From the sides of the field to its note.
  final double? noteIndent;

  /// At the end of the note line, beside the help or the error.
  final Widget? noteEnd;

  /// Only for a field that makes a new password: what it needs, in place of the
  /// help.
  final NamaaNewPassword? newPassword;

  @override
  State<NamaaField> createState() => _NamaaFieldState();
}

class _NamaaFieldState extends State<NamaaField> {
  final GlobalKey<FormFieldState<String>> _form = GlobalKey();
  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  bool _visible = false;

  /// The envelope opens each time the user leaves a good address.
  int _goodEmails = 0;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(NamaaField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownController)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_focusChanged);
      _focus.addListener(_focusChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.removeListener(_focusChanged);
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  late String _lastText = _controller.text;

  void _changed() {
    if (_controller.text == _lastText) return;
    _lastText = _controller.text;
    final field = _form.currentState;
    if (field == null) return;
    field.didChange(_controller.text);
    if (field.hasError) field.validate();
  }

  void _focusChanged() {
    if (_focus.hasFocus || !mounted) return;
    final good = _form.currentState?.validate() ?? false;
    if (good &&
        widget.kind == NamaaFieldKind.email &&
        _controller.text.isNotEmpty) {
      setState(() => _goodEmails++);
    }
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) => FormField<String>(
    key: _form,
    initialValue: _controller.text,
    enabled: widget.enabled,
    validator: (_) => widget.validator?.call(_controller.text),
    builder: (field) => _build(context, widget.error ?? field.errorText),
  );

  Widget _build(BuildContext context, String? error) {
    final mobile = NamaaDevice.isMobile(context);
    final page = NamaaColors.of(context);
    final inside = widget.style.holding(page, enabled: widget.enabled);
    final colors = mobile ? page : inside;
    final enabled = widget.enabled;
    final isNote = widget.kind == NamaaFieldKind.note;
    final label = Text.rich(
      TextSpan(
        text: widget.label,
        children: [
          if (widget.optional)
            TextSpan(
              text: ' (${NamaaStrings.of(context).optional})',
              style: TextStyle(
                color: enabled ? colors.text2 : colors.text3,
                fontWeight: FontWeight.w400,
              ),
            ),
        ],
      ),
      style: mobile
          ? NamaaText.label.copyWith(
              color: enabled ? colors.text : colors.text3,
            )
          : NamaaText.small
                .copyWith(color: enabled ? colors.text2 : colors.text3)
                .merge(widget.labelStyle),
    );
    final icon = !widget.showsIcon
        ? null
        : widget.icon ??
              (widget.kind == NamaaFieldKind.email
                  ? NamaaActionIcon(
                      NamaaActionIcons.envelope,
                      play: _goodEmails,
                    )
                  : null);
    final iconRoom = icon == null ? 0 : NamaaIconSize.sm + NamaaSpace.s2;
    final labelWidth = widget.labelWidth;
    final box = NamaaFieldBox(
      focusNode: _focus,
      enabled: enabled,
      error: error != null || (widget.newPassword?.missing ?? false),
      top: isNote,
      style: widget.style,
      labelGap: mobile ? null : widget.labelGap,
      leading: [
        ?icon,
        if (!mobile)
          ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: (labelWidth ?? NamaaDesktop.fieldLabel) - iconRoom,
              maxWidth: labelWidth == null ? 160 : labelWidth - iconRoom,
            ),
            child: label,
          ),
      ],
      trailing: (hovered, focused) =>
          _trailing(context, inside, hovered, focused),
      child: _input(context, mobile, inside),
    );
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (mobile) ...[
            ExcludeSemantics(child: label),
            const SizedBox(height: NamaaSpace.s2),
          ],
          box,
          NamaaFieldNote(
            rules: switch (widget.newPassword) {
              final password? => NamaaPasswordRules(
                met: password.met,
                letters: password.letters,
                missing: password.missing,
                style: widget.noteStyle,
              ),
              null => null,
            },
            text: widget.status == NamaaFieldStatus.none
                ? widget.help
                : widget.statusText ?? widget.help,
            error: error,
            counter: isNote && widget.maxLength != null
                ? '${_controller.text.characters.length}/${widget.maxLength}'
                : null,
            style: widget.noteStyle,
            indent: widget.noteIndent,
            end: widget.noteEnd,
          ),
        ],
      ),
    );
  }

  Widget _input(BuildContext context, bool mobile, NamaaColors colors) {
    final kind = widget.kind;
    final leftToRight = switch (kind) {
      NamaaFieldKind.number ||
      NamaaFieldKind.email ||
      NamaaFieldKind.password ||
      NamaaFieldKind.amount => true,
      _ => false,
    };
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final style = widget.style
        .words(mobile ? NamaaText.body : NamaaText.small)
        .copyWith(color: widget.enabled ? colors.text : colors.text3);
    final isNote = kind == NamaaFieldKind.note;
    return NamaaTextInput(
      controller: _controller,
      focusNode: _focus,
      style: style,
      cursor: widget.style.accent,
      placeholder: widget.placeholder,
      semanticLabel: widget.label,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      obscure: kind == NamaaFieldKind.password && !_visible,
      textDirection: leftToRight ? TextDirection.ltr : null,
      textAlign: leftToRight && rtl ? TextAlign.right : TextAlign.start,
      minLines: isNote ? (mobile ? 3 : 2) : 1,
      maxLines: isNote ? null : 1,
      keyboardType: switch (kind) {
        NamaaFieldKind.text => TextInputType.text,
        NamaaFieldKind.number => TextInputType.number,
        NamaaFieldKind.email => TextInputType.emailAddress,
        NamaaFieldKind.password => TextInputType.visiblePassword,
        NamaaFieldKind.amount => const TextInputType.numberWithOptions(
          decimal: true,
        ),
        NamaaFieldKind.note => TextInputType.multiline,
      },
      autofillHints:
          widget.autofillHints ??
          switch (kind) {
            NamaaFieldKind.email => const [AutofillHints.email],
            NamaaFieldKind.password => const [AutofillHints.password],
            _ => null,
          },
      formatters: [
        // A password is kept exactly as it was typed.
        if (kind != NamaaFieldKind.password) const NamaaDigitsFormatter(),
        if (kind == NamaaFieldKind.number)
          FilteringTextInputFormatter.digitsOnly,
        if (kind == NamaaFieldKind.amount)
          FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
        if (widget.maxLength != null)
          LengthLimitingTextInputFormatter(widget.maxLength),
      ],
      textInputAction: widget.textInputAction,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );
  }

  List<Widget> _trailing(
    BuildContext context,
    NamaaColors colors,
    bool hovered,
    bool focused,
  ) {
    final mobile = NamaaDevice.isMobile(context);
    final strings = NamaaStrings.of(context);
    if (!widget.enabled) {
      return [
        NamaaFieldIcon(
          child: NamaaIcon(PhosphorIconsLight.lock, color: colors.text3),
        ),
      ];
    }
    return [
      if (widget.unit != null)
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: NamaaSpace.s2,
            end: mobile ? 12 : 6,
          ),
          child: Text(
            widget.unit!,
            style: (mobile ? NamaaText.body : NamaaText.small).copyWith(
              color: colors.text2,
            ),
          ),
        ),
      if (widget.status == NamaaFieldStatus.checking)
        NamaaFieldIcon(
          child: NamaaLoader(
            size: mobile ? NamaaIconSize.md : NamaaIconSize.sm,
          ),
        )
      else if (widget.status == NamaaFieldStatus.ok)
        NamaaFieldIcon(
          child: NamaaIcon(
            PhosphorIconsLight.checkCircle,
            color: colors.success,
          ),
        )
      else if (widget.kind == NamaaFieldKind.password)
        NamaaFieldAction(
          label: _visible ? strings.hidePassword : strings.showPassword,
          icon: NamaaActionIcon(
            NamaaActionIcons.eye,
            play: _visible ? 1 : 0, // It blinks both ways.
            active: _visible,
          ),
          canFocus: true,
          onPressed: () => setState(() => _visible = !_visible),
        )
      else if (widget.kind != NamaaFieldKind.note &&
          !widget.readOnly &&
          _controller.text.isNotEmpty &&
          (mobile || hovered || focused))
        NamaaFieldAction(
          label: strings.clear,
          icon: const NamaaIcon(PhosphorIconsLight.x),
          onPressed: _clear,
        ),
    ];
  }
}

/// The capsule around anything the user types in.
class NamaaFieldBox extends StatefulWidget {
  const NamaaFieldBox({
    super.key,
    required this.focusNode,
    required this.child,
    this.leading = const [],
    this.trailing,
    this.enabled = true,
    this.error = false,
    this.top = false,
    this.style = const NamaaStyle(),
    this.labelGap,
  });

  final FocusNode focusNode;
  final Widget child;
  final List<Widget> leading;
  final List<Widget> Function(bool hovered, bool focused)? trailing;
  final bool enabled;
  final bool error;

  /// Keeps what is beside the text at the first line.
  final bool top;

  /// Its accent is the edge and the cursor while the user writes.
  final NamaaStyle style;

  /// Between the last of [leading] and the content.
  final double? labelGap;

  @override
  State<NamaaFieldBox> createState() => _NamaaFieldBoxState();
}

class _NamaaFieldBoxState extends State<NamaaFieldBox> {
  bool _hovered = false;
  bool _focused = false;
  bool _ringed = false;

  @override
  void initState() {
    super.initState();
    NamaaKeyboardMode.attach();
    widget.focusNode.addListener(_changed);
    _focused = widget.focusNode.hasFocus;
  }

  @override
  void didUpdateWidget(NamaaFieldBox old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      old.focusNode.removeListener(_changed);
      widget.focusNode.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_changed);
    NamaaKeyboardMode.detach();
    super.dispose();
  }

  void _changed() {
    if (!mounted || widget.focusNode.hasFocus == _focused) return;
    setState(() {
      _focused = widget.focusNode.hasFocus;
      // Remembered from the moment of focus: arrows inside the text do not
      // bring the ring.
      _ringed = _focused && NamaaKeyboardMode.active.value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final style = widget.style;
    final enabled = widget.enabled;
    final colors = style.holding(NamaaColors.of(context), enabled: enabled);
    final strong = enabled && (_focused || widget.error);
    final side = mobile ? NamaaSpace.s4 : NamaaSpace.s3;
    final vertical = mobile ? 14.0 : 9.0;
    final trailing = widget.trailing?.call(_hovered, _focused) ?? const [];
    final glass = enabled && style.color == null && !NamaaGlass.isSolid(context)
        ? NamaaBarGlass.maybeOf(context)
        : null;
    return TextFieldTapRegion(
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.text : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: enabled ? widget.focusNode.requestFocus : null,
          child: CustomPaint(
            foregroundPainter: _ringed && !mobile
                ? NamaaRingPainter(
                    color: NamaaColors.of(context).text,
                    radius: NamaaRadius.md,
                    corners: style.corners?.resolve(Directionality.of(context)),
                  )
                : null,
            child: AnimatedBuilder(
              animation: glass ?? kAlwaysDismissedAnimation,
              builder: (context, child) {
                final floats = glass?.status.isForwardOrCompleted ?? false;
                return Stack(
                  fit: StackFit.passthrough,
                  children: [
                    if (glass != null)
                      Positioned.fill(
                        child: NamaaGlass(
                          kind: NamaaGlassKind.bar,
                          shared: true,
                          edged: false,
                          radius: NamaaRadius.md,
                          style: NamaaStyle(corners: style.corners),
                          reveal: glass,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    NamaaSurface(
                      color: enabled
                          ? style.color ??
                                colors.card.withValues(alpha: floats ? 0 : 1)
                          : null,
                      line: enabled && widget.error
                          ? colors.danger
                          : enabled && (_focused || (_hovered && !mobile))
                          ? style.accent ?? colors.text
                          : enabled
                          ? style.line ?? colors.line
                          : colors.line,
                      lineWidth: strong
                          ? NamaaLine.active
                          : style.lineWidth ?? NamaaLine.border,
                      dashed: !enabled,
                      corners: style.cornersOr(NamaaRadius.md),
                      child: child!,
                    ),
                  ],
                );
              },
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      style.height ??
                      (mobile ? NamaaMobile.field : NamaaDesktop.field),
                ),
                child: NamaaColorScope.part(
                  context,
                  colors: colors,
                  child: Padding(
                    // Icons at the end have empty room around them already.
                    padding:
                        style.padding ??
                        EdgeInsetsDirectional.only(
                          start: side,
                          end: trailing.isEmpty ? side : (mobile ? 12 : 10),
                        ),
                    child: IconTheme.merge(
                      data: IconThemeData(
                        color: enabled ? colors.text2 : colors.text3,
                        size:
                            style.iconSize ??
                            (mobile ? NamaaIconSize.md : NamaaIconSize.sm),
                      ),
                      child: Row(
                        crossAxisAlignment: widget.top
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.center,
                        children: [
                          for (final (i, item) in widget.leading.indexed)
                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                top: vertical,
                                bottom: vertical,
                                end: i == widget.leading.length - 1
                                    ? widget.labelGap ?? NamaaSpace.s2
                                    : NamaaSpace.s2,
                              ),
                              child: item,
                            ),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: vertical),
                              child: widget.child,
                            ),
                          ),
                          for (final item in trailing)
                            Padding(
                              padding: widget.top
                                  ? const EdgeInsets.only(top: NamaaSpace.s1)
                                  : EdgeInsets.zero,
                              child: item,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A still icon at the end of a field, in line with [NamaaFieldAction].
class NamaaFieldIcon extends StatelessWidget {
  const NamaaFieldIcon({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Larger icons of a field, through its style, get a larger box.
    final icon = IconTheme.of(context).size ?? NamaaIconSize.sm;
    return SizedBox.square(
      dimension: NamaaDevice.isMobile(context)
          ? NamaaMobile.touch
          : icon > NamaaIconSize.sm
          ? icon + NamaaSpace.s3
          : NamaaDesktop.fieldAction,
      child: Center(child: child),
    );
  }
}

/// A small button at the end of a field.
class NamaaFieldAction extends StatelessWidget {
  const NamaaFieldAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.canFocus = false,
  });

  final Widget icon;
  final String label;
  final VoidCallback onPressed;
  final bool canFocus;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return NamaaPressable(
      onTap: onPressed,
      label: label,
      canFocus: canFocus,
      ringGap: -NamaaLine.focus,
      builder: (context, state) => IconTheme.merge(
        data: IconThemeData(
          color: state.hovered || state.pressed ? colors.text : colors.text2,
        ),
        child: NamaaFieldIcon(child: icon),
      ),
    );
  }
}

/// How much of the end of a page a floating bar covers, so a field that is
/// written in stays above it.
class NamaaBottomCover extends InheritedWidget {
  const NamaaBottomCover({
    super.key,
    required this.height,
    required super.child,
  });

  final double height;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NamaaBottomCover>()?.height ??
      0;

  @override
  bool updateShouldNotify(NamaaBottomCover old) => old.height != height;
}

/// The bare text input, with no box of its own.
class NamaaTextInput extends StatelessWidget {
  const NamaaTextInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.style,
    this.cursor,
    this.placeholder,
    this.semanticLabel,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.obscure = false,
    this.textDirection,
    this.textAlign = TextAlign.start,
    this.minLines,
    this.maxLines = 1,
    this.keyboardType,
    this.autofillHints,
    this.formatters = const [NamaaDigitsFormatter()],
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final TextStyle style;

  /// The cursor and what is selected. The color of the words when null.
  final Color? cursor;
  final String? placeholder;
  final String? semanticLabel;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final bool obscure;
  final TextDirection? textDirection;
  final TextAlign textAlign;
  final int? minLines;
  final int? maxLines;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter> formatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final cursor = this.cursor ?? colors.text;
    return Semantics(
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        child: TextSelectionTheme(
          data: TextSelectionThemeData(
            cursorColor: cursor,
            selectionColor: cursor.withValues(alpha: 0.2),
            selectionHandleColor: cursor,
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            readOnly: readOnly,
            autofocus: autofocus,
            obscureText: obscure,
            enableSuggestions: !obscure,
            autocorrect: !obscure,
            style: style,
            strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
            textDirection: textDirection,
            textAlign: textAlign,
            minLines: minLines,
            maxLines: maxLines,
            keyboardType: keyboardType,
            autofillHints: autofillHints,
            inputFormatters: formatters,
            textInputAction: textInputAction,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            // Keeps the message below the field above the phone keyboard.
            scrollPadding:
                const EdgeInsets.all(NamaaSpace.s6) +
                EdgeInsets.only(bottom: NamaaBottomCover.of(context)),
            decoration: InputDecoration.collapsed(
              hintText: placeholder,
              hintStyle: style.copyWith(color: colors.text3),
              // The hint follows the interface, not the typed number.
              hintTextDirection: Directionality.of(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// The help, the error, or the counter below a field.
class NamaaFieldNote extends StatelessWidget {
  const NamaaFieldNote({
    super.key,
    this.text,
    this.rules,
    this.error,
    this.counter,
    this.style,
    this.indent,
    this.end,
  });

  final String? text;

  /// The rules of a new password, in place of [text].
  final Widget? rules;
  final String? error;
  final String? counter;

  /// Added to the approved text style.
  final TextStyle? style;

  /// From both sides, when the field has its own padding.
  final double? indent;

  /// A small thing at the end of the line.
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    final style = (mobile ? NamaaText.small : NamaaText.note)
        .copyWith(color: colors.text2)
        .merge(this.style);
    final side = indent ?? (mobile ? NamaaSpace.s4 : NamaaSpace.s3);
    final shown = error ?? text;
    final line = MediaQuery.textScalerOf(context)
        .scale(style.fontSize! * style.height!);
    final ruled = error == null && rules != null;
    final empty = shown == null && !ruled && counter == null && end == null;
    final grows = NamaaMotion.of(context, NamaaMotion.baseEnter);
    return _sized(
      grows,
      Padding(
        padding: EdgeInsetsDirectional.only(
          start: side,
          end: side,
          top: empty ? 0 : NamaaSpace.s1,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: empty ? 0 : line),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: NamaaSpace.s3,
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                  reverseDuration: NamaaMotion.of(
                    context,
                    NamaaMotion.baseExit,
                  ),
                  switchInCurve: NamaaMotion.easeEnter,
                  switchOutCurve: NamaaMotion.easeExit,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: AlignmentDirectional.topStart,
                    children: [...previous, ?current],
                  ),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: MatrixTransition(
                      animation: animation,
                      onTransform: (t) =>
                          Matrix4.translationValues(0, -8 * (1 - t), 0),
                      child: child,
                    ),
                  ),
                  child: ruled
                      // One key, so the rules change where they are.
                      ? KeyedSubtree(
                          key: const ValueKey(NamaaPasswordRules),
                          child: rules!,
                        )
                      : shown == null
                      ? const SizedBox.shrink()
                      : error == null
                      ? Text(shown, key: ValueKey(shown), style: style)
                      : NamaaErrorText(
                          shown,
                          key: ValueKey(shown),
                          style: this.style,
                        ),
                ),
              ),
              if (counter != null)
                Text(counter!, style: style, textDirection: TextDirection.ltr),
              ?end,
            ],
          ),
        ),
      ),
    );
  }

  /// [AnimatedSize] cannot take no time at all: it breaks while laying out.
  Widget _sized(Duration duration, Widget child) => duration == Duration.zero
      ? child
      : AnimatedSize(
          duration: duration,
          curve: NamaaMotion.easeEnter,
          alignment: Alignment.topCenter,
          child: child,
        );
}

/// A problem and how to fix it, with the warning mark dropping into place.
class NamaaErrorText extends StatelessWidget {
  const NamaaErrorText(this.text, {super.key, this.style});

  final String text;

  /// Added to the approved text style.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final color = NamaaColors.of(context).danger;
    final style = (mobile ? NamaaText.small : NamaaText.note).merge(this.style);
    final size = style.fontSize! < NamaaText.small.fontSize!
        ? NamaaIconSize.xs
        : NamaaIconSize.sm;
    final line = MediaQuery.textScalerOf(context)
        .scale(style.fontSize! * style.height!);
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: NamaaSpace.s1,
        children: [
          SizedBox(
            height: line,
            child: Center(
              child: NamaaActionIcon(
                NamaaActionIcons.warning,
                playOnShow: true,
                size: size,
                color: color,
              ),
            ),
          ),
          Expanded(
            child: Text(text, style: style.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
