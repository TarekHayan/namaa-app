import 'package:drift/drift.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.drift.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/account/open_account.dart';

/// One row, which stays on this device: it is not synchronized, so it never
/// counts as unsent.
@DataClassName('OnboardingDraftRow')
class OnboardingDrafts extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();
  TextColumn get step => text()();
  TextColumn get firstName => text()();
  TextColumn get familyName => text()();
  TextColumn get gender => text().nullable()();
  TextColumn get day => text()();
  TextColumn get month => text()();
  TextColumn get year => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftAccessor(tables: [OnboardingDrafts])
class OnboardingDraftStore extends DatabaseAccessor<GeneratedDatabase>
    with $OnboardingDraftStoreMixin {
  OnboardingDraftStore(OpenAccount account)
    : _settings = account.settings,
      super(account.db);

  final AccountSettingsStore _settings;

  Future<OnboardingDraft?> read() async {
    final row = await select(onboardingDrafts).getSingleOrNull();
    if (row == null) return null;
    return OnboardingDraft(
      step: OnboardingStep.values.asNameMap()[row.step] ?? OnboardingStep.names,
      firstName: row.firstName,
      familyName: row.familyName,
      gender: Gender.values.asNameMap()[row.gender],
      day: row.day,
      month: row.month,
      year: row.year,
    );
  }

  Future<void> write(OnboardingDraft draft) =>
      into(onboardingDrafts).insertOnConflictUpdate(
        OnboardingDraftsCompanion.insert(
          id: const Value(0),
          step: draft.step.name,
          firstName: draft.firstName,
          familyName: draft.familyName,
          gender: Value(draft.gender?.name),
          day: draft.day,
          month: draft.month,
          year: draft.year,
        ),
      );

  /// Saves the answers and forgets the draft, both or neither.
  Future<void> finish(AboutUser about) => transaction(() async {
    await _settings.saveAbout(about);
    await drop();
  });

  /// Forgets the draft, as when the answers came from another device.
  Future<void> drop() => delete(onboardingDrafts).go();
}
