import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const String _failed = "Couldn't open that. Please try again.";

/// Pumps a single button that calls [openExternal] with [href].
Future<List<Uri>> _pump(WidgetTester tester, String href) async {
  final List<Uri> launched = <Uri>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        externalLauncherProvider.overrideWithValue((Uri uri) async {
          launched.add(uri);
          return true;
        }),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => openExternal(context, ref, href),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pump();
  return launched;
}

void main() {
  for (final String href in <String>[
    'tel:+9779768608444',
    'https://wa.me/9779768608444',
    'https://www.google.com/maps/search/?api=1&query=Kapur+Complex',
  ]) {
    testWidgets('opens $href', (tester) async {
      final List<Uri> launched = await _pump(tester, href);
      expect(launched, <Uri>[Uri.parse(href)]);
      expect(find.text(_failed), findsNothing);
    });
  }

  // The feed is remote content: only the dialer and https links go out.
  for (final String href in <String>[
    'http://example.com',
    'javascript:alert(1)',
    'intent://scan/#Intent;scheme=zxing;end',
    'file:///etc/passwd',
    'mailto:someone@example.com',
    'sms:+9779768608444',
    'whatsapp://send?phone=9779768608444',
    'wa.me/9779768608444',
    '//wa.me/9779768608444',
    '',
  ]) {
    testWidgets('refuses "$href" and shows the failure snackbar', (
      tester,
    ) async {
      final List<Uri> launched = await _pump(tester, href);
      expect(launched, isEmpty);
      expect(find.text(_failed), findsOneWidget);
    });
  }
}
