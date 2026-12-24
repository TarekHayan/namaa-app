import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';

/// The five vibrations of the mobile design. The desktop design has none.
///
/// Call them at the moment the eye sees the result, once per action.
abstract final class NamaaHaptics {
  static final Stopwatch _sinceTick = Stopwatch();

  static bool _on(BuildContext context) =>
      NamaaDevice.isMobile(context) &&
      (context.getInheritedWidgetOfExactType<NamaaEffects>()?.haptics ?? true);

  /// A step under the finger: a wheel value, or a drag passing its limit.
  static void tick(BuildContext context) {
    if (!_on(context)) return;
    if (_sinceTick.isRunning && _sinceTick.elapsed < NamaaTiming.hapticGap) {
      return;
    }
    _sinceTick
      ..reset()
      ..start();
    HapticFeedback.selectionClick();
  }

  /// A switch turning on or off.
  static void light(BuildContext context) =>
      _run(context, HapticFeedback.lightImpact);

  /// A deletion, when the lid of the trash shuts.
  static void medium(BuildContext context) =>
      _run(context, HapticFeedback.mediumImpact);

  /// A save that really succeeded.
  static void success(BuildContext context) =>
      _run(context, HapticFeedback.successNotification);

  /// A save that failed, or a switch that did not work.
  static void error(BuildContext context) =>
      _run(context, HapticFeedback.errorNotification);

  static void _run(BuildContext context, Future<void> Function() haptic) {
    if (_on(context)) haptic();
  }
}
