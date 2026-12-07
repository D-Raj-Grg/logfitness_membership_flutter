import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

/// Opens a link outside the app (dialer, WhatsApp, Maps, Instagram, the
/// browser). Returns false when nothing could open it.
typedef ExternalLauncher = Future<bool> Function(Uri uri);

Future<bool> _launchExternally(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // A malformed link or a missing handler is a "could not open", not a
    // crash.
    return false;
  }
}

/// Tests override this to capture links instead of opening them.
final externalLauncherProvider = Provider<ExternalLauncher>(
  (ref) => _launchExternally,
);

/// The only schemes the feed may send a guest to: the dialer and the web
/// (which covers WhatsApp, Maps and Instagram links). The feed is remote
/// content, so anything else (`intent:`, `file:`, `javascript:`, a custom app
/// scheme) is refused rather than handed to the OS.
bool isOpenableExternalUri(Uri uri) =>
    uri.scheme == 'tel' || uri.scheme == 'https';

/// Opens [href] (tel:, https:) in its own app; on failure -- including any
/// other scheme -- says so in a snackbar. Never throws.
Future<void> openExternal(
  BuildContext context,
  WidgetRef ref,
  String href,
) async {
  final Uri? uri = Uri.tryParse(href);
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final String failed = AppLocalizations.of(context).welcomeOpenFailed;
  final bool ok =
      uri != null &&
      isOpenableExternalUri(uri) &&
      await ref.read(externalLauncherProvider)(uri);
  if (!ok) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failed)));
  }
}
