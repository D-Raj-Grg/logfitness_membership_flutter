import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/data/update/app_release.dart';
import 'package:logfitness_membership_flutter/features/update/update_controller.dart';
import 'package:logfitness_membership_flutter/features/update/update_prompter.dart';
import 'package:logfitness_membership_flutter/features/update/update_tiles.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _lookup(String version) => jsonEncode(<String, Object>{
  'results': <Object>[
    <String, Object>{'bundleId': kIosBundleId, 'version': version},
  ],
});

class _Harness {
  final List<Uri> launched = <Uri>[];
  int fetches = 0;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  String store = '1.4',
  bool active = true,
  bool offline = false,
  UpdatePlatform? platform = UpdatePlatform.ios,
}) async {
  final _Harness h = _Harness();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        updatePlatformProvider.overrideWithValue(platform),
        installedAppProvider.overrideWithValue(
          () async => (version: '1.3.0', build: '7'),
        ),
        updateFetcherProvider.overrideWithValue((Uri url) async {
          h.fetches++;
          if (offline) {
            throw Exception('offline');
          }
          return _lookup(store);
        }),
        externalLauncherProvider.overrideWithValue((Uri uri) async {
          h.launched.add(uri);
          return true;
        }),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: UpdatePrompter(
          active: active,
          child: const Scaffold(body: UpdateTiles()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return h;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('a newer version is offered; Later dismisses it', (tester) async {
    final _Harness h = await _pump(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.byKey(updateDialogLaterKey));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(h.launched, isEmpty);
    // Profile still says so.
    expect(find.byKey(updateAvailableTileKey), findsOneWidget);
    expect(find.text('Version 1.4'), findsOneWidget);
    expect(find.textContaining('App Updates is on'), findsOneWidget);
  });

  testWidgets('Update opens the App Store page', (tester) async {
    final _Harness h = await _pump(tester);
    await tester.tap(find.byKey(updateDialogUpdateKey));
    await tester.pumpAndSettle();
    expect(h.launched, <Uri>[Uri.parse(kIosStoreUrl)]);
  });

  testWidgets('not shown again the same day', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(updateDialogLaterKey));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());

    await _pump(tester);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('no dialog away from Home', (tester) async {
    await _pump(tester, active: false);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byKey(updateAvailableTileKey), findsOneWidget);
  });

  testWidgets('up to date: no dialog, and a manual check says so', (
    tester,
  ) async {
    final _Harness h = await _pump(tester, store: '1.3');
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.byKey(updateCheckTileKey));
    await tester.pumpAndSettle();
    expect(h.fetches, 2);
    expect(find.text('You have the latest version'), findsOneWidget);
  });

  testWidgets('a failed automatic check shows no dialog', (tester) async {
    await _pump(tester, offline: true);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byKey(updateAvailableTileKey), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('under tests the real platform provider checks nothing', (
    tester,
  ) async {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(updatePlatformProvider), isNull);
  });
}
