import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_date_text.dart';
import 'package:namaa/app/widgets/namaa_dialog.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_shortcut.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/dev/trial/trial_data.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// "Today", "Tomorrow", or such as "Friday 25 December".
String dayName(BuildContext context, DateTime day) {
  final today = TrialScope.data(context).today;
  if (DateUtils.isSameDay(day, today)) {
    return tr(context, 'النهارده', 'Today');
  }
  if (DateUtils.isSameDay(day, namaaAddDays(today, 1))) {
    return tr(context, 'بكرة', 'Tomorrow');
  }
  return '${namaaWeekdayName(context, day.weekday)} ${day.day} '
      '${namaaMonthName(context, day.month)}';
}

/// Such as `5:30 م`.
String timeName(BuildContext context, TimeOfDay time) {
  final half = time.period == DayPeriod.am
      ? tr(context, 'ص', 'AM')
      : tr(context, 'م', 'PM');
  return '${namaaTimeText(time)} $half';
}

String comma(BuildContext context) => tr(context, '، ', ', ');

/// Arabic words without what people leave out when they type fast.
String plainWords(String text) => text
    .toLowerCase()
    .trim()
    .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

bool isStill(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Removes [tasks] at once, and lets the user take them back.
void removeWithUndo(BuildContext context, Iterable<Task> tasks) {
  final toasts = NamaaToasts.of(context);
  final deleted = tr(context, 'اتحذفت', 'Deleted');
  final returned = tr(context, 'رجعت مكانها', 'Restored');
  final back = TrialScope.data(context).remove(tasks);
  toasts.show(
    NamaaToast(
      deleted,
      icon: const NamaaIcon(PhosphorIconsLight.trash),
      onUndo: () {
        back();
        toasts.show(NamaaToast(returned, kind: NamaaToastKind.success));
      },
    ),
  );
}

void copyWords(BuildContext context, String text) {
  Clipboard.setData(ClipboardData(text: text));
  NamaaToasts.show(
    context,
    NamaaToast(
      tr(context, 'الاسم اتنسخ', 'Name copied'),
      icon: const NamaaIcon(PhosphorIconsLight.copySimple),
    ),
  );
}

/// Brings a page in: up from below for a place, and from the side for what is
/// deeper.
class TrialEntering extends StatelessWidget {
  const TrialEntering({super.key, this.deeper = false, required this.child});

  final bool deeper;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final from = deeper
        ? Offset(rtl ? -20 : 20, 0)
        : const Offset(0, NamaaSpace.s2);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
      curve: NamaaMotion.easeEnter,
      builder: (context, t, child) => Transform.translate(
        offset: from * (1 - t),
        child: Opacity(opacity: t.clamp(0, 1), child: child),
      ),
      child: child,
    );
  }
}

/// A form with a save button that shows its work: a page with a floating bar
/// on mobile, and a card beside the list on desktop.
class TrialEditor extends StatefulWidget {
  const TrialEditor({
    super.key,
    required this.title,
    required this.saveLabel,
    this.card = true,
    required this.changed,
    required this.onSave,
    required this.children,
  });

  final String title;
  final String saveLabel;

  /// False for a page of its own on desktop too.
  final bool card;

  /// Whether leaving now would lose something.
  final bool Function() changed;
  final VoidCallback onSave;
  final List<Widget> children;

  @override
  State<TrialEditor> createState() => _TrialEditorState();
}

class _TrialEditorState extends State<TrialEditor> {
  final GlobalKey<FormState> _form = GlobalKey();
  NamaaButtonStatus _status = NamaaButtonStatus.idle;
  late final TrialNav _nav = TrialScope.nav(context);

  /// The time a real save would take.
  static const Duration _work = Duration(seconds: 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _nav.guard = _mayLeave;
  }

  Future<bool> _mayLeave() async {
    if (!mounted || _status == NamaaButtonStatus.done) return true;
    if (!widget.changed()) return true;
    return showNamaaDialog(
      context,
      title: tr(context, 'تخرج من غير حفظ؟', 'Leave without saving?'),
      description: tr(
        context,
        'اللي كتبته هيضيع.',
        'What you wrote will be lost.',
      ),
      confirmLabel: tr(context, 'اخرج', 'Leave'),
      cancelLabel: tr(context, 'كمّل كتابة', 'Keep writing'),
    );
  }

  Future<void> _save() async {
    if (_status != NamaaButtonStatus.idle) return;
    final wrong = _form.currentState!.validateGranularly();
    if (wrong.isNotEmpty) {
      NamaaHaptics.error(context);
      Scrollable.ensureVisible(
        wrong.first.context,
        alignment: 0.5,
        duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
        curve: NamaaMotion.easeEnter,
      );
      return;
    }
    setState(() => _status = NamaaButtonStatus.busy);
    await Future<void>.delayed(_work);
    if (!mounted) return;
    setState(() => _status = NamaaButtonStatus.done);
    await Future<void>.delayed(NamaaTiming.dialogDone);
    if (!mounted) return;
    widget.onSave();
    _nav.back();
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final save = NamaaButton(
      label: widget.saveLabel,
      work: NamaaWork.save,
      status: _status,
      expand: mobile,
      shortcut: NamaaShortcut.save,
      onPressed: _save,
    );
    final fields = Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: mobile ? NamaaSpace.s3 : 12,
        children: [
          ...widget.children,
          if (!mobile)
            Wrap(
              alignment: WrapAlignment.end,
              spacing: NamaaSpace.s2,
              runSpacing: NamaaSpace.s2,
              children: [
                NamaaButton(
                  label: NamaaStrings.of(context).cancel,
                  kind: NamaaButtonKind.text,
                  onPressed: _nav.back,
                ),
                save,
              ],
            ),
        ],
      ),
    );
    if (mobile || !widget.card) {
      return NamaaPage(
        title: widget.title,
        reading: true,
        onBack: _nav.back,
        bar: mobile ? save : null,
        child: fields,
      );
    }
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent ||
            event.logicalKey != LogicalKeyboardKey.escape) {
          return KeyEventResult.ignored;
        }
        _nav.back();
        return KeyEventResult.handled;
      },
      child: NamaaSurface(
        color: NamaaColors.of(context).fill,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            NamaaSpace.s4,
            NamaaSpace.s3,
            NamaaSpace.s4,
            NamaaSpace.s4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        widget.title,
                        style: NamaaText.title3.copyWith(
                          color: NamaaColors.of(context).text,
                        ),
                      ),
                    ),
                  ),
                  NamaaIconButton(
                    icon: const NamaaIcon(PhosphorIconsLight.x),
                    label: NamaaStrings.of(context).close,
                    kind: NamaaButtonKind.text,
                    onPressed: _nav.back,
                  ),
                ],
              ),
              fields,
            ],
          ),
        ),
      ),
    );
  }
}
