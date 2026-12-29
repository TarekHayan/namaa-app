import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';

/// The places and sizes of the screens of the account in one window, as
/// approved in the design. These large sizes are for these screens only.
@immutable
class AccountPlan {
  const AccountPlan._({
    required this.mobile,
    required this.plant,
    required this.width,
    required this.column,
    required this.title,
    required this.sentence,
    required this.beforeFields,
    required this.between,
    required this.beforeButton,
    required this.buttonAfterNews,
    required this.aroundOr,
    required this.beforeFoot,
    required this.codeHeight,
    required this.codeDigit,
    this.languageLeaves = false,
    this.top = 0,
    this.header = 0,
    this.field = const NamaaStyle(),
    this.button = const NamaaStyle(),
    this.social = const NamaaStyle(iconSize: NamaaIconSize.md),
    this.label,
    this.labelWidth,
    this.labelGap,
    this.noteIndent = NamaaSpace.s4,
  });

  /// [needs] is the height of the screen without its plant, with the least
  /// edges. [keyboard] is the plan while the keyboard is open.
  factory AccountPlan.mobile(
    Size size,
    EdgeInsets safe, {
    required double needs,
    required bool keyboard,
  }) {
    const leastTop = 12.0, leastBottom = 16.0;
    final top = math.max(leastTop, safe.top);
    final bottom = math.max(leastBottom, safe.bottom + NamaaSpace.s2);
    final left =
        size.height - needs - (top - leastTop) - (bottom - leastBottom);
    // Little room: the plant goes up beside the language.
    final low = keyboard || left < 72;
    final side = low ? NamaaMobile.touch : math.min(172.0, left);
    final gap = low ? 16.0 : NamaaSpace.s4;
    return AccountPlan._(
      mobile: true,
      top: top,
      plant: Rect.fromLTWH(
        (size.width - side) / 2,
        low ? top : top + 44,
        side,
        side,
      ),
      header: low ? 60 : 44 + side,
      width: math.min(_formWidth, size.width - NamaaSpace.s4 * 2),
      column: size.width,
      languageLeaves: size.height <= _short,
      title: keyboard ? NamaaText.title2 : WelcomeText.title,
      sentence: NamaaText.body,
      beforeFields: gap,
      between: size.height <= _short ? 12 : 16,
      beforeButton: gap,
      buttonAfterNews: gap,
      aroundOr: 16,
      beforeFoot: 0,
      codeHeight: 64,
      codeDigit: 28,
    );
  }

  factory AccountPlan.desktop(Size size, {required bool rtl}) {
    final large = size.width >= 1500 && size.height >= 840;
    final small = size.width <= 1040 || size.height <= 760;
    final short = size.height <= _short;
    final column = math.max(460.0, size.width * 7 / 12);
    T of<T>(T normal, T whenLarge, T whenSmall) => large
        ? whenLarge
        : small
        ? whenSmall
        : normal;
    final plant = of(320.0, 400.0, 260.0);
    final middle = column + (size.width - column) / 2;
    final (height, corner) = of((60.0, 28.0), (68.0, 34.0), (52.0, 28.0));
    final start = of(24.0, 28.0, 24.0);
    final words = of(_words(18, 30), _words(20, 34), _words(16, 28));
    final buttonHeight = of(56.0, 64.0, 48.0);
    final buttonCorner = of(28.0, 32.0, 28.0);
    final buttonWords = of(_words(16, 24), _words(18, 28), _words(16, 24));
    final button = NamaaStyle(
      height: buttonHeight,
      corners: BorderRadius.circular(buttonCorner),
      text: buttonWords,
      iconSize: 22,
    );
    return AccountPlan._(
      mobile: false,
      plant: Rect.fromCenter(
        center: Offset(rtl ? size.width - middle : middle, size.height / 2),
        width: plant,
        height: plant,
      ),
      width: math.min(large ? 600.0 : _formWidth, column - 80),
      column: column,
      title: of(NamaaText.display, _titleLarge, WelcomeText.displayNarrow),
      sentence: of(WelcomeText.lead, _sentenceLarge, NamaaText.body),
      beforeFields: short ? 16 : of(32.0, 40.0, 24.0),
      between: short ? 12 : 16,
      beforeButton: short ? 12 : 24,
      buttonAfterNews: 16,
      aroundOr: short ? 12 : 16,
      beforeFoot: short ? 4 : 16,
      codeHeight: of(80.0, 92.0, 68.0),
      codeDigit: of(36.0, 42.0, 30.0),
      field: NamaaStyle(
        height: height,
        corners: BorderRadius.circular(corner),
        // The box of an icon at the end has 8 of empty room around it.
        padding: EdgeInsetsDirectional.only(start: start, end: start - 8),
        text: words,
        iconSize: NamaaIconSize.md,
      ),
      button: button,
      // Beside each other in a narrow window the words are smaller.
      social: size.width <= 1040
          ? NamaaStyle(
              height: buttonHeight,
              corners: BorderRadius.circular(buttonCorner),
              text: _words(14, 22),
              iconSize: 22,
            )
          : button,
      label: of(_words(16, 24), _words(18, 28), _words(16, 24)),
      labelWidth: large ? 112 : 96,
      labelGap: 16,
      noteIndent: start,
    );
  }

