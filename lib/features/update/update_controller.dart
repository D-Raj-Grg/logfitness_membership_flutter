import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart'
    show fetchMarketingFeed;
import 'package:logfitness_membership_flutter/data/update/app_release.dart';

/// The store this build updates from; null (no checks at all) in tests and on
/// any other platform.
final updatePlatformProvider = Provider<UpdatePlatform?>((ref) {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return null;
  }
  if (Platform.isIOS) {
    return UpdatePlatform.ios;
  }
  return Platform.isAndroid ? UpdatePlatform.android : null;
});

/// A plain anonymous GET with a hard timeout. Tests override it.
final updateFetcherProvider = Provider<UpdateFetcher>(
  (ref) =>
      (Uri url) => fetchMarketingFeed(url, timeout: kUpdateTimeout),
);

typedef InstalledApp = ({String version, String build});

/// What is installed. Tests override it (no platform channel there).
final installedAppProvider = Provider<Future<InstalledApp> Function()>(
  (ref) => () async {
    final PackageInfo info = await PackageInfo.fromPlatform();
    return (version: info.version, build: info.buildNumber);
  },
);

final updateClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

enum UpdateStatus { unknown, checking, upToDate, available, failed }

class UpdateState {
  const UpdateState(this.status, [this.release]);

  final UpdateStatus status;

  /// The newer release once one has been seen; kept while re-checking and
  /// after a failed re-check.
  final AppRelease? release;
}

class UpdateController extends Notifier<UpdateState> {
  /// Automatic re-checks (app resumed) are no closer together than this.
  static const Duration staleAfter = Duration(hours: 6);

  DateTime? _checkedAt;

  @override
  UpdateState build() => const UpdateState(UpdateStatus.unknown);

  Future<void> checkIfStale() async {
    final DateTime? last = _checkedAt;
    if (last == null ||
        ref.read(updateClockProvider)().difference(last) >= staleAfter) {
      await check();
    }
  }

  /// Never throws: any failure is [UpdateStatus.failed].
  Future<void> check() async {
    final UpdatePlatform? platform = ref.read(updatePlatformProvider);
    if (platform == null || state.status == UpdateStatus.checking) {
      return;
    }
    final DateTime now = ref.read(updateClockProvider)();
    _checkedAt = now;
    final AppRelease? known = state.release;
    state = UpdateState(UpdateStatus.checking, known);
    UpdateState next;
    try {
      final InstalledApp installed = await ref.read(installedAppProvider)();
      final AppRelease? latest = await fetchLatestRelease(
        platform,
        ref.read(updateFetcherProvider),
        now,
      );
      if (latest == null) {
        next = UpdateState(UpdateStatus.failed, known);
      } else if (latest.isNewerThan(installed.version, installed.build)) {
        next = UpdateState(UpdateStatus.available, latest);
      } else {
        next = const UpdateState(UpdateStatus.upToDate);
      }
    } catch (_) {
      next = UpdateState(UpdateStatus.failed, known);
    }
    if (ref.mounted) {
      state = next;
    }
  }
}

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);
