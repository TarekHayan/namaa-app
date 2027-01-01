import 'dart:convert';
import 'dart:ui' as ui;

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/core/onboarding/stretch_shape.dart';

/// Tells how the system measures the kashida.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  await WidgetsBinding.instance.endOfFrame;
  final out = StringBuffer();
  for (final word in ['نور', 'ذكر', 'حسن', 'خلّينا', 'مارس', 'أنثى']) {
    final spot = stretchSpot(word);
    final shape = StretchShape.measure(word);
    out.writeln('$word spot $spot stretches ${shape.stretches} natural ${shape.natural}');
    if (spot == null) continue;
    final long = '${word.substring(0, spot + 1)}ـ${word.substring(spot + 1)}';
    for (final (name, features, family, weight) in [
      ('as the app', const [ui.FontFeature.disable('liga')], NamaaText.family, FontWeight.w500),
      ('no features', const <ui.FontFeature>[], NamaaText.family, FontWeight.w500),
      ('regular', const [ui.FontFeature.disable('liga')], NamaaText.family, FontWeight.w400),
      ('of the system', const <ui.FontFeature>[], null, FontWeight.w500),
    ]) {
      final painter = TextPainter(
        text: TextSpan(text: long, style: TextStyle(fontFamily: family, fontSize: 100, fontWeight: weight, letterSpacing: 0, fontFeatures: features)),
        textDirection: TextDirection.rtl,
      )..layout();
      out.writeln('  $name: width ${painter.maxIntrinsicWidth}');
      for (var i = 0; i < long.length; i++) {
        final boxes = painter.getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 1));
        out.writeln('    $i ${long.codeUnitAt(i).toRadixString(16)}: ${boxes.map((b) => '${b.left.toStringAsFixed(2)}..${b.right.toStringAsFixed(2)} ${b.direction.name}').join(' | ')}'
            '  glyph ${_glyph(painter, i)}');
      }
    }
  }
  await http.post(Uri.parse('http://127.0.0.1:54400/'), body: utf8.encode('$out'));
}

String _glyph(TextPainter painter, int at) {
  final builder = ui.ParagraphBuilder(ui.ParagraphStyle(textDirection: TextDirection.rtl));
  painter.text!.build(builder);
  final paragraph = builder.build()..layout(const ui.ParagraphConstraints(width: 5000));
  final info = paragraph.getGlyphInfoAt(at);
  if (info == null) return 'none';
  return '${info.graphemeClusterCodeUnitRange.start}-${info.graphemeClusterCodeUnitRange.end} ${info.graphemeClusterLayoutBounds.left.toStringAsFixed(2)}..${info.graphemeClusterLayoutBounds.right.toStringAsFixed(2)}';
}
