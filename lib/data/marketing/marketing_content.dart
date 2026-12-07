// The marketing feed the guest home is built from: what the website serves at
// `https://lordofgyms.com/app/content.json`, and the copy of it bundled in the
// app.
//
// This model is hand-written on purpose. `CLAUDE.md` says models are generated
// off the Supabase schema; this is not a database row, it is a JSON document
// owned by the website (`logfitness_web/src/lib/app-content.ts`, its `Feed`
// type), so there is no schema to generate from. The owner approved the
// exception (2026-12-07).
//
// Parsing is strict about shape and tolerant of additions: a feed that is not
// the shape this build understands parses to `null` (the repository then keeps
// the cached or bundled copy), while keys this build has never heard of are
// ignored. A breaking change to the feed bumps `schemaVersion`, which this
// build refuses outright.
import 'package:logfitness_membership_flutter/domain/format/money.dart';

/// The only `schemaVersion` this build understands.
const int kMarketingSchemaVersion = 1;

/// The snapshot shipped in the app (refreshed at each release), used until a
/// good copy has been fetched and cached.
const String kMarketingBundledAsset = 'assets/marketing/content.json';

/// A string the website supplies in both languages.
class Bilingual {
  const Bilingual({required this.en, required this.ne});

  final String en;
  final String ne;

  /// The text for [languageCode] (`'ne'` or `'en'`). English is the fallback
  /// for any other code and for a blank Nepali string, so a gap in the feed
  /// shows English rather than an empty line.
  String of(String languageCode) =>
      languageCode == 'ne' && ne.trim().isNotEmpty ? ne : en;
}

/// One length of a plan (1, 3, 6 or 12 months). Amounts are integer paisa:
/// the feed carries whole rupees, converted once here at parse time.
class MarketingPlan {
  const MarketingPlan({
    required this.months,
    required this.term,
    required this.totalPaisa,
    this.originalPaisa,
    this.perMonthPaisa,
    this.save,
    this.best = false,
  });

  final int months;
  final Bilingual term;

  /// What the member pays for the whole term.
  final int totalPaisa;

  /// The undiscounted price, when the term is discounted (struck through).
  final int? originalPaisa;

  /// The effective monthly price, when the feed gives one.
  final int? perMonthPaisa;

  /// The discount badge ("12% off"), when there is a discount.
  final Bilingual? save;

  /// The plan the website highlights as best value.
  final bool best;
}

/// A membership tier or a personal-training package. The [id] is stable
/// (`gym`, `gym-cardio`, `dance`, `dance-gym`, `dedicated`, `elite`).
class MarketingTier {
  const MarketingTier({
    required this.id,
    required this.name,
    required this.summary,
    required this.plans,
    this.focus = const <Bilingual>[],
  });

  final String id;
  final Bilingual name;
  final Bilingual summary;

  /// Training focus areas (personal-training packages only).
  final List<Bilingual> focus;

  /// Never empty.
  final List<MarketingPlan> plans;

  /// The plan for a [months]-month term, or null if the tier has none.
  MarketingPlan? planForMonths(int months) {
    for (final MarketingPlan plan in plans) {
      if (plan.months == months) {
        return plan;
      }
    }
    return null;
  }
}

/// A one-off fee (admission, member card).
class MarketingFee {
  const MarketingFee({
    required this.label,
    required this.amountPaisa,
    required this.note,
  });

  final Bilingual label;
  final int amountPaisa;
  final Bilingual note;
}

class MarketingPricing {
  const MarketingPricing({
    required this.tiers,
    required this.training,
    required this.trainingNote,
    required this.fees,
    required this.footnote,
  });

  /// Membership tiers, in the order the website shows them.
  final List<MarketingTier> tiers;

  /// Personal-training packages.
  final List<MarketingTier> training;

  /// "Every PT package needs an active base gym membership."
  final Bilingual trainingNote;

  final List<MarketingFee> fees;

  /// "All prices in NPR".
  final Bilingual footnote;

