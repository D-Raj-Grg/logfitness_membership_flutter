// "Is there a newer build of this app?" from public, anonymous sources only:
// Apple's iTunes Lookup API on iOS, and the GitHub release the Android APK is
// downloaded from. Plain GETs: no token, no cookie, no member data.
//
// The links an update opens are constants here, never taken from a response.
import 'dart:convert';

const String kIosBundleId = 'com.lordofgyms.member';

/// The App Store page (the same link as the gym's `app_ios_url` setting).
const String kIosStoreUrl = 'https://apps.apple.com/app/id6832487768';

const String _repo = 'D-Raj-Grg/logfitness_membership_flutter';

/// The Android asset's name. Every release must keep it, or the stable link
/// below breaks.
const String kAndroidApkName = 'lord-of-gyms.apk';

/// The stable APK link (the same one as the gym's `app_android_url` setting).
const String kAndroidDownloadUrl =
    'https://github.com/$_repo/releases/latest/download/$kAndroidApkName';

const String kAndroidReleaseApiUrl =
    'https://api.github.com/repos/$_repo/releases/latest';

/// One check, connect to last byte.
const Duration kUpdateTimeout = Duration(seconds: 8);

enum UpdatePlatform { ios, android }

/// Fetches [url] and returns the body. Throws on any failure.
typedef UpdateFetcher = Future<String> Function(Uri url);

/// Where "Update" goes.
String updateUrlFor(UpdatePlatform platform) => switch (platform) {
  UpdatePlatform.ios => kIosStoreUrl,
  UpdatePlatform.android => kAndroidDownloadUrl,
};

/// "1.3" or "1.3.0" as numbers; null for anything else.
List<int>? parseVersion(String version) =>
    RegExp(r'^\d{1,6}(\.\d{1,6}){0,3}$').hasMatch(version)
    ? version.split('.').map(int.parse).toList()
    : null;

/// Negative, zero or positive like [Comparable]. Missing parts count as zero,
/// so the App Store's "1.3" equals the installed "1.3.0".
int compareVersions(List<int> a, List<int> b) {
  for (int i = 0; i < a.length || i < b.length; i++) {
    final int x = i < a.length ? a[i] : 0;
    final int y = i < b.length ? b[i] : 0;
    if (x != y) {
      return x.compareTo(y);
    }
  }
  return 0;
}

/// A published version of the app.
class AppRelease {
  const AppRelease(this.version, {this.build});

  final String version;

  /// Android only (from the release tag); the App Store does not publish it.
  final int? build;

  /// "1.4.0" or "1.4.0+9".
  String get id => build == null ? version : '$version+$build';

  /// Strictly newer than the installed [version] / [build]. False whenever
  /// either side cannot be read.
  bool isNewerThan(String installedVersion, String installedBuild) {
    final List<int>? mine = parseVersion(installedVersion);
    final List<int>? theirs = parseVersion(version);
    if (mine == null || theirs == null) {
      return false;
    }
    final int order = compareVersions(theirs, mine);
    if (order != 0) {
      return order > 0;
    }
    final int? myBuild = int.tryParse(installedBuild);
    final int? theirBuild = build;
    return myBuild != null && theirBuild != null && theirBuild > myBuild;
  }
}

/// The version in an iTunes Lookup answer. Null when the storefront has no
/// such app. Throws [FormatException] when the body is not a lookup answer.
AppRelease? parseItunesLookup(String body) {
  final Object? json = jsonDecode(body);
  if (json is! Map<String, Object?> || json['results'] is! List<Object?>) {
    throw const FormatException('not an iTunes lookup answer');
  }
  for (final Object? item in json['results']! as List<Object?>) {
    if (item is Map<String, Object?> && item['bundleId'] == kIosBundleId) {
      final Object? version = item['version'];
      if (version is String && parseVersion(version) != null) {
        return AppRelease(version);
      }
    }
  }
  return null;
}

/// The Android version in GitHub's "latest release" answer. Null unless it is a
/// published `android-<version>-<build>` release that carries the APK. Throws
/// [FormatException] when the body is not JSON.
AppRelease? parseGithubRelease(String body) {
  final Object? json = jsonDecode(body);
  if (json is! Map<String, Object?> ||
      json['draft'] == true ||
      json['prerelease'] == true) {
    return null;
  }
  final Object? tag = json['tag_name'];
  final Object? assets = json['assets'];
  if (tag is! String ||
      assets is! List<Object?> ||
      !assets.any(
        (Object? a) =>
            a is Map<String, Object?> && a['name'] == kAndroidApkName,
      )) {
    return null;
  }
  final RegExpMatch? m = RegExp(
    r'^android-(\d+(?:\.\d+){1,3})-(\d{1,9})$',
  ).firstMatch(tag);
  return m == null ? null : AppRelease(m[1]!, build: int.parse(m[2]!));
}

/// The newest published release for [platform], or null if none can be named.
/// Throws on a network failure or an unreadable answer.
///
/// iOS asks the Nepal storefront first, then Apple's default one if Nepal
/// answers with no result. Apple serves lookups from a CDN that can lag a
/// release by hours; the hourly `t` parameter asks for a fresher copy, and a
/// stale one only delays the notice (an older version is never "newer").
Future<AppRelease?> fetchLatestRelease(
  UpdatePlatform platform,
  UpdateFetcher fetch,
  DateTime now,
) async {
  if (platform == UpdatePlatform.android) {
    return parseGithubRelease(await fetch(Uri.parse(kAndroidReleaseApiUrl)));
  }
  final String hour = '${now.millisecondsSinceEpoch ~/ 3600000}';
  for (final String? country in <String?>['np', null]) {
    final AppRelease? release = parseItunesLookup(
      await fetch(
        Uri.https('itunes.apple.com', '/lookup', <String, String>{
          'bundleId': kIosBundleId,
          'country': ?country,
          't': hour,
        }),
      ),
    );
    if (release != null) {
      return release;
    }
  }
  return null;
}
