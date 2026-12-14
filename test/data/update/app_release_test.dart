import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/data/update/app_release.dart';

String lookup(String version, {String bundleId = kIosBundleId}) =>
    jsonEncode(<String, Object>{
      'resultCount': 1,
      'results': <Object>[
        <String, Object>{'bundleId': bundleId, 'version': version},
      ],
    });

const String emptyLookup = '{"resultCount":0,"results":[]}';

String release(
  String tag, {
  bool draft = false,
  bool prerelease = false,
  String asset = kAndroidApkName,
}) => jsonEncode(<String, Object>{
  'tag_name': tag,
  'draft': draft,
  'prerelease': prerelease,
  'assets': <Object>[
    <String, Object>{'name': asset},
  ],
});

void main() {
  group('version comparison', () {
    bool newer(String store, String installed) =>
        AppRelease(store).isNewerThan(installed, '7');

    test('compares part by part as numbers', () {
      expect(newer('1.4', '1.3.0'), isTrue);
      expect(newer('1.10.0', '1.9.0'), isTrue);
      expect(newer('2.0', '1.9.9'), isTrue);
      expect(newer('1.3.1', '1.3'), isTrue);
    });

    test('"1.3" is the same as "1.3.0"; older is not newer', () {
      expect(newer('1.3', '1.3.0'), isFalse);
      expect(newer('1.3.0', '1.3'), isFalse);
      expect(newer('1.2', '1.3.0'), isFalse);
    });

    test('the build number breaks a tie, only when both are known', () {
      const AppRelease r = AppRelease('1.3.0', build: 8);
      expect(r.isNewerThan('1.3.0', '7'), isTrue);
      expect(r.isNewerThan('1.3.0', '8'), isFalse);
      expect(r.isNewerThan('1.3.0', ''), isFalse);
      expect(r.isNewerThan('1.4.0', '1'), isFalse);
    });

    test('anything unreadable is never an update', () {
      expect(parseVersion('1.4-beta'), isNull);
      expect(newer('abc', '1.3.0'), isFalse);
      expect(newer('1.4', ''), isFalse);
    });
  });

  group('iTunes lookup', () {
    test('reads the version of this app', () {
      expect(parseItunesLookup(lookup('1.3'))!.version, '1.3');
    });

    test('no result, another app or an odd version is null', () {
      expect(parseItunesLookup(emptyLookup), isNull);
      expect(parseItunesLookup(lookup('9.0', bundleId: 'com.other')), isNull);
      expect(parseItunesLookup(lookup('soon')), isNull);
    });

    test('a page that is not a lookup answer throws', () {
      expect(() => parseItunesLookup('<html>'), throwsFormatException);
      expect(() => parseItunesLookup('{}'), throwsFormatException);
    });
  });

  group('GitHub release', () {
    test('reads version and build from the tag', () {
      final AppRelease r = parseGithubRelease(release('android-1.4.0-9'))!;
      expect(r.version, '1.4.0');
      expect(r.build, 9);
      expect(r.id, '1.4.0+9');
    });

    test('ignores drafts, prereleases, other tags and a missing APK', () {
      expect(parseGithubRelease(release('ios-1.4.0-9')), isNull);
      expect(parseGithubRelease(release('v1.4.0')), isNull);
      expect(
        parseGithubRelease(release('android-1.4.0-9', draft: true)),
        isNull,
      );
      expect(
        parseGithubRelease(release('android-1.4.0-9', prerelease: true)),
        isNull,
      );
      expect(
        parseGithubRelease(release('android-1.4.0-9', asset: 'other.apk')),
        isNull,
      );
      expect(parseGithubRelease('{"message":"Not Found"}'), isNull);
    });
  });

  group('fetch', () {
    final DateTime now = DateTime.utc(2026, 12, 11);

    test('iOS asks Nepal first and stops when it answers', () async {
      final List<Uri> asked = <Uri>[];
      final AppRelease? r = await fetchLatestRelease(UpdatePlatform.ios, (
        Uri url,
      ) async {
        asked.add(url);
        return lookup('1.4');
      }, now);
      expect(r!.version, '1.4');
      expect(asked, hasLength(1));
      expect(asked.single.host, 'itunes.apple.com');
      expect(asked.single.queryParameters['country'], 'np');
      expect(
        asked.single.queryParameters.keys,
        unorderedEquals(<String>['bundleId', 'country', 't']),
      );
    });

    test('iOS falls back to the default storefront', () async {
      final List<Uri> asked = <Uri>[];
      final AppRelease? r = await fetchLatestRelease(UpdatePlatform.ios, (
        Uri url,
      ) async {
        asked.add(url);
        return url.queryParameters.containsKey('country')
            ? emptyLookup
            : lookup('1.4');
      }, now);
      expect(r!.version, '1.4');
      expect(asked, hasLength(2));
    });

    test('empty everywhere is null; a network failure throws', () async {
      expect(
        await fetchLatestRelease(
          UpdatePlatform.ios,
          (Uri _) async => emptyLookup,
          now,
        ),
        isNull,
      );
      expect(
        () => fetchLatestRelease(
          UpdatePlatform.android,
          (Uri _) async => throw const SocketException('offline'),
          now,
        ),
        throwsA(isA<SocketException>()),
      );
    });
  });
}
