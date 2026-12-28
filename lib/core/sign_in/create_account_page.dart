import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Where a person makes their account. Only its plant and its first words are
/// here: the form is not built yet, and its room is kept.
class CreateAccountPage extends StatefulWidget {
  const CreateAccountPage({super.key, this.plant});

  /// The plant of Welcome, when the page opens from there.
  final NamaaPlantOnItsWay? plant;

  @override
  State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {
  /// A title waits this long before its first word.
  static const _lead = 160;

  late bool _titled = widget.plant == null;
  late bool _worded = widget.plant == null;
  final _waits = <Timer>[];

  @override
  void initState() {
    super.initState();
    if (widget.plant == null) return;
    void at(double ms, VoidCallback show) => _waits.add(
      Timer(Duration(milliseconds: ms.toInt()), () => setState(show)),
    );
    at(PlantArrival.words - _lead, () => _titled = true);
    at(PlantArrival.words, () => _worded = true);
  }

  @override
  void dispose() {
    for (final wait in _waits) {
      wait.cancel();
    }
    super.dispose();
  }

  void _language() => unawaited(
    context.read<DeviceSettingsCubit>().change(
      (now) => now.copyWith(
        language: Localizations.localeOf(context).languageCode == 'ar'
            ? 'en'
            : 'ar',
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, box) {
        final mobile = NamaaDevice.isMobile(context);
        final plan = mobile
            ? _Plan.mobile(box.biggest, MediaQuery.paddingOf(context))
            : _Plan.desktop(
                box.biggest,
                rtl: Directionality.of(context) == TextDirection.rtl,
              );
        final beside = !mobile && NamaaWindowButtons.shows(context);
        return Stack(
          children: [
            Positioned.fill(
              child: PottedPlant(
                box: plan.plant,
                // Nothing is written yet.
                growth: 0.26,
                from: widget.plant,
              ),
            ),
            Positioned.fromRect(
              rect: plan.words,
              child: _words(context, plan, mobile),
            ),
            if (!mobile)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: NamaaWindowBar(),
              ),
            PositionedDirectional(
              top: mobile
                  ? plan.top
                  : beside
                  ? (NamaaDesktop.topBar - NamaaDesktop.round) / 2
                  : 16,
              end: beside
                  ? NamaaDesktop.round * 3 +
                        NamaaSpace.s1 * 2 +
                        14 +
                        NamaaSpace.s3
                  : !mobile && NamaaWindow.macButtonsAtEnd(context)
                  ? NamaaDesktop.macButtons + NamaaSpace.s3
                  : NamaaSpace.s4,
              child: IgnorePointer(
                ignoring: !_worded,
                child: AnimatedOpacity(
                  opacity: _worded ? 1 : 0,
                  duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                  child: WelcomeLanguage(onSwitch: _language),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _words(BuildContext context, _Plan plan, bool mobile) {
    final strings = NamaaStrings.of(context);
    final colors = NamaaColors.of(context);
    final width = plan.words.width;
    return OverflowBox(
      alignment: Alignment.topCenter,
      maxHeight: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: mobile
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        spacing: NamaaSpace.s1,
        children: [
          SizedBox(
            width: width,
            child: WelcomeTitle(
              lines: WelcomeLines.title(
                strings.accountCreateTitle,
                plan.title,
                width,
                context,
              ),
              style: plan.title,
              color: colors.text,
              round: 0,
              shown: _titled,
              align: mobile
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
            ),
          ),
          WelcomeRise(
            shown: _worded,
            by: 12,
            wait: 80,
            child: Text(
              strings.accountCreateText,
              textAlign: mobile ? TextAlign.center : TextAlign.start,
              style: plan.sentence.copyWith(color: colors.text2),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the plant and the words are, as approved in the design.
class _Plan {
  const _Plan({
    required this.plant,
    required this.words,
    required this.title,
    required this.sentence,
    this.top = 0,
  });

  factory _Plan.mobile(Size size, EdgeInsets safe) {
    // What the page needs without the plant, with the least edges.
    const needs = 680.0, leastTop = 12.0, leastBottom = 16.0;
    final top = math.max(leastTop, safe.top);
    final bottom = math.max(leastBottom, safe.bottom + NamaaSpace.s2);
    final left =
        size.height - needs - (top - leastTop) - (bottom - leastBottom);
    final low = left < 72;
    final side = low ? 48.0 : math.min(172.0, left);
    final plant = Rect.fromLTWH(
      (size.width - side) / 2,
      low ? top : top + 44,
      side,
      side,
    );
    return _Plan(
      top: top,
      plant: plant,
      words: Rect.fromLTRB(
        NamaaSpace.s4,
        low ? top + 60 : plant.bottom,
        size.width - NamaaSpace.s4,
        size.height,
      ),
      title: WelcomeText.title,
      sentence: NamaaText.body,
    );
  }

  factory _Plan.desktop(Size size, {required bool rtl}) {
    final large = size.width >= 1500 && size.height >= 840;
    final small = size.width <= 1040 || size.height <= 760;
    final short = size.height <= 680;
    final form = math.max(460.0, size.width * 7 / 12);
    final width = small
        ? math.min(520.0, form - 80)
        : math.min(large ? 600.0 : 520.0, form - 80);
    // The words, and the form that comes under them.
    final high = large
        ? 586.0
        : small
        ? 438.0
        : 532.0;
    final middle = (size.height + (short ? 40 - 16 : 72 - 32)) / 2;
    final side = large
        ? 400.0
        : small
        ? 260.0
        : 320.0;
    double across(double fromStart) => rtl ? size.width - fromStart : fromStart;
    return _Plan(
      plant: Rect.fromCenter(
        center: Offset(across(form + (size.width - form) / 2), size.height / 2),
        width: side,
        height: side,
      ),
      words: Rect.fromCenter(
        center: Offset(across(form / 2), middle),
        width: width,
        height: high,
      ),
      title: large
          ? AccountText.titleLarge
          : small
          ? WelcomeText.displayNarrow
          : NamaaText.display,
      sentence: large
          ? AccountText.sentenceLarge
          : small
          ? NamaaText.body
          : WelcomeText.lead,
    );
  }

  final Rect plant;
  final Rect words;
  final TextStyle title;
  final TextStyle sentence;
  final double top;
}

/// Sizes that were approved for the account pages of a large window only.
abstract final class AccountText {
  static final TextStyle titleLarge = WelcomeText.of(52, 68);
  static final TextStyle sentenceLarge = WelcomeText.of(
    20,
    34,
    FontWeight.w400,
  );
}
