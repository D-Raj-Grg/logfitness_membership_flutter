import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';

/// The bundled snapshot, decoded fresh so a test may mutate it freely.
Map<String, dynamic> bundledFeed() =>
    jsonDecode(File(kMarketingBundledAsset).readAsStringSync())
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('bundled snapshot', () {
    test('is registered as an asset and parses', () async {
      final String raw = await rootBundle.loadString(kMarketingBundledAsset);
      final MarketingContent? content = parseMarketingContent(jsonDecode(raw));
      expect(content, isNotNull);
    });

    test('has the four membership tiers and two PT packages', () {
      final MarketingContent content = parseMarketingContent(bundledFeed())!;
      expect(content.pricing.tiers.map((MarketingTier t) => t.id), <String>[
        'gym',
        'gym-cardio',
        'dance',
        'dance-gym',
      ]);
      expect(content.pricing.training.map((MarketingTier t) => t.id), <String>[
        'dedicated',
        'elite',
      ]);
      expect(content.pricing.allTiers, hasLength(6));
    });

    test('Gym + Cardio, 3 months is stored in integer paisa', () {
      final MarketingContent content = parseMarketingContent(bundledFeed())!;
      final MarketingTier gymCardio = content.pricing.tiers.firstWhere(
        (MarketingTier t) => t.id == 'gym-cardio',
      );
      final MarketingPlan plan = gymCardio.planForMonths(3)!;
      expect(plan.totalPaisa, 792000);
      expect(plan.originalPaisa, 900000);
      expect(plan.perMonthPaisa, 264000);
      expect(plan.save!.en, '12% off');
      expect(plan.best, isFalse);
      expect(gymCardio.planForMonths(12)!.best, isTrue);
      expect(gymCardio.planForMonths(1)!.originalPaisa, isNull);
      expect(gymCardio.planForMonths(1)!.save, isNull);
      expect(gymCardio.planForMonths(2), isNull);
    });

    test(
      'tier names are bilingual and carry ids for the interest dropdown',
      () {
        final MarketingContent content = parseMarketingContent(bundledFeed())!;
        final MarketingTier dance = content.pricing.tiers.firstWhere(
          (MarketingTier t) => t.id == 'dance',
        );
        expect(dance.name.en, 'Dance / Zumba');
        expect(dance.name.of('ne'), isNot(dance.name.en));
        expect(dance.name.of('ne'), isNotEmpty);
      },
    );

    test('fees are in paisa', () {
      final MarketingContent content = parseMarketingContent(bundledFeed())!;
      expect(content.pricing.fees.map((MarketingFee f) => f.amountPaisa), <int>[
        50000,
        20000,
      ]);
      expect(content.pricing.fees.first.label.en, 'Admission fee');
    });

    test('hours: Sunday to Friday, 05:00 to 21:15, Saturday closed', () {
      final MarketingHours hours = parseMarketingContent(
        bundledFeed(),
      )!.gym.hours;
      expect(hours.days, <int>[0, 1, 2, 3, 4, 5]);
      expect(hours.opens, '05:00');
      expect(hours.closes, '21:15');
      expect(hours.opensMinute, 5 * 60);
      expect(hours.closesMinute, 21 * 60 + 15);
      expect(hours.closedDisplay.en, 'Saturday closed');
    });

    test('contact links, programs, shop and reviews come through', () {
      final MarketingContent content = parseMarketingContent(bundledFeed())!;
      expect(content.gym.phoneE164, startsWith('+977'));
      expect(content.gym.whatsappHref, startsWith('https://wa.me/'));
      expect(content.gym.mapsHref, startsWith('https://'));
      expect(content.programs.map((MarketingProgram p) => p.id), <String>[
        'strength',
        'cardio',
        'zumba',
        'dance',
      ]);
      expect(content.shop, isNotEmpty);
      expect(content.reviews, isNotEmpty);
      expect(content.reviews.first.rating, inInclusiveRange(1, 5));
      expect(content.images, isEmpty);
      expect(content.pricing.footnote.en, 'All prices in NPR');
    });

    test('every Nepali string is present and distinct from the English', () {
      final MarketingContent content = parseMarketingContent(bundledFeed())!;
      for (final MarketingTier t in content.pricing.allTiers) {
        expect(t.name.ne, isNotEmpty);
        expect(t.summary.ne, isNotEmpty);
        for (final MarketingPlan p in t.plans) {
          expect(p.term.ne, isNotEmpty);
        }
      }
      expect(content.gym.address.ne, isNot(content.gym.address.en));
    });
  });

  group('Bilingual', () {
    const Bilingual b = Bilingual(en: 'Gym', ne: 'जिम');

    test('of picks the language, English is the fallback', () {
      expect(b.of('en'), 'Gym');
      expect(b.of('ne'), 'जिम');
      expect(b.of('fr'), 'Gym');
    });

    test('a blank Nepali string falls back to English', () {
      expect(const Bilingual(en: 'Gym', ne: '  ').of('ne'), 'Gym');
    });
  });

  group('parseMarketingContent rejects what it cannot trust', () {
    test('a newer schemaVersion is null', () {
      final Map<String, dynamic> feed = bundledFeed()..['schemaVersion'] = 2;
      expect(parseMarketingContent(feed), isNull);
    });

    test('a newer schemaVersion is null even when the rest is unreadable', () {
      expect(
        parseMarketingContent(<String, dynamic>{'schemaVersion': 2}),
        isNull,
      );
    });

    test('a missing or non-integer schemaVersion is null', () {
      expect(
        parseMarketingContent(bundledFeed()..remove('schemaVersion')),
        isNull,
      );
      expect(
        parseMarketingContent(bundledFeed()..['schemaVersion'] = '1'),
        isNull,
      );
    });

    test('not an object is null', () {
      expect(parseMarketingContent(null), isNull);
      expect(parseMarketingContent('nope'), isNull);
      expect(parseMarketingContent(<Object?>[1, 2]), isNull);
      expect(parseMarketingContent(42), isNull);
    });

    test('an empty object is null', () {
      expect(parseMarketingContent(<String, dynamic>{}), isNull);
      expect(
        parseMarketingContent(<String, dynamic>{'schemaVersion': 1}),
        isNull,
      );
    });

    test('a missing Nepali half is null', () {
      final Map<String, dynamic> feed = bundledFeed();
      final Map<String, dynamic> gym = feed['gym'] as Map<String, dynamic>;
      (gym['tagline'] as Map<String, dynamic>).remove('ne');
      expect(parseMarketingContent(feed), isNull);
    });

    test('a bilingual field that is a bare string is null', () {
      final Map<String, dynamic> feed = bundledFeed();
      (feed['gym'] as Map<String, dynamic>)['address'] = 'Kapur Complex';
      expect(parseMarketingContent(feed), isNull);
    });

    test('a price that is not a number is null', () {
      final Map<String, dynamic> feed = bundledFeed();
      final List<dynamic> tiers =
          (feed['pricing'] as Map<String, dynamic>)['tiers'] as List<dynamic>;
      final Map<String, dynamic> plan =
          ((tiers.first as Map<String, dynamic>)['plans'] as List<dynamic>)
                  .first
              as Map<String, dynamic>;
      plan['total'] = 'Rs 3000';
      expect(parseMarketingContent(feed), isNull);
    });

    test('a negative price is null', () {
      final Map<String, dynamic> feed = bundledFeed();
      final List<dynamic> fees =
          (feed['pricing'] as Map<String, dynamic>)['fees'] as List<dynamic>;
      (fees.first as Map<String, dynamic>)['amount'] = -500;
      expect(parseMarketingContent(feed), isNull);
    });

    test('an absurdly large finite price is null, not a thrown error', () {
      for (final num huge in <num>[1e307, 1e10, 1e9 + 1]) {
        final Map<String, dynamic> feed = bundledFeed();
        final List<dynamic> tiers =
            (feed['pricing'] as Map<String, dynamic>)['tiers'] as List<dynamic>;
        final Map<String, dynamic> plan =
            ((tiers.first as Map<String, dynamic>)['plans'] as List<dynamic>)
                    .first
                as Map<String, dynamic>;
        plan['total'] = huge;
        expect(parseMarketingContent(feed), isNull, reason: '$huge');
      }
    });

    test('a huge fee, original or per-month amount is null too', () {
      for (final String field in <String>['original', 'perMonth']) {
        final Map<String, dynamic> feed = bundledFeed();
        final List<dynamic> tiers =
            (feed['pricing'] as Map<String, dynamic>)['tiers'] as List<dynamic>;
        final Map<String, dynamic> plan =
            ((tiers.first as Map<String, dynamic>)['plans'] as List<dynamic>)
                    .first
                as Map<String, dynamic>;
        plan[field] = 1e307;
        expect(parseMarketingContent(feed), isNull, reason: field);
      }
      final Map<String, dynamic> feed = bundledFeed();
      final List<dynamic> fees =
          (feed['pricing'] as Map<String, dynamic>)['fees'] as List<dynamic>;
      (fees.first as Map<String, dynamic>)['amount'] = 1e307;
      expect(parseMarketingContent(feed), isNull);
    });

    test('infinite and NaN amounts are null', () {
      for (final double bad in <double>[
        double.infinity,
        double.negativeInfinity,
        double.nan,
      ]) {
        final Map<String, dynamic> feed = bundledFeed();
        final List<dynamic> fees =
            (feed['pricing'] as Map<String, dynamic>)['fees'] as List<dynamic>;
        (fees.first as Map<String, dynamic>)['amount'] = bad;
        expect(parseMarketingContent(feed), isNull, reason: '$bad');
      }
    });

    test('a tier without plans is null', () {
      final Map<String, dynamic> feed = bundledFeed();
      final List<dynamic> tiers =
          (feed['pricing'] as Map<String, dynamic>)['tiers'] as List<dynamic>;
      (tiers.first as Map<String, dynamic>)['plans'] = <dynamic>[];
      expect(parseMarketingContent(feed), isNull);
    });

    test('hours that are not HH:mm are null', () {
      final Map<String, dynamic> feed = bundledFeed();
      final Map<String, dynamic> hours =
          (feed['gym'] as Map<String, dynamic>)['hours']
              as Map<String, dynamic>;
      hours['opens'] = '5am';
      expect(parseMarketingContent(feed), isNull);
      hours['opens'] = '25:00';
      expect(parseMarketingContent(feed), isNull);
    });

    test('a weekday outside 0..6 is null', () {
      final Map<String, dynamic> feed = bundledFeed();
      final Map<String, dynamic> hours =
          (feed['gym'] as Map<String, dynamic>)['hours']
              as Map<String, dynamic>;
      hours['days'] = <int>[0, 7];
      expect(parseMarketingContent(feed), isNull);
    });

    test('a review rating outside 1..5 is null', () {
      final Map<String, dynamic> feed = bundledFeed();
      final List<dynamic> reviews = feed['reviews'] as List<dynamic>;
      (reviews.first as Map<String, dynamic>)['rating'] = 9;
      expect(parseMarketingContent(feed), isNull);
    });
  });

  group('parseMarketingContent tolerates additive change', () {
    test('unknown extra keys are ignored', () {
      final Map<String, dynamic> feed = bundledFeed()
        ..['somethingNew'] = <String, dynamic>{'a': 1};
      (feed['gym'] as Map<String, dynamic>)['alsoNew'] = true;
      expect(parseMarketingContent(feed), isNotNull);
    });

    test('images and optional plan fields may be absent', () {
      final Map<String, dynamic> feed = bundledFeed()..remove('images');
      final MarketingContent content = parseMarketingContent(feed)!;
      expect(content.images, isEmpty);
    });

    test('the largest accepted amount is a billion rupees', () {
      final Map<String, dynamic> feed = bundledFeed();
      final List<dynamic> fees =
          (feed['pricing'] as Map<String, dynamic>)['fees'] as List<dynamic>;
      (fees.first as Map<String, dynamic>)['amount'] = 1000000000;
      final MarketingContent content = parseMarketingContent(feed)!;
      expect(content.pricing.fees.first.amountPaisa, 100000000000);
    });

    test('whole-rupee amounts become paisa exactly', () {
      final Map<String, dynamic> feed = bundledFeed();
      final List<dynamic> fees =
          (feed['pricing'] as Map<String, dynamic>)['fees'] as List<dynamic>;
      (fees.first as Map<String, dynamic>)['amount'] = 1234;
      final MarketingContent content = parseMarketingContent(feed)!;
      expect(content.pricing.fees.first.amountPaisa, 123400);
    });
  });
}