  /// Membership tiers then PT packages: every offering a visitor might be
  /// interested in (the book-a-visit dropdown).
  List<MarketingTier> get allTiers => <MarketingTier>[...tiers, ...training];
}

/// Opening hours. Days are `0 = Sunday ... 6 = Saturday` (the website's
/// convention, not `DateTime.weekday`'s). Times are the gym's local clock
/// (Asia/Kathmandu), the same wall time as the feed.
class MarketingHours {
  const MarketingHours({
    required this.days,
    required this.opens,
    required this.closes,
    required this.opensMinute,
    required this.closesMinute,
    required this.display,
    required this.closedDisplay,
  });

  /// Days the gym is open, `0 = Sunday ... 6 = Saturday`.
  final List<int> days;

  /// `HH:mm`, 24-hour, as the feed wrote it.
  final String opens;
  final String closes;

  /// [opens] / [closes] as minutes since local midnight.
  final int opensMinute;
  final int closesMinute;

  /// "Sun-Fri . 5:00 AM - 9:15 PM".
  final Bilingual display;

  /// "Saturday closed".
  final Bilingual closedDisplay;
}

class MarketingGym {
  const MarketingGym({
    required this.name,
    required this.tagline,
    required this.phoneE164,
    required this.phoneDisplay,
    required this.whatsappHref,
    required this.landlineE164,
    required this.landlineDisplay,
    required this.address,
    required this.mapsHref,
    required this.hours,
    required this.instagramHref,
    required this.tiktokHref,
    required this.reviewsHref,
    required this.websiteHref,
  });

  final Bilingual name;
  final Bilingual tagline;
  final String phoneE164;
  final String phoneDisplay;
  final String whatsappHref;
  final String landlineE164;
  final String landlineDisplay;
  final Bilingual address;
  final String mapsHref;
  final MarketingHours hours;
  final String instagramHref;
  final String tiktokHref;
  final String reviewsHref;
  final String websiteHref;
}

/// "What you can train" (strength, cardio, zumba, dance).
class MarketingProgram {
  const MarketingProgram({
    required this.id,
    required this.name,
    required this.body,
  });

  final String id;
  final Bilingual name;
  final Bilingual body;
}

/// One line of the supplement bar.
class MarketingShopItem {
  const MarketingShopItem({required this.name, required this.note});

  final Bilingual name;
  final Bilingual note;
}

/// A real customer review. Reviews are quoted verbatim in the language the
/// reviewer wrote them, so they are not bilingual.
class MarketingReview {
  const MarketingReview({
    required this.quote,
    required this.author,
    required this.rating,
  });

  final String quote;
  final String author;

  /// 1 to 5.
  final int rating;
}

/// The whole feed, immutable.
class MarketingContent {
  const MarketingContent({
    required this.generatedAt,
    required this.gym,
    required this.pricing,
    required this.programs,
    required this.shop,
    required this.reviews,
    required this.images,
  });

  /// When the website built the feed; null if the feed did not say.
  final DateTime? generatedAt;
  final MarketingGym gym;
  final MarketingPricing pricing;
  final List<MarketingProgram> programs;
  final List<MarketingShopItem> shop;
  final List<MarketingReview> reviews;

  /// Photo URLs the website may add later; empty today.
  final List<String> images;
}

/// Parses a decoded feed. Null when [json] is not an object, its
/// `schemaVersion` is not [kMarketingSchemaVersion], or any part of it is not
/// the shape this build understands; callers keep the copy they already have.
MarketingContent? parseMarketingContent(Object? json) {
  if (json is! Map<String, Object?> ||
      json['schemaVersion'] != kMarketingSchemaVersion) {
    return null;
  }
  try {
    return _content(json);
  } on FormatException {
    return null;
  } on TypeError {
    return null;
  }
}

// ---------------------------------------------------------------------------
// Readers. Each throws FormatException when the value is not the expected
// shape; `parseMarketingContent` turns that into null.
// ---------------------------------------------------------------------------

typedef _Json = Map<String, Object?>;

