/// What the import of one file by another breaks, or null when it is allowed.
///
/// `app` is the look and the start of the app, `foundation` is what every
/// Section stands on, `core` is the Core of the product, and `sections` holds
/// the Sections. `dev` is for developers only.
String? importProblem(String file, String imported) {
  final from = file.split('/'), to = imported.split('/');
  final area = from.length > 1 ? from.first : 'main';
  final target = to.length > 1 ? to.first : 'main';
  if (target == 'dev' && area != 'dev') {
    return 'only a developer tool imports dev';
  }
  if (area == 'foundation' && !{'foundation', 'l10n'}.contains(target)) {
    return 'the foundation knows nothing above it';
  }
  if (target == 'sections' &&
      area == 'sections' &&
      from[1] != to[1] &&
      to.length > 3 &&
      to[2] == 'data') {
    return 'a Section does not read the data of another';
  }
  if (imported == 'app/dependencies.dart' && area != 'main' && area != 'dev') {
    return 'only the start of the app asks for its parts';
  }
  return null;
}
