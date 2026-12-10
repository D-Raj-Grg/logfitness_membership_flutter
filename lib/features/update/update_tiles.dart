import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/data/update/app_release.dart';
import 'package:logfitness_membership_flutter/features/update/update_controller.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key updateAvailableTileKey = Key('update-available-tile');
const Key updateCheckTileKey = Key('update-check-tile');

/// The update rows under "App version" on Profile: "Update available" when
/// there is one, "Check for updates", and on iPhone how to have updates
/// installed automatically. Nothing where updates cannot be checked.
class UpdateTiles extends ConsumerWidget {
  const UpdateTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UpdatePlatform? platform = ref.watch(updatePlatformProvider);
    if (platform == null) {
      return const SizedBox.shrink();
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final UpdateState update = ref.watch(updateControllerProvider);
    final AppRelease? release = update.release;
    final bool checking = update.status == UpdateStatus.checking;
    final String? result = switch (update.status) {
      UpdateStatus.checking => l10n.updateChecking,
      UpdateStatus.upToDate => l10n.updateUpToDate,
      UpdateStatus.failed => l10n.updateCheckFailed,
      UpdateStatus.unknown || UpdateStatus.available => null,
    };
    final Widget divider = Divider(
      height: 1,
      color: theme.colorScheme.outlineVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (release != null) ...<Widget>[
          divider,
          ListTile(
            key: updateAvailableTileKey,
            leading: const Icon(Icons.system_update_outlined),
            title: Text(
              l10n.updateAvailableTitle,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(l10n.updateVersionLine(release.version)),
            trailing: Text(l10n.updateNow, style: theme.textTheme.labelLarge),
            onTap: () => openExternal(context, ref, updateUrlFor(platform)),
          ),
        ],
        divider,
        ListTile(
          key: updateCheckTileKey,
          leading: const Icon(Icons.refresh),
          title: Text(l10n.updateCheck),
          subtitle: result == null ? null : Text(result),
          onTap: checking
              ? null
              : () => ref.read(updateControllerProvider.notifier).check(),
        ),
        if (platform == UpdatePlatform.ios)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Brand.spaceMd,
              0,
              Brand.spaceMd,
              Brand.spaceMd,
            ),
            child: Text(
              l10n.updateIosAutoHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