FormatException _bad(String path, String wanted) =>
    FormatException('marketing feed: $path is not $wanted');

_Json _obj(Object? v, String path) =>
    v is Map<String, Object?> ? v : throw _bad(path, 'an object');

List<Object?> _list(Object? v, String path) =>
    v is List<Object?> ? v : throw _bad(path, 'a list');

List<T> _listOf<T>(
  Object? v,
  String path,
  T Function(Object? item, String path) read,
) {
  final List<Object?> items = _list(v, path);
  return List<T>.unmodifiable(<T>[
    for (int i = 0; i < items.length; i++) read(items[i], '$path[$i]'),
  ]);
}

String _str(Object? v, String path) =>
    v is String ? v : throw _bad(path, 'a string');

bool _bool(Object? v, String path) =>
    v is bool ? v : throw _bad(path, 'a boolean');

int _int(Object? v, String path) =>
    v is int ? v : throw _bad(path, 'an integer');

/// The largest amount, in rupees, the feed may carry. Far above any real
/// price, and low enough that `rupees * 100` is an ordinary `int`: a finite
/// but absurd number (1e307) would otherwise make the conversion throw
/// `UnsupportedError` instead of reading as a malformed feed.
const double _maxRupees = 1e9;

/// Whole rupees in the feed, integer paisa in the app. Converted by the one
/// money helper (`toPaisa`), exactly once, here.
int _paisa(Object? v, String path) {
  if (v is! num || !v.isFinite || v < 0 || v > _maxRupees) {
    throw _bad(path, 'a non-negative amount up to ${_maxRupees.toInt()}');
  }
  return toPaisa(v);
}

Bilingual _bilingual(Object? v, String path) {
  final _Json o = _obj(v, path);
  return Bilingual(
    en: _str(o['en'], '$path.en'),
    ne: _str(o['ne'], '$path.ne'),
  );
}

/// `HH:mm` to minutes since midnight.
int _clockMinutes(Object? v, String path) {
  final String s = _str(v, path);
  final RegExpMatch? m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(s);
  final int hour = m == null ? -1 : int.parse(m[1]!);
  final int minute = m == null ? -1 : int.parse(m[2]!);
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
    throw _bad(path, 'a 24-hour HH:mm time');
  }
  return hour * 60 + minute;
}

MarketingContent _content(_Json j) {
  final Object? generated = j['generatedAt'];
  return MarketingContent(
    generatedAt: generated is String ? DateTime.tryParse(generated) : null,
    gym: _gym(_obj(j['gym'], 'gym'), 'gym'),
    pricing: _pricing(_obj(j['pricing'], 'pricing'), 'pricing'),
    programs: _listOf(j['programs'], 'programs', _program),
    shop: _listOf(j['shop'], 'shop', _shopItem),
    reviews: _listOf(j['reviews'], 'reviews', _review),
    // Added later by the website; absent today.
    images: j['images'] == null
        ? const <String>[]
        : _listOf(j['images'], 'images', _str),
  );
}

MarketingGym _gym(_Json g, String p) => MarketingGym(
  name: _bilingual(g['name'], '$p.name'),
  tagline: _bilingual(g['tagline'], '$p.tagline'),
  phoneE164: _str(g['phoneE164'], '$p.phoneE164'),
  phoneDisplay: _str(g['phoneDisplay'], '$p.phoneDisplay'),
  whatsappHref: _str(g['whatsappHref'], '$p.whatsappHref'),
  landlineE164: _str(g['landlineE164'], '$p.landlineE164'),
  landlineDisplay: _str(g['landlineDisplay'], '$p.landlineDisplay'),
  address: _bilingual(g['address'], '$p.address'),
  mapsHref: _str(g['mapsHref'], '$p.mapsHref'),
  hours: _hours(_obj(g['hours'], '$p.hours'), '$p.hours'),
  instagramHref: _str(g['instagramHref'], '$p.instagramHref'),
  tiktokHref: _str(g['tiktokHref'], '$p.tiktokHref'),
  reviewsHref: _str(g['reviewsHref'], '$p.reviewsHref'),
  websiteHref: _str(g['websiteHref'], '$p.websiteHref'),
);

