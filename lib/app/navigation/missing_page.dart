import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// What an address that leads nowhere shows.
class MissingPage extends StatelessWidget {
  const MissingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    return Scaffold(
      body: Stack(
        children: [
          Center(
            child: NamaaEmptyState(
              icon: const NamaaIcon(PhosphorIconsLight.compass),
              title: strings.pageMissing,
              actionLabel: strings.back,
              onAction: () => context.go(NamaaRoutes.home),
            ),
          ),
          const NamaaWindowBar(),
        ],
      ),
    );
  }
}
