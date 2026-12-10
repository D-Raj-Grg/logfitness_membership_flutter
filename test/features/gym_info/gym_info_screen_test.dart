import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/app/theme.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:logfitness_membership_flutter/features/gym_info/gym_info_screen.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/features/welcome/language_toggle.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/plans_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/reviews_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_clock.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_screen.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

final MarketingContent _content = parseMarketingContent(
  jsonDecode(File(kMarketingBundledAsset).readAsStringSync()),
)!;

/// Sunday 2026-12-06 10:00 in Kathmandu.
final DateTime _sundayMorning = DateTime.utc(2026, 12, 6, 4, 15);

Future<List<Uri>> _pump(
  WidgetTester tester, {
  bool? showPrices,
  Locale locale = const Locale('en'),
  Size size = const Size(400, 6000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final List<Uri> launched = <Uri>[];

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        marketingContentProvider.overrideWith(
          (ref) => Stream<MarketingContent>.value(_content),
        ),
        welcomeClockProvider.overrideWithValue(() => _sundayMorning),
        externalLauncherProvider.overrideWithValue((Uri uri) async {
          launched.add(uri);
          return true;
        }),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: showPrices == null
            ? const GymInfoScreen()
            : GymInfoScreen(showPrices: showPrices),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return launched;
}

void _expectNothingForVisitors() {
  expect(find.byKey(welcomeLogInKey), findsNothing);
  expect(find.byKey(welcomeBookVisitKey), findsNothing);
  expect(find.byKey(welcomeBookedBannerKey), findsNothing);
  expect(find.text('Sign in'), findsNothing);
  expect(find.text('Book a visit'), findsNothing);
  expect(find.byType(LanguageToggle), findsNothing);
  expect(find.byType(ReviewsSection), findsNothing);
  expect(find.text(_content.gym.tagline.en), findsNothing);
  for (final MarketingFee fee in _content.pricing.fees) {
    expect(find.text(fee.label.en), findsNothing);
  }
}

void main() {
  testWidgets('shows hours, contact, programs and address; nothing for '
      'visitors and no prices', (tester) async {
    await _pump(tester);

    expect(find.text('Gym info'), findsOneWidget);
    expect(find.text(_content.gym.hours.display.en), findsOneWidget);
    expect(find.text('Saturday closed'), findsOneWidget);
    expect(find.byKey(gymInfoCallKey), findsOneWidget);
    expect(find.byKey(gymInfoWhatsAppKey), findsOneWidget);
    expect(find.byKey(gymInfoDirectionsKey), findsOneWidget);
    expect(find.text(_content.programs.first.name.en), findsOneWidget);
    expect(find.text(_content.shop.first.name.en), findsOneWidget);
    expect(find.text(_content.gym.address.en), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.byType(PlansSection), findsNothing);
    expect(find.textContaining('Rs '), findsNothing);
    _expectNothingForVisitors();
  });

  testWidgets('with prices switched on: plans and training, still no joining '
      'fees', (tester) async {
    await _pump(tester, showPrices: true);

    expect(find.byType(PlansSection), findsOneWidget);
    expect(find.text(_content.pricing.training.first.name.en), findsOneWidget);
    _expectNothingForVisitors();
  });

  testWidgets('Call, WhatsApp and Directions open outside the app', (
    tester,
  ) async {
    final List<Uri> launched = await _pump(tester);
    await tester.tap(find.byKey(gymInfoCallKey));
    await tester.tap(find.byKey(gymInfoWhatsAppKey));
    await tester.tap(find.byKey(gymInfoDirectionsKey));
    await tester.pump();

    expect(launched, <Uri>[
      Uri.parse('tel:${_content.gym.phoneE164}'),
      Uri.parse(_content.gym.whatsappHref),
      Uri.parse(_content.gym.mapsHref),
    ]);
  });

  testWidgets('Nepali on a narrow phone lays out without overflow', (
    tester,
  ) async {
    await _pump(
      tester,
      locale: const Locale('ne'),
      size: const Size(320, 6000),
    );
    expect(find.text('जिमको जानकारी'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
