import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// One dot for each character that a password needs. When all are filled they
/// gather into a check mark. For the eye only.
class PasswordDots extends StatelessWidget {
  const PasswordDots(this.letters, {super.key});

  final int letters;

  static const int _count = SignInState.passwordLength;
  static const double _dot = 6;
  static const double _step = _dot * 2;
  static const double _width = _step * _count - _dot;
  static const double _height = 22;
  static const double _circle = 20;
  static const double _check = 14;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final full = letters >= _count;
    final fast = NamaaMotion.of(context, NamaaMotion.fastEnter);
    final base = NamaaMotion.of(context, NamaaMotion.baseEnter);
    // The check waits for the dots to start on their way.
    const wait = NamaaMotion.fastEnter;
    final whole = wait + NamaaMotion.baseEnter;
    return ExcludeSemantics(
      child: SizedBox(
        width: _width,
        height: _height,
        child: Stack(
          children: [
            for (var i = 0; i < _count; i++)
              AnimatedPositionedDirectional(
                duration: base,
                curve: NamaaMotion.easeMorph,
                // Gathered, they are in the middle of the circle at the end.
                start: full ? _width - (_circle + _dot) / 2 : i * _step,
                top: (_height - _dot) / 2,
                width: _dot,
                height: _dot,
                child: AnimatedOpacity(
                  opacity: full ? 0 : 1,
                  duration: fast,
                  child: AnimatedScale(
                    scale: i < letters ? 1.25 : 1,
                    duration: base,
                    curve: NamaaMotion.easeEnter,
                    child: AnimatedContainer(
                      duration: fast,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < letters ? colors.text : colors.softPress,
                      ),
                    ),
                  ),
                ),
              ),
            PositionedDirectional(
              end: 0,
              top: (_height - _circle) / 2,
              width: _circle,
              height: _circle,
              child: AnimatedScale(
                scale: full ? 1 : 0,
                duration: full ? NamaaMotion.of(context, whole) : base,
                curve: full
                    ? Interval(
                        wait.inMilliseconds / whole.inMilliseconds,
                        1,
                        curve: NamaaMotion.easeEnter,
                      )
                    : NamaaMotion.easeEnter,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.text,
                  ),
                  child: Center(
                    child: NamaaIcon(
                      PhosphorIconsLight.check,
                      size: _check,
                      color: colors.bg,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
