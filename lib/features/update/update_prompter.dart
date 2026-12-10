import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/data/update/app_release.dart';
import 'package:logfitness_membership_flutter/data/update/update_prompt_store.dart';
import 'package:logfitness_membership_flutter/features/update/update_controller.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key updateDialogUpdateKey = Key('update-dialog-update');
const Key updateDialogLaterKey = Key('update-dialog-later');

/// Looks for a newer version and offers it in a dismissible dialog, only while
/// [active] (the member is on Home with nothing over it), so it can never get
/// in the way of signing in or checking in. Looks again when the app is
/// resumed after a while.
class UpdatePrompter extends ConsumerStatefulWidget {
  const UpdatePrompter({required this.active, required this.child, super.key});

  final bool active;
  final Widget child;

  @override
  ConsumerState<UpdatePrompter> createState() => _UpdatePrompterState();
}

class _UpdatePrompterState extends ConsumerState<UpdatePrompter> {
  late final AppLifecycleListener _lifecycle;
  bool _asking = false;
  bool _onTop = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    // Providers may not change while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (mounted) {
      unawaited(ref.read(updateControllerProvider.notifier).checkIfStale());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  bool get _canShow => mounted && widget.active && _onTop;

  Future<void> _offer(AppRelease release) async {
    if (_asking || !_canShow) {
      return;
    }
    _asking = true;
    try {
      final DateTime now = ref.read(updateClockProvider)();
      if (!await claimUpdatePrompt(release.id, now) ||
          !_canShow ||
          !mounted) {
        return;
      }
      final UpdatePlatform? platform = ref.read(updatePlatformProvider);
      if (platform == null) {
        return;
      }
      final AppLocalizations l10n = AppLocalizations.of(context);
      final bool? update = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialog) => AlertDialog(
          title: Text(l10n.updateAvailableTitle),
          content: Text(
            platform == UpdatePlatform.android
                ? l10n.updateDialogBodyAndroid(release.version)
                : l10n.updateDialogBody(release.version),
          ),
          actions: <Widget>[
            TextButton(
              key: updateDialogLaterKey,
              onPressed: () => Navigator.of(dialog).pop(false),
              child: Text(l10n.updateLater),
            ),
            FilledButton(
              key: updateDialogUpdateKey,
              onPressed: () => Navigator.of(dialog).pop(true),
              child: Text(l10n.updateNow),
            ),
          ],
        ),
      );
      if (update == true && mounted) {
        await openExternal(context, ref, updateUrlFor(platform));
      }
    } finally {
      _asking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Registers a rebuild for when a screen pushed over this one is popped.
    _onTop = ModalRoute.isCurrentOf(context) ?? true;
    final UpdateState update = ref.watch(updateControllerProvider);
    final AppRelease? release = update.release;
    if (update.status == UpdateStatus.available &&
        release != null &&
        widget.active &&
        _onTop) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _offer(release));
    }
    return widget.child;
  }
}
