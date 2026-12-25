import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_calendar.dart';
import 'package:namaa/app/widgets/namaa_card.dart';
import 'package:namaa/app/widgets/namaa_command_menu.dart';
import 'package:namaa/app/widgets/namaa_date_field.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_place.dart';
import 'package:namaa/app/widgets/namaa_progress.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/app/widgets/namaa_search_field.dart';
import 'package:namaa/app/widgets/namaa_select.dart';
import 'package:namaa/app/widgets/namaa_tabs.dart';
import 'package:namaa/app/widgets/namaa_tag.dart';
import 'package:namaa/app/widgets/namaa_time_field.dart';
import 'package:namaa/app/widgets/namaa_toggle.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

const _icon = NamaaIcon(PhosphorIconsLight.bell);
void _none() {}

Widget _column(List<Widget> children) => Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  spacing: 12,
  children: children,
);

/// Every shared component that stands in a page, with its states, so a test can
/// look at all of them at once.
final Map<String, Widget Function(NamaaStyle s)> catalogue = {
  for (final kind in NamaaButtonKind.values)
    'button ${kind.name}': (s) => _column([
      NamaaButton(label: 'Save', kind: kind, onPressed: _none, style: s),
      NamaaButton(
        label: 'Small',
        kind: kind,
        small: true,
        icon: _icon,
        onPressed: _none,
        style: s,
      ),
      NamaaButton(
        label: 'Work',
        kind: kind,
        work: NamaaWork.save,
        status: NamaaButtonStatus.done,
        onPressed: _none,
        style: s,
      ),
      NamaaButton(label: 'Off', kind: kind, onPressed: null, style: s),
    ]),
  for (final kind in NamaaButtonKind.values)
    'icon button ${kind.name}': (s) => _column([
      NamaaIconButton(
        icon: _icon,
        label: 'Bell',
        kind: kind,
        onPressed: _none,
        style: s,
      ),
      NamaaIconButton(
        icon: _icon,
        label: 'Small',
        kind: kind,
        small: true,
        onPressed: null,
        style: s,
      ),
    ]),
  'card': (s) => _column([
    NamaaCard(title: 'Card', description: 'About it', onTap: _none, style: s),
    NamaaCard(
      title: 'Chosen',
      description: 'About it',
      selected: true,
      onTap: _none,
      style: s,
    ),
    NamaaCard(title: 'Not chosen', selected: false, onTap: _none, style: s),
    NamaaCard(title: 'Problem', error: 'Try again', style: s),
    NamaaCard(title: 'Off', enabled: false, style: s),
  ]),
  'row': (s) => NamaaRowGroup(
    title: 'Group',
    children: [
      NamaaRow(
        title: 'Leads',
        description: 'About it',
        icon: _icon,
        onTap: _none,
        style: s,
      ),
      NamaaRow(title: 'Value', value: 'Words', style: s),
      NamaaRow(title: 'Chosen', selected: true, onTap: _none, style: s),
      NamaaRow(title: 'Switch', toggled: true, onToggled: (_) {}, style: s),
      NamaaRow(
        title: 'Task',
        warning: 'Late',
        description: ' today',
        done: false,
        onDone: (_) {},
        marks: const [PhosphorIconsLight.bell],
        style: s,
      ),
      NamaaRow(title: 'Done', done: true, onDone: (_) {}, style: s),
      NamaaRow(title: 'Open', current: true, onTap: _none, style: s),
      NamaaRow(title: 'Problem', error: 'Try again', style: s),
      NamaaRow(title: 'Off', icon: _icon, enabled: false, style: s),
    ],
  ),
  for (final kind in NamaaToggleKind.values)
    'toggle ${kind.name}': (s) => _column([
      for (final value in [true, false]) ...[
        NamaaToggle(
          kind: kind,
          label: 'Words',
          description: 'About it',
          value: value,
          onChanged: (_) {},
          style: s,
        ),
        NamaaToggle(
          kind: kind,
          label: 'Off',
          icon: _icon,
          value: value,
          onChanged: null,
          style: s,
        ),
      ],
    ]),
  'radio group': (s) => NamaaRadioGroup(
    options: const [
      NamaaRadioOption(value: 1, label: 'One', description: 'About it'),
      NamaaRadioOption(value: 2, label: 'Two'),
      NamaaRadioOption(value: 3, label: 'Three', enabled: false),
    ],
    value: 1,
    onChanged: (_) {},
    style: s,
  ),
  'tabs': (s) => NamaaTabs(
    tabs: const [
      NamaaTab('One', count: 2),
      NamaaTab('Two', count: 5),
      NamaaTab('Three', enabled: false),
    ],
    selected: 0,
    onChanged: (_) {},
    style: s,
  ),
  'tag': (s) => NamaaTags(
    children: [
      NamaaTag('Plain', style: s),
      NamaaTag('Chosen', selected: true, style: s),
      for (final tone in NamaaTone.values)
        NamaaTag(tone.name, icon: _icon, tone: tone, style: s),
    ],
  ),
  'badge': (s) => _column([
    NamaaBadge(count: 7, style: s, child: _icon),
    NamaaBadge(count: 7, dot: true, style: s, child: _icon),
    NamaaCount(120, style: s),
  ]),
  'progress bar': (s) => _column([
    NamaaProgressBar(value: 0.4, style: s),
    NamaaProgressBar(value: 0.8, thin: true, style: s),
  ]),
  'progress ring': (s) => _column([
    NamaaProgressRing(value: 0.4, style: s),
    NamaaProgressRing(value: 0.4, small: true, style: s),
    NamaaProgressRing(value: 1, small: true, style: s),
  ]),
  'progress line': (s) => _column([
    NamaaProgressLine(label: 'Water', value: 0.4, style: s),
    NamaaProgressLine(label: 'Done', value: 1, style: s),
    NamaaProgressLine(label: 'Stopped', value: 0.4, stopped: true, style: s),
  ]),
  'field': (s) => _column([
    NamaaField(label: 'Empty', placeholder: 'Write', help: 'Help', style: s),
    NamaaField(
      label: 'Full',
      controller: TextEditingController(text: 'Words'),
      icon: _icon,
      unit: 'EGP',
      optional: true,
      style: s,
    ),
    NamaaField(label: 'Problem', error: 'Try again', style: s),
    NamaaField(label: 'Off', placeholder: 'Write', enabled: false, style: s),
  ]),
  'search': (s) =>
      NamaaSearchField(hint: 'Search', onChanged: (_) {}, style: s),
  'select': (s) => _column([
    NamaaSelect(
      label: 'One',
      options: options,
      value: 1,
      icon: _icon,
      onChanged: (_) {},
      style: s,
    ),
    NamaaSelect<int>(
      label: 'Empty',
      placeholder: 'Choose',
      options: options,
      value: null,
      onChanged: (_) {},
      style: s,
    ),
    NamaaMultiSelect(
      label: 'Many',
      options: options,
      values: const {1, 2, 3},
      onChanged: (_) {},
      style: s,
    ),
    NamaaSelect(
      label: 'Off',
      options: options,
      value: 1,
      onChanged: null,
      style: s,
    ),
  ]),
  'date and time': (s) => _column([
    NamaaDateField(
      label: 'Day',
      value: DateTime(2026, 12, 25),
      today: DateTime(2026, 12, 25),
      onChanged: (_) {},
      style: s,
    ),
    NamaaTimeField(
      label: 'Hour',
      value: const TimeOfDay(hour: 16, minute: 5),
      onChanged: (_) {},
      style: s,
    ),
  ]),
  'calendar': (s) => NamaaCalendar(
    selected: DateTime(2026, 12, 20),
    today: DateTime(2026, 12, 25),
    allowPast: false,
    onPick: (_) {},
    style: s,
  ),
  'empty state': (s) => NamaaEmptyState(
    icon: _icon,
    title: 'Nothing yet',
    description: 'What you add shows here',
    actionLabel: 'Add',
    onAction: _none,
    style: s,
  ),
  'error state': (s) => NamaaErrorState(
    title: 'Not loaded',
    description: 'Look at the network',
    onRetry: _none,
    style: s,
  ),
  'more button': (s) => NamaaMoreButton(commands: commands, style: s),
};

