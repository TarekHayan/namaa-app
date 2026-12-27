import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';

/// The names of the icons that move at this moment, once for each.
List<String> movingIcons(WidgetTester tester) => [
  for (final element in find.byType(NamaaActionIcon).evaluate())
    if (((element as dynamic).state as dynamic).moves as bool)
      (element.widget as NamaaActionIcon).icon.name,
];
