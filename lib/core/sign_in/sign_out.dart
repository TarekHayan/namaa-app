import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/widgets/namaa_dialog.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/core/sign_in/logic/sign_out_cubit.dart';
import 'package:namaa/core/sign_in/plant_voyage.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Asks before signing out of [account], with the plant in the question: the
/// one of the page, from [pot], when it has one. Gives true when the account
/// was left, by the question or by another way while it was open.
Future<bool> askToSignOut(
  BuildContext context,
  OpenAccount account, {
  PottedPlantController? pot,
}) async {
  // One question at a time.
  if (PlantVoyage.underway.value != null) return false;
  final navigator = Navigator.of(context, rootNavigator: true);
  // Outlives the page, which signing out takes away.
  final app = navigator.context;
  final strings = NamaaStrings.of(context);
  final mobile = NamaaDevice.isMobile(context);
  final still = MediaQuery.disableAnimationsOf(context);
  final accounts = context.read<AccountCubit>();
  final cubit = SignOutCubit(account.sync, accounts);
  bool isOpen(AccountState state) => switch (state) {
    AccountHere(account: final open) => identical(open, account),
    AccountOpening() || AccountFailed() || SignedOut() => false,
  };
  final voyage = PlantVoyage.begin(pot);
  late final OverlayEntry layer;
  layer = OverlayEntry(
    builder: (context) => PlantVoyageLayer(
      voyage: voyage,
      onOver: () => layer
        ..remove()
        ..dispose(),
    ),
  );
  navigator.overlay!.insert(layer);

  NamaaDialogNow now(SignOutState state) => NamaaDialogNow(
    // The words of the opening: the voice turns neutral as the account closes,
    // while the question still fades.
    description: _Line(state, strings),
    room: state.line == SignOutLine.allHere
        ? null
        : mobile
        ? NamaaMobile.dialogLines
        : NamaaDesktop.dialogLines,
    busy: state.phase != SignOutPhase.asking,
    locked:
        state.phase != SignOutPhase.asking &&
        state.phase != SignOutPhase.saving,
    done: state.phase == SignOutPhase.gone,
  );
  final shown = ValueNotifier(now(cubit.state));
  var hovered = false;
  void drowse() {
    voyage.sleep = switch (cubit.state.phase) {
      SignOutPhase.leaving || SignOutPhase.gone => 1,
      SignOutPhase.asking when hovered => 0.3,
      _ => 0,
    };
  }

  var before = cubit.state;
  final changes = cubit.stream.listen((state) {
    if (!app.mounted) return;
    if (state.returns != before.returns) {
      NamaaHaptics.error(app);
      voyage.motion.push(1, 1);
    }
    if (state.drops != before.drops) voyage.motion.pour();
    if (state.phase == SignOutPhase.saved &&
        before.phase != SignOutPhase.saved) {
      NamaaHaptics.success(app);
    }
    before = state;
    drowse();
    if (state.phase == SignOutPhase.gone) {
      // It has fallen asleep.
      NamaaHaptics.light(app);
      voyage.depart();
    }
    shown.value = now(state);
  });

  // The account can close by another way, as when the server ends the session.
  var taken = false;
  void take() {
    if (taken || cubit.state.phase == SignOutPhase.gone) return;
    taken = true;
    // Stops the saving and the second signing out.
    unawaited(cubit.close());
    voyage
      ..sleep = 1
      ..depart();
    final shownNow = shown.value;
    shown.value = NamaaDialogNow(
      description: shownNow.description,
      room: shownNow.room,
      busy: shownNow.busy,
      dropped: true,
    );
  }

  final leaves = accounts.stream.listen((state) {
    if (!isOpen(state)) take();
  });

  NamaaHaptics.light(context);
  await showNamaaDialog(
    context,
    title: strings.signOutTitle,
    picture: _Room(voyage),
    confirmLabel: strings.signOutButton,
    cancelLabel: strings.signOutStay,
    busyLabel: strings.signOutBusy,
    style: mobile
        ? const NamaaStyle()
        : const NamaaStyle(
            width: NamaaDesktop.dialogWide,
            iconSize: NamaaDesktop.dialogWideIcon,
          ),
    now: shown,
    onPress: () {
      if (!taken) cubit.confirm(still: still);
    },
    onConfirmHover: (over) {
      hovered = over;
      drowse();
    },
    messageKey: const Key('sign_out_message'),
    descriptionKey: const Key('sign_out_line'),
    confirmKey: const Key('sign_out_yes'),
    cancelKey: const Key('sign_out_stay'),
  );
  // The page under the question may have taken it away as the account closed.
  if (!isOpen(accounts.state)) take();
  final left = taken || cubit.state.phase == SignOutPhase.gone;
  unawaited(leaves.cancel());
  if (left) {
    voyage.depart();
  } else {
    voyage.stay();
  }
  unawaited(changes.cancel());
  unawaited(cubit.close());
  return left;
}

/// What the question says now.
class _Line extends StatelessWidget {
  const _Line(this.state, this.strings);

  final SignOutState state;
  final NamaaStrings strings;

  @override
  Widget build(BuildContext context) {
    final count = state.count;
    if (state.line == SignOutLine.allSaved) {
      return Text.rich(
        TextSpan(
          children: [
            const WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: EdgeInsetsDirectional.only(end: 6),
                child: NamaaIcon(
                  PhosphorIconsLight.check,
                  size: NamaaIconSize.sm,
                ),
              ),
            ),
            TextSpan(text: strings.signOutAllSaved),
          ],
        ),
        style: TextStyle(color: NamaaColors.of(context).success),
      );
    }
    return Text(switch (state.line) {
      SignOutLine.allHere => strings.signOutSaved,
      SignOutLine.savesFirst => strings.signOutSavesFirst(count),
      SignOutLine.saving => strings.signOutSaving(count),
      SignOutLine.savingOnly => strings.signOutSavingOnly,
      SignOutLine.offline => strings.signOutOffline(count),
      SignOutLine.allSaved => '',
    });
  }
}

/// The room of the plant in the question. The plant is drawn over it.
class _Room extends StatefulWidget {
  const _Room(this.voyage);

  final PlantVoyage voyage;

  @override
  State<_Room> createState() => _RoomState();
}

class _RoomState extends State<_Room> {
  final _key = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final message = ModalRoute.of(context)?.animation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.voyage.seat(_key, message);
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox.expand(key: _key);
}