MarketingHours _hours(_Json h, String p) => MarketingHours(
  days: _listOf(h['days'], '$p.days', (Object? v, String path) {
    final int day = _int(v, path);
    if (day < 0 || day > 6) {
      throw _bad(path, 'a weekday 0..6');
    }
    return day;
  }),
  opens: _str(h['opens'], '$p.opens'),
  closes: _str(h['closes'], '$p.closes'),
  opensMinute: _clockMinutes(h['opens'], '$p.opens'),
  closesMinute: _clockMinutes(h['closes'], '$p.closes'),
  display: _bilingual(h['display'], '$p.display'),
  closedDisplay: _bilingual(h['closedDisplay'], '$p.closedDisplay'),
);

MarketingPricing _pricing(_Json r, String p) => MarketingPricing(
  tiers: _listOf(r['tiers'], '$p.tiers', _tier),
  training: _listOf(r['training'], '$p.training', _tier),
  trainingNote: _bilingual(r['trainingNote'], '$p.trainingNote'),
  fees: _listOf(r['fees'], '$p.fees', _fee),
  footnote: _bilingual(r['footnote'], '$p.footnote'),
);

MarketingTier _tier(Object? v, String p) {
  final _Json t = _obj(v, p);
  final List<MarketingPlan> plans = _listOf(t['plans'], '$p.plans', _plan);
  if (plans.isEmpty) {
    throw _bad('$p.plans', 'a non-empty list');
  }
  return MarketingTier(
    id: _str(t['id'], '$p.id'),
    name: _bilingual(t['name'], '$p.name'),
    summary: _bilingual(t['summary'], '$p.summary'),
    focus: t['focus'] == null
        ? const <Bilingual>[]
        : _listOf(t['focus'], '$p.focus', _bilingual),
    plans: plans,
  );
}

MarketingPlan _plan(Object? v, String p) {
  final _Json o = _obj(v, p);
  return MarketingPlan(
    months: _int(o['months'], '$p.months'),
    term: _bilingual(o['term'], '$p.term'),
    totalPaisa: _paisa(o['total'], '$p.total'),
    originalPaisa: o['original'] == null
        ? null
        : _paisa(o['original'], '$p.original'),
    perMonthPaisa: o['perMonth'] == null
        ? null
        : _paisa(o['perMonth'], '$p.perMonth'),
    save: o['save'] == null ? null : _bilingual(o['save'], '$p.save'),
    best: o['best'] == null ? false : _bool(o['best'], '$p.best'),
  );
}

MarketingFee _fee(Object? v, String p) {
  final _Json o = _obj(v, p);
  return MarketingFee(
    label: _bilingual(o['label'], '$p.label'),
    amountPaisa: _paisa(o['amount'], '$p.amount'),
    note: _bilingual(o['note'], '$p.note'),
  );
}

MarketingProgram _program(Object? v, String p) {
  final _Json o = _obj(v, p);
  return MarketingProgram(
    id: _str(o['id'], '$p.id'),
    name: _bilingual(o['name'], '$p.name'),
    body: _bilingual(o['body'], '$p.body'),
  );
}

MarketingShopItem _shopItem(Object? v, String p) {
  final _Json o = _obj(v, p);
  return MarketingShopItem(
    name: _bilingual(o['name'], '$p.name'),
    note: _bilingual(o['note'], '$p.note'),
  );
}

MarketingReview _review(Object? v, String p) {
  final _Json o = _obj(v, p);
  final int rating = _int(o['rating'], '$p.rating');
  if (rating < 1 || rating > 5) {
    throw _bad('$p.rating', 'a rating 1..5');
  }
  return MarketingReview(
    quote: _str(o['quote'], '$p.quote'),
    author: _str(o['author'], '$p.author'),
    rating: rating,
  );
}
