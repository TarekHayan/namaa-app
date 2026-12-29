import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';

/// The picture of [painter] at 200 by 200, 4 bytes for each point.
Future<List<int>> picture(CustomPainter painter) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..drawColor(Colors.white, BlendMode.src);
  painter.paint(canvas, const Size.square(200));
  final image = await recorder.endRecording().toImage(200, 200);
  return (await image.toByteData())!.buffer.asUint8List();
}

void main() {
  final ink = NamaaPlantInk.of(NamaaColors.light);

  group('the shape is where the design says', () {
    final file = File('test/fixtures/plant_rig_test.json');
    final cases = (jsonDecode(file.readAsStringSync()) as Map)['cases'] as List;
    for (final each in cases.cast<Map<String, dynamic>>()) {
      final pose = each['pose'] as Map<String, dynamic>;
      double of(String name) => (pose[name] as num).toDouble();
      test('at $pose', () {
        final outlines = NamaaPlant.outlines(
          NamaaPlantPose(
            lean: of('ln'),
            small: of('a'),
            big: of('b'),
            seed: of('m'),
          ),
        );
        for (final (path, name) in const [
          (0, 'small_leaf_light_half_points'),
          (1, 'big_leaf_light_half_points'),
          (2, 'body_points'),
        ]) {
          final expected = each[name] as Map<String, dynamic>;
          expect(expected, isNotEmpty);
          expected.forEach((index, value) {
            final [x, y] = [
              for (final number in value as List) (number as num).toDouble(),
            ];
            final point = outlines[path][int.parse(index)];
            expect(point.dx, closeTo(x, 0.02), reason: '$name $index');
            expect(point.dy, closeTo(y, 0.02), reason: '$name $index');
          });
        }
      });
    }
    test('and all the cases are read', () => expect(cases, hasLength(7)));
  });

  test('at rest it looks as the mark that has just grown', () async {
    final plant = await picture(
      NamaaPlantPainter(pose: ValueNotifier(const NamaaPlantPose()), ink: ink),
    );
    final mark = await picture(
      NamaaMarkPainter(
        animation: const AlwaysStoppedAnimation(1),
        still: false,
        fades: false,
        upper: ink.light,
        lower: ink.dark,
      ),
    );
    var changed = 0;
    for (var i = 0; i < plant.length; i += 4) {
      if ((plant[i] - mark[i]).abs() > 60) changed++;
    }
    // Only the hair of its edge may differ.
    expect(changed, lessThan(200 * 200 * 0.002));
  });

  test('its colors are solid', () {
    expect(ink.light.toARGB32(), 0xFF7C7C7C);
    expect(ink.dark, NamaaColors.light.text);
    final night = NamaaPlantInk.of(NamaaColors.dark);
    expect(night.light.toARGB32(), 0xFF858585);
  });

  test('a push makes it sway, and it comes back', () {
    final sway = NamaaPlantSway()..push(110, 240, -280);
    var most = 0.0;
    for (var i = 0; i < 60 * 6; i++) {
      sway.live(i / 60, 1 / 60);
      most = math.max(most, sway.pose.lean.abs());
      expect(sway.pose.small.abs(), lessThanOrEqualTo(22));
      expect(sway.pose.big.abs(), lessThanOrEqualTo(22));
    }
    expect(most, greaterThan(4));
    expect(sway.pose.lean.abs(), lessThan(2));

    for (var i = 0; i < 60 * 4; i++) {
      sway.settle(1 / 60);
    }
    expect(sway.pose.lean, closeTo(0, 0.05));
    expect(sway.pose.big, closeTo(0, 0.05));
  });
}
