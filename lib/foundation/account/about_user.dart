enum Gender { male, female }

/// A day of a calendar, without a time or a time zone, so that it stays the
/// same day everywhere.
class BirthDate {
  const BirthDate(this.year, this.month, this.day);

  final int year, month, day;

  /// Null when [text] is not `YYYY-MM-DD` of a day that exists.
  static BirthDate? tryParse(String? text) {
    final parts = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text ?? '');
    if (parts == null) return null;
    final [year, month, day] = [
      1,
      2,
      3,
    ].map((i) => int.parse(parts[i]!)).toList();
    // A day that does not exist moves on to another.
    final real = DateTime.utc(year, month, day);
    if (real.month != month || real.day != day) return null;
    return BirthDate(year, month, day);
  }

  @override
  String toString() =>
      '${'$year'.padLeft(4, '0')}-${'$month'.padLeft(2, '0')}-'
      '${'$day'.padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is BirthDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

/// Who the user is, as far as the account knows.
class AboutUser {
  const AboutUser({
    this.firstName,
    this.familyName,
    this.gender,
    this.birthDate,
  });

  final String? firstName, familyName;
  final Gender? gender;
  final BirthDate? birthDate;

  /// The account has done onboarding. The birth date may be left out.
  bool get onboarded =>
      firstName != null && familyName != null && gender != null;

  @override
  bool operator ==(Object other) =>
      other is AboutUser &&
      other.firstName == firstName &&
      other.familyName == familyName &&
      other.gender == gender &&
      other.birthDate == birthDate;

  @override
  int get hashCode => Object.hash(firstName, familyName, gender, birthDate);
}
