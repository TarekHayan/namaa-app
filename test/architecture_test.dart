import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/architecture.dart';

void main() {
  test('every file imports only what its place allows', () {
    final own = RegExp(
      r"^(?:import|export) 'package:namaa/([^']+)'",
      multiLine: true,
    );
    final relative = RegExp(
      r"^(?:import|export) '(?!dart:|package:)",
      multiLine: true,
    );
    final problems = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll(r'\', '/').substring('lib/'.length);
      final code = file.readAsStringSync();
      if (relative.hasMatch(code) && !path.startsWith('l10n/')) {
        problems.add('$path: a relative import');
      }
      for (final match in own.allMatches(code)) {
        final problem = importProblem(path, match[1]!);
        if (problem != null) {
          problems.add('$path imports ${match[1]}: $problem');
        }
      }
    }
    expect(problems, isEmpty);
  });

  test('the rules catch what they are for', () {
    for (final (file, imported) in [
      ('foundation/sync/engine.dart', 'sections/tasks/domain/task.dart'),
      ('foundation/sync/engine.dart', 'app/widgets/namaa_button.dart'),
      ('sections/faith/domain/wird.dart', 'sections/tasks/data/tasks.dart'),
      ('app/namaa_app.dart', 'dev/a_tool.dart'),
      ('sections/tasks/presentation/page.dart', 'app/dependencies.dart'),
    ]) {
      expect(
        importProblem(file, imported),
        isNotNull,
        reason: '$file $imported',
      );
    }
    for (final (file, imported) in [
      ('sections/tasks/data/tasks.dart', 'foundation/database/database.dart'),
      ('sections/tasks/data/tasks.dart', 'sections/tasks/data/table.dart'),
      ('sections/tasks/presentation/page.dart', 'app/widgets/namaa_row.dart'),
      ('main.dart', 'app/dependencies.dart'),
    ]) {
      expect(importProblem(file, imported), isNull, reason: '$file $imported');
    }
  });
}
