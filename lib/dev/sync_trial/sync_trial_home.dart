import 'dart:async';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_card.dart';
import 'package:namaa/app/widgets/namaa_dialog.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/app/widgets/namaa_theme_change.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/dev/sync_trial/sync_trial_data.dart';
import 'package:namaa/dev/sync_trial/sync_trial_data.drift.dart';
import 'package:namaa/dev/sync_trial/sync_trial_sign_in.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

/// A list of the account alone, a list that the two trial accounts share, and
/// where the synchronization stands.
class TrialHome extends StatefulWidget {
  const TrialHome({super.key, required this.problems});

  final ValueListenable<String?> problems;

  @override
  State<TrialHome> createState() => _TrialHomeState();
}

class _TrialHomeState extends State<TrialHome> {
  late final OpenAccount _account = context.read();
  late final TrialDatabase _db = _account.db as TrialDatabase;
  late final Stream<List<String>> _shared = _db.sharedScopes(_account.id);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: NamaaPage(
      title: tr(context, 'تجربة المزامنة', 'The sync trial'),
      reading: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _State(_account),
          _Notes(
            key: ValueKey(_account.id),
            account: _account.id,
            scope: _account.id,
            title: tr(context, 'قايمتي لوحدي', 'My own list'),
          ),
          StreamBuilder(
            stream: _shared,
            builder: (context, shared) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final scope in shared.data ?? const <String>[])
                  _Notes(
                    key: ValueKey(scope),
                    account: _account.id,
                    scope: scope,
                    title: tr(context, 'القايمة المشتركة', 'The shared list'),
                  ),
              ],
            ),
          ),
          _Settings(_account),
          ValueListenableBuilder(
            valueListenable: widget.problems,
            builder: (context, problem, _) => problem == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: NamaaSpace.s4),
                    child: NamaaProblemWords(problem),
                  ),
          ),
        ],
      ),
    ),
  );
}

/// Where the synchronization stands. Pressing it synchronizes at once.
class _State extends StatelessWidget {
  const _State(this.account);

  final OpenAccount account;

  @override
  Widget build(BuildContext context) => BlocBuilder<SyncCubit, SyncState>(
    bloc: account.sync,
    builder: (context, state) {
      final (icon, title, hint) = switch (state.stage) {
        SyncStage.upToDate => (
          PhosphorIconsLight.cloudCheck,
          tr(context, 'كله متزامن', 'Everything is synchronized'),
          null,
        ),
        SyncStage.working => (
          PhosphorIconsLight.cloudArrowUp,
          tr(context, 'بيزامن دلوقتي', 'Synchronizing'),
          null,
        ),
        SyncStage.waiting => (
          PhosphorIconsLight.cloudSlash,
          tr(context, 'مفيش اتصال بالسيرفر', 'No connection to the server'),
          tr(
            context,
            'كمّل عادي، كله بيتحفظ هنا ويتبعت لوحده',
            'Go on: all is kept here and sent by itself',
          ),
        ),
        SyncStage.signInAgain => (
          PhosphorIconsLight.cloudWarning,
          tr(context, 'لازم تسجل دخول تاني', 'You have to sign in again'),
          tr(context, 'مفيش حاجة ضاعت', 'Nothing is lost'),
        ),
      };
      final email = Supabase.instance.client.auth.currentUser?.email;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: NamaaSpace.s3,
        children: [
          NamaaRowGroup(
            children: [
              NamaaRow(
                title: title,
                description: hint ?? email,
                icon: NamaaIcon(icon),
                value: state.unsent == 0
                    ? null
                    : tr(
                        context,
                        '${state.unsent} لسه متبعتتش',
                        '${state.unsent} not sent',
                      ),
                onTap: account.sync.now,
              ),
            ],
          ),
          if (state.stage == SyncStage.signInAgain) const TrialSignInForm(),
        ],
      );
    },
  );
}

/// The notes of one scope, with a field that adds to them.
class _Notes extends StatefulWidget {
  const _Notes({
    super.key,
    required this.account,
    required this.scope,
    required this.title,
  });

  final String account;
  final String scope;
  final String title;

  @override
  State<_Notes> createState() => _NotesState();
}

class _NotesState extends State<_Notes> {
  late final _db = context.read<OpenAccount>().db as TrialDatabase;
  late final Stream<List<TrialNote>> _notes = _db.notes(widget.scope);
  String? _editing;