const options = [
  NamaaOption(value: 1, label: 'One', motion: NamaaActionIcons.sun),
  NamaaOption(value: 2, label: 'Two', icon: PhosphorIconsLight.bell),
  NamaaOption(value: 3, label: 'Three', note: 'Note'),
  NamaaOption(value: 4, label: 'Four', enabled: false),
];

const commands = [
  NamaaCommand(label: 'Edit', motion: NamaaActionIcons.pencil, onRun: _none),
  NamaaCommand(label: 'Off', icon: PhosphorIconsLight.bell, onRun: null),
  NamaaCommand(
    label: 'Delete',
    motion: NamaaActionIcons.trash,
    onRun: _none,
    deletes: true,
  ),
];

final groups = [
  const NamaaPlaceGroup(
    title: 'Life',
    places: [
      NamaaPlace(
        id: 0,
        label: 'Today',
        icon: PhosphorIconsLight.sun,
        activeIcon: PhosphorIconsFill.sun,
      ),
      NamaaPlace(
        id: 1,
        label: 'Tasks',
        icon: PhosphorIconsLight.bell,
        activeIcon: PhosphorIconsFill.bell,
        badge: 3,
      ),
    ],
  ),
  NamaaPlaceGroup(
    title: 'More',
    places: [
      for (final (i, label) in [(2, 'Money'), (3, 'Body'), (4, 'Prayer')])
        NamaaPlace(
          id: i,
          label: label,
          icon: PhosphorIconsLight.star,
          activeIcon: PhosphorIconsFill.star,
        ),
    ],
  ),
];

const adds = [
  NamaaAddAction(label: 'Task', icon: PhosphorIconsLight.bell, onAdd: _none),
  NamaaAddAction(label: 'Money', icon: PhosphorIconsLight.star, onAdd: _none),
  NamaaAddAction(label: 'Note', icon: PhosphorIconsLight.sun, onAdd: _none),
];
