import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/google_colors.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_svg_path.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The button of Apple is built and stays hidden until Apple can be used.
const appleShown = false;

/// Only an iPhone and a Mac may show the button of Apple.
bool offersApple(BuildContext context, {bool shown = appleShown}) =>
    shown &&
    switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };

/// The line between the form and the other ways in.
class OrLine extends StatelessWidget {
  const OrLine(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final line = Expanded(
      child: SizedBox(
        height: NamaaLine.border,
        child: ColoredBox(color: colors.border),
      ),
    );
    return Row(
      spacing: 16,
      children: [
        line,
        Text(words, style: NamaaText.small.copyWith(color: colors.text2)),
        line,
      ],
    );
  }
}

/// Going on with Google or Apple. On an iPhone the two are beside each other as
/// marks only, and on a Mac with their words.
class OtherWays extends StatelessWidget {
  const OtherWays({
    super.key,
    required this.onGoogle,
    required this.onApple,
    this.apple = appleShown,
    this.googleBusy = false,
    this.style = const NamaaStyle(),
  });

  final VoidCallback onGoogle;
  final VoidCallback onApple;
  final bool apple;

  /// The server is asked about the account chosen at Google.
  final bool googleBusy;
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final both = offersApple(context, shown: apple);
    final marks = both && NamaaDevice.isMobile(context);
    // A null [busy] is a way that never waits.
    Widget way(
      Key key,
      Widget mark,
      String words,
      VoidCallback onPressed, {
      bool? busy,
    }) => marks
        ? NamaaIconButton(
            key: key,
            icon: busy ?? false ? const _MarkLoader() : mark,
            label: words,
            onPressed: onPressed,
            style: style.or(
              const NamaaStyle(
                width: double.infinity,
                height: NamaaMobile.button,
              ),
            ),
          )
        : NamaaButton(
            key: key,
            label: words,
            icon: mark,
            onPressed: onPressed,
            kind: NamaaButtonKind.secondary,
            expand: true,
            // The same words stay, and the loader takes the place of the mark.
            work: busy == null ? null : NamaaWork.other,
            busyLabel: words,
            status: busy ?? false
                ? NamaaButtonStatus.busy
                : NamaaButtonStatus.idle,
            style: style,
          );
    final google = way(
      const Key('google'),
      const GoogleMark(),
      strings.accountGoogle,
      onGoogle,
      busy: googleBusy,
    );
    if (!both) return google;
    return Row(
      spacing: NamaaSpace.s2,
      children: [
        Expanded(child: google),
        Expanded(
          child: way(
            const Key('apple'),
            const NamaaIcon(PhosphorIconsFill.appleLogo),
            strings.accountApple,
            onApple,
          ),
        ),
      ],
    );
  }
}

/// The loader where a mark was, at the size and in the color of the icons.
class _MarkLoader extends StatelessWidget {
  const _MarkLoader();

  @override
  Widget build(BuildContext context) {
    final icons = IconTheme.of(context);
    return NamaaLoader(size: icons.size!, color: icons.color);
  }
}

/// The mark of Google as they draw it, in its four colors in both themes, at
/// the size of the icons around it.
class GoogleMark extends StatelessWidget {
  const GoogleMark({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(IconTheme.of(context).size!),
    painter: const _GoogleMarkPainter(),
  );
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  /// The side of the square of the drawing.
  static const _side = 48.0;

  /// The smooth curve of their yellow part is written out, since [namaaSvgPath]
  /// reads no `s`.
  static final _parts = [
    (
      GoogleColors.red,
      namaaSvgPath(
        'M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 '
        '14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z',
      ),
    ),
    (
      GoogleColors.blue,
      namaaSvgPath(
        'M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 '
        '5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z',
      ),
    ),
    (
      GoogleColors.yellow,
      namaaSvgPath(
        'M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59c0-1.6.27-3.14.76-4.59l-7.98-6.19'
        'C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z',
      ),
    ),
    (
      GoogleColors.green,
      namaaSvgPath(
        'M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 '
        '2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 '
        '48z',
      ),
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _side, size.height / _side);
    for (final (color, path) in _parts) {
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_GoogleMarkPainter old) => false;
}