  /// A window or a phone this low has less room between its parts.
  static const double _short = 680;

  /// The widest the form gets, on an iPad and in a window that is not large.
  static const double _formWidth = 520;

  static TextStyle _words(double size, double line) =>
      TextStyle(fontSize: size, height: line / size);

  static final TextStyle _titleLarge = WelcomeText.of(52, 68);
  static final TextStyle _sentenceLarge = WelcomeText.of(
    20,
    34,
    FontWeight.w400,
  );

  /// The plan of the phone on the way from [a] to [b], while the keyboard comes
  /// or goes.
  static AccountPlan lerp(AccountPlan a, AccountPlan b, double t) {
    double mix(double from, double to) => lerpDouble(from, to, t)!;
    return AccountPlan._(
      mobile: true,
      top: a.top,
      plant: Rect.lerp(a.plant, b.plant, t)!,
      header: mix(a.header, b.header),
      width: a.width,
      column: a.column,
      title: TextStyle.lerp(a.title, b.title, t)!,
      sentence: a.sentence,
      beforeFields: mix(a.beforeFields, b.beforeFields),
      between: a.between,
      beforeButton: mix(a.beforeButton, b.beforeButton),
      buttonAfterNews: mix(a.buttonAfterNews, b.buttonAfterNews),
      aroundOr: a.aroundOr,
      beforeFoot: a.beforeFoot,
      codeHeight: a.codeHeight,
      codeDigit: a.codeDigit,
      languageLeaves: a.languageLeaves,
    );
  }

  final bool mobile;

  /// Phone only: the screen is so low that the language goes while the keyboard
  /// is open.
  final bool languageLeaves;

  /// The square of the pot and the plant, in the page, before any scrolling.
  final Rect plant;

  /// Of the words and the form.
  final double width;

  /// Of the side of the computer that has the form.
  final double column;
  final TextStyle title;
  final TextStyle sentence;

  /// Phone only: the top edge, and the room above the title.
  final double top;
  final double header;

  final double beforeFields;
  final double between;
  final double beforeButton;
  final double buttonAfterNews;
  final double aroundOr;
  final double beforeFoot;

  /// Of the boxes of the code, and of a digit in one.
  final double codeHeight;
  final double codeDigit;

  double get codeRadius => mobile ? NamaaRadius.sm : NamaaRadius.row;

  /// Between two boxes, and what is added after the third.
  double get codeGap => mobile ? 8 : 10;
  double get codeMiddle => mobile ? 12 : 14;

  /// The widest that a box may be. On the computer they fill the form.
  double get codeWidth => mobile ? 52 : double.infinity;
  double get codeCaret => mobile ? 28 : 36;

  /// The plant while the account gets ready, alone in the middle.
  double get readyPlant => mobile ? 200 : 300;

  /// The buttons under it: one width on the phone, one height on the computer.
  NamaaStyle get readyButton => mobile
      ? const NamaaStyle(width: 240)
      : NamaaStyle(
          height: 48,
          corners: BorderRadius.circular(28),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          text: _words(16, 24),
        );

  /// The email that the code went to.
  TextStyle get email => emailSizes(mobile);

  static TextStyle emailSizes(bool mobile) =>
      mobile ? _words(16, 28) : _words(18, 30);

  /// The line under the boxes.
  TextStyle get message => mobile ? NamaaText.small : _words(16, 24);

  final NamaaStyle field;
  final NamaaStyle button;

  /// The buttons of the other ways to sign in.
  final NamaaStyle social;
  final TextStyle? label;
  final double? labelWidth;
  final double? labelGap;
  final double noteIndent;
}
