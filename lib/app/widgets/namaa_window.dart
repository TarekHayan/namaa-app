import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_tip.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:window_manager/window_manager.dart';

/// The desktop window without the frame of the system: the app draws the bar
/// and, on Windows and Linux, the three buttons.
abstract final class NamaaWindow {
  /// The app draws the frame. False on phones and in tests.
  static bool framed = false;

  /// A Mac draws its own three buttons, over the app.
  static bool isMac(BuildContext context) =>
      framed && Theme.of(context).platform == TargetPlatform.macOS;

  /// They stay at the left in every language: over the sidebar when it is
  /// there, and otherwise over the end of the top bar.
  static bool macButtonsAtStart(BuildContext context) =>
      isMac(context) && Directionality.of(context) == TextDirection.ltr;
  static bool macButtonsAtEnd(BuildContext context) =>
      isMac(context) && Directionality.of(context) == TextDirection.rtl;

  static bool get _isDesktop =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.windows ||
        TargetPlatform.macOS ||
        TargetPlatform.linux => true,
        _ => false,
      };

  /// Call it in `main`, before `runApp`.
  static Future<void> start() async {
    if (!_isDesktop) return;
    WidgetsFlutterBinding.ensureInitialized();
    await windowManager.ensureInitialized();
    // On a Mac this would also make the whole window see-through, so
    // `MainFlutterWindow.swift` hides the title bar there.
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
    }
    await windowManager.setMinimumSize(
      const Size(NamaaDesktop.windowMinWidth, NamaaDesktop.windowMinHeight),
    );
    framed = true;
  }

  static Future<void> toggleMaximized() async =>
      await windowManager.isMaximized()
      ? windowManager.unmaximize()
      : windowManager.maximize();
}

/// Moves the window when it is dragged. Two clicks make it fill the screen, or
/// give its size back.
class NamaaWindowDragArea extends StatelessWidget {
  const NamaaWindowDragArea({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) => NamaaWindow.framed
      ? GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onPanStart: (_) => windowManager.startDragging(),
          onDoubleTap: NamaaWindow.toggleMaximized,
          child: child ?? const SizedBox.expand(),
        )
      : child ?? const SizedBox.shrink();
}

/// The top of a screen that has no top bar of its own.
class NamaaWindowBar extends StatelessWidget {
  const NamaaWindowBar({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: NamaaDesktop.topBar,
    child: Stack(
      children: [
        const Positioned.fill(child: NamaaWindowDragArea()),
        if (NamaaWindowButtons.shows(context))
          const PositionedDirectional(
            top: 0,
            bottom: 0,
            end: 14,
            child: NamaaWindowButtons(),
          ),
      ],
    ),
  );
}

/// Minimize, maximize and close. Mac keeps its own.
class NamaaWindowButtons extends StatefulWidget {
  const NamaaWindowButtons({super.key});

  static bool shows(BuildContext context) =>
      NamaaWindow.framed && Theme.of(context).platform != TargetPlatform.macOS;

  @override
  State<NamaaWindowButtons> createState() => _NamaaWindowButtonsState();
}

class _NamaaWindowButtonsState extends State<NamaaWindowButtons>
    with WindowListener {
  bool _maximized = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    unawaited(_read());
  }

  Future<void> _read() async {
    final maximized = await windowManager.isMaximized();
    if (mounted) setState(() => _maximized = maximized);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() => setState(() => _maximized = true);

  @override
  void onWindowUnmaximize() => setState(() => _maximized = false);

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: NamaaSpace.s1,
      children: [
        _WindowButton(
          icon: PhosphorIconsLight.minus,
          label: strings.windowMinimize,
          onTap: windowManager.minimize,
        ),
        _WindowButton(
          icon: PhosphorIconsLight.copySimple,
          label: _maximized ? strings.windowRestore : strings.windowMaximize,
          onTap: NamaaWindow.toggleMaximized,
        ),
        _WindowButton(
          icon: PhosphorIconsLight.x,
          label: strings.windowClose,
          onTap: windowManager.close,
        ),
      ],
    );
  }
}

class _WindowButton extends StatelessWidget {
  const _WindowButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return NamaaPressable(
      onTap: onTap,
      label: label,
      scale: 1,
      builder: (context, state) => NamaaTip(
        text: label,
        visible: state.hovered || state.ringed,
        child: NamaaSurface(
          color: state.pick(
            normal: colors.fill.withValues(alpha: 0),
            hover: colors.fill,
            press: colors.softHover,
          ),
          child: SizedBox.square(
            dimension: NamaaDesktop.round,
            child: Center(
              child: AnimatedSwitcher(
                duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                child: NamaaIcon(
                  icon,
                  key: ValueKey(icon),
                  size: NamaaIconSize.xs,
                  color: colors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