  void _delete(TrialNote note) {
    final toasts = NamaaToasts.of(context);
    unawaited(
      _db.change(note, const TrialNotesCompanion(deleted: Value(true))),
    );
    toasts.show(
      NamaaToast(
        tr(context, 'اتحذفت', 'Deleted'),
        icon: const NamaaIcon(PhosphorIconsLight.trash),
        onUndo: () =>
            _db.change(note, const TrialNotesCompanion(deleted: Value(false))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _notes,
    builder: (context, notes) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NamaaRowGroup(
          title: widget.title,
          children: [
            for (final note in notes.data ?? const <TrialNote>[])
              if (note.id == _editing)
                _Write(
                  key: ValueKey('edit ${note.id}'),
                  label: tr(context, 'تعديل', 'Edit'),
                  start: note.title,
                  onSave: (title) {
                    setState(() => _editing = null);
                    if (title == note.title) return;
                    _db.change(note, TrialNotesCompanion(title: Value(title)));
                  },
                )
              else
                NamaaRow(
                  key: ValueKey(note.id),
                  title: note.title,
                  description: note.createdBy == widget.account
                      ? tr(context, 'كتبها الحساب ده', 'By this account')
                      : tr(context, 'كتبها الحساب التاني', 'By the other one'),
                  done: note.done,
                  onDone: (done) =>
                      _db.change(note, TrialNotesCompanion(done: Value(done))),
                  onTap: () => setState(() => _editing = note.id),
                  actions: [
                    NamaaRowAction.edit(
                      onPressed: () => setState(() => _editing = note.id),
                    ),
                    NamaaRowAction.delete(onPressed: () => _delete(note)),
                  ],
                ),
          ],
        ),
        _Write(
          label: tr(context, 'حاجة جديدة', 'Something new'),
          onSave: (title) => _db.add(widget.scope, title),
        ),
      ],
    ),
  );
}

/// A field with its button.
class _Write extends StatefulWidget {
  const _Write({
    super.key,
    required this.label,
    this.start,
    required this.onSave,
  });

  final String label;

  /// Null for something new: the field empties itself for the next one.
  final String? start;
  final ValueChanged<String> onSave;

  @override
  State<_Write> createState() => _WriteState();
}

class _WriteState extends State<_Write> {
  late final _text = TextEditingController(text: widget.start);
  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _save() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    widget.onSave(text);
    if (widget.start != null) return;
    _text.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: NamaaSpace.s2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: NamaaSpace.s2,
      children: [
        NamaaField(
          label: widget.label,
          controller: _text,
          focusNode: _focus,
          autofocus: widget.start != null,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: NamaaButton(
            label: widget.start == null
                ? tr(context, 'ضيف', 'Add')
                : tr(context, 'احفظ', 'Save'),
            kind: NamaaButtonKind.secondary,
            small: true,
            onPressed: _save,
          ),
        ),
      ],
    ),
  );
}

/// The language goes to every device of the account, the theme stays here.
class _Settings extends StatelessWidget {
  const _Settings(this.account);

  final OpenAccount account;

  Future<void> _signOut(BuildContext context) async {
    final cubit = context.read<AccountCubit>();
    final unsent = account.sync.state.unsent;
    if (unsent > 0) {
      final yes = await showNamaaDialog(
        context,
        title: tr(
          context,
          'فيه $unsent لسه متبعتتش، تخرج برضه؟',
          '$unsent not sent yet. Sign out anyway?',
        ),
        description: tr(
          context,
          'هتفضل محفوظة على الجهاز ده، وتتبعت لما تدخل بنفس الحساب هنا تاني.',
          'They stay on this device, and are sent when this account signs in '
              'here again.',
        ),
        confirmLabel: tr(context, 'اخرج', 'Sign out'),
        cancelLabel: tr(context, 'استنى', 'Wait'),
      );
      if (!yes) return;
    }
    await cubit.signOut();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DeviceSettingsCubit, DeviceSettings>(
        builder: (context, device) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NamaaRowGroup(
              title: tr(
                context,
                'اللغة، على كل أجهزة الحساب',
                'Language, on every device of the account',
              ),
              children: [
                for (final (language, words) in [
                  (null, tr(context, 'زي الجهاز', 'As the device')),
                  ('ar', 'العربية'),
                  ('en', 'English'),
                ])
                  NamaaRow(
                    title: words,
                    icon: const NamaaIcon(PhosphorIconsLight.translate),
                    selected: device.language == language,
                    onTap: () => account.settings.setLanguage(language),
                  ),
              ],
            ),
            NamaaRowGroup(
              title: tr(
                context,
                'الشكل، على الجهاز ده بس',
                'Theme, on this device only',
              ),
              children: [
                for (final (theme, icon, words) in [
                  (
                    ThemeMode.system,
                    PhosphorIconsLight.circleHalf,
                    tr(context, 'زي الجهاز', 'As the device'),
                  ),
                  (
                    ThemeMode.light,
                    PhosphorIconsLight.sun,
                    tr(context, 'فاتح', 'Light'),
                  ),
                  (
                    ThemeMode.dark,
                    PhosphorIconsLight.moon,
                    tr(context, 'غامق', 'Dark'),
                  ),
                ])
                  Builder(
                    builder: (row) => NamaaRow(
                      title: words,
                      icon: NamaaIcon(icon),
                      selected: device.theme == theme,
                      onTap: () => NamaaThemeChange.run(
                        row,
                        () => context.read<DeviceSettingsCubit>().change(
                          (s) => s.copyWith(theme: theme),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            NamaaRowGroup(
              title: tr(context, 'الحساب', 'Account'),
              children: [
                NamaaRow(
                  title: tr(context, 'تسجيل الخروج', 'Sign out'),
                  icon: const NamaaIcon(PhosphorIconsLight.signOut),
                  onTap: () => _signOut(context),
                ),
              ],
            ),
          ],
        ),
      );
}
