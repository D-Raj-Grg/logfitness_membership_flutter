// "Book a visit" for signed-out guests (design §2, §6).
//
// Both calls go to the public `visit-request` Edge Function (verify_jwt off;
// the org comes from the build's ORG_SLUG, never from user input):
//   * days: POST {action: 'days', org_slug} -> {result: 'ok', days: [...]}
//   * book: POST {org_slug, full_name, phone, visit_on, interest?, note?}
//           -> {result: 'ok', visit_on} | invalid | rate_limited
// The function caps bookings per IP and per org, and only shape-valid requests
// spend a slot, so the app validates locally first and never sends a request
// the server would refuse for shape.
//
// Nothing about the guest is kept on the phone except the booked day
// ([kVisitBookedOnKey]), so the guest home can say "You're booked for ...".
import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
// `characters` (grapheme clusters), re-exported by the framework.
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_membership_flutter/domain/format/dates.dart';
import 'package:logfitness_membership_flutter/supabase/supabase_config.dart';
import 'package:logfitness_membership_flutter/supabase/supabase_providers.dart';

const String _function = 'visit-request';

/// What `public_visit_request` accepts for a name (in characters).
const int visitNameMaxLength = 120;

/// The function trims a longer note; the form never sends one.
const int visitNoteMaxLength = 200;

/// `shared_preferences` key for the booked day, `YYYY-MM-DD`.
const String kVisitBookedOnKey = 'visit_booked_on';

// ---------------------------------------------------------------------------
// Results

/// The bookable days, or why they could not be loaded.
sealed class VisitDaysResult {
  const VisitDaysResult();
}

/// Plain dates (UTC midnight), soonest first.
final class VisitDaysOk extends VisitDaysResult {
  const VisitDaysOk(this.days);

  final List<DateTime> days;
}

final class VisitDaysFailed extends VisitDaysResult {
  const VisitDaysFailed(this.failure);

  final AppFailure failure;
}

/// Outcome of a booking. Business outcomes are values, not exceptions.
sealed class VisitRequestResult {
  const VisitRequestResult();
}

/// Booked (or an identical booking already existed -- the server answers the
/// same way). [visitOn] is a plain date.
final class VisitRequested extends VisitRequestResult {
  const VisitRequested(this.visitOn);

  final DateTime visitOn;
}

/// The server (or the local check) refused the details: a bad phone, a name
/// out of range, a day that is no longer bookable.
final class VisitInvalid extends VisitRequestResult {
  const VisitInvalid();
}

/// Too many bookings from this network or for the gym this hour.
final class VisitRateLimited extends VisitRequestResult {
  const VisitRateLimited();
}

/// Transport or server failure (offline, 5xx, malformed response).
final class VisitFailed extends VisitRequestResult {
  const VisitFailed(this.failure);

  final AppFailure failure;
}

// ---------------------------------------------------------------------------
// Pure helpers

final RegExp _mobileShape = RegExp(r'^9[0-9]{9}$');

/// [text] cut to at most [max] Unicode code points -- the unit the server
/// counts in -- without splitting a grapheme (a Devanagari consonant keeps
/// its vowel sign or drops with it).
String capToCodePoints(String text, int max) {
  if (text.runes.length <= max) {
    return text;
  }
  final StringBuffer out = StringBuffer();
  int used = 0;
  for (final String cluster in text.characters) {
    final int size = cluster.runes.length;
    if (used + size > max) {
      break;
    }
    out.write(cluster);
    used += size;
  }
  return out.toString();
}

/// What a typed, pasted or autofilled phone becomes: digits only, without a
/// `00977` / `977` country prefix (the latter only once it is longer than a
/// bare number) or a trunk `0`, capped at ten digits. So `+977 981-234-5678`
/// is `9812345678`, while a number still being typed is left as it is.
String normaliseNepaliMobileInput(String raw) {
  String digits = raw.replaceAll(RegExp('[^0-9]'), '');
  if (digits.startsWith('00977')) {
    digits = digits.substring(5);
  } else if (digits.startsWith('977') && digits.length > 10) {
    digits = digits.substring(3);
  } else if (digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  return digits.length > 10 ? digits.substring(0, 10) : digits;
}

/// A Nepali mobile number as the app sends it: exactly ten ASCII digits,
/// starting with 9. No prefix, no spaces.
bool isValidNepaliMobile(String phone) => _mobileShape.hasMatch(phone);

final RegExp _dayShape = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// `YYYY-MM-DD` to a plain date (UTC midnight); null for anything else,
/// including dates that do not exist.
DateTime? parseVisitDay(String? text) {
  final RegExpMatch? m = text == null ? null : _dayShape.firstMatch(text);
  if (m == null) {
    return null;
  }
  final int y = int.parse(m[1]!);
  final int mo = int.parse(m[2]!);
  final int d = int.parse(m[3]!);
  final DateTime day = DateTime.utc(y, mo, d);
  return day.year == y && day.month == mo && day.day == d ? day : null;
}

/// A plain date as `YYYY-MM-DD`.
String formatVisitDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// The body may arrive already decoded or, on some non-2xx paths, as a JSON
/// string. Anything else is "no body".
Map<String, dynamic>? _asMap(Object? body) {
  if (body is Map<String, dynamic>) {
    return body;
  }
  if (body is String && body.isNotEmpty) {
    try {
      final Object? decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }
  return null;
}

const AppFailure _bookFailure = AppFailure(
  FailureKind.unknown,
  'Could not book the visit. Please try again.',
);

const AppFailure _daysFailure = AppFailure(
  FailureKind.unknown,
  'Could not load the days. Please try again.',
);

/// Maps a booking response. Anything unrecognised is [VisitFailed] rather
/// than [VisitInvalid], so a server regression is not disguised as "check
/// your details".
VisitRequestResult mapVisitResponse(int? status, Object? body) {
  final Map<String, dynamic>? map = _asMap(body);
  switch (map?['result']) {
    case 'ok':
      final Object? on = map?['visit_on'];
      final DateTime? day = on is String ? parseVisitDay(on) : null;
      return day == null
          ? const VisitFailed(_bookFailure)
          : VisitRequested(day);
    case 'invalid':
      return const VisitInvalid();
    case 'rate_limited':
      return const VisitRateLimited();
  }
  if (status == 429) {
    return const VisitRateLimited();
  }
  return const VisitFailed(_bookFailure);
}

/// Maps a days response. Entries that are not `YYYY-MM-DD` are dropped.
VisitDaysResult mapVisitDaysResponse(Object? body) {
  final Map<String, dynamic>? map = _asMap(body);
  final Object? days = map?['days'];
  if (map?['result'] != 'ok' || days is! List) {
    return const VisitDaysFailed(_daysFailure);
  }
  final List<DateTime> parsed = <DateTime>[
    for (final Object? d in days)
      if (d is String && parseVisitDay(d) != null) parseVisitDay(d)!,
  ]..sort();
  return VisitDaysOk(parsed);
}

// ---------------------------------------------------------------------------
// Repository

abstract interface class VisitRepository {
  /// The next bookable days for the gym's branch (closed days and holidays
  /// already left out by the server).
  Future<VisitDaysResult> fetchDays();

  /// [phone]: ten digits, see [isValidNepaliMobile]. [visitOn]: a plain date
  /// from [fetchDays]. [interest]: a tier's English name. A request that
  /// fails the local shape checks is [VisitInvalid] without a network call.
  Future<VisitRequestResult> requestVisit({
    required String fullName,
    required String phone,
    required DateTime visitOn,
    String? interest,
    String? note,
  });
}

class SupabaseVisitRepository implements VisitRepository {
  SupabaseVisitRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<VisitDaysResult> fetchDays() async {
    try {
      final FunctionResponse response = await _client.functions.invoke(
        _function,
        body: <String, dynamic>{
          'action': 'days',
          'org_slug': SupabaseConfig.orgSlug,
        },
      );
      return mapVisitDaysResponse(response.data);
    } on FunctionException catch (e) {
      return mapVisitDaysResponse(e.details);
    } catch (e, st) {
      return VisitDaysFailed(mapError(e, st));
    }
  }

  @override
  Future<VisitRequestResult> requestVisit({
    required String fullName,
    required String phone,
    required DateTime visitOn,
    String? interest,
    String? note,
  }) async {
    final String name = fullName.trim();
    if (name.isEmpty ||
        name.runes.length > visitNameMaxLength ||
        !isValidNepaliMobile(phone)) {
      return const VisitInvalid();
    }
    // The server trims a long note rather than refusing it; so does this.
    final String? cleanNote = _blankToNull(
      note == null ? null : capToCodePoints(note.trim(), visitNoteMaxLength),
    );
    final String? cleanInterest = _blankToNull(interest);
    return send(<String, Object?>{
      'org_slug': SupabaseConfig.orgSlug,
      'full_name': name,
      'phone': phone,
      'visit_on': formatVisitDay(visitOn),
      'interest': ?cleanInterest,
      'note': ?cleanNote,
    });
  }

  /// Posts a shape-checked booking [body]. Tests override it to see the body.
  @visibleForTesting
  Future<VisitRequestResult> send(Map<String, Object?> body) async {
    try {
      final FunctionResponse response = await _client.functions.invoke(
        _function,
        body: body,
      );
      return mapVisitResponse(response.status, response.data);
    } on FunctionException catch (e) {
      // Non-2xx: 429 (per-IP limit), 400 (malformed), 500.
      return mapVisitResponse(e.status, e.details);
    } catch (e, st) {
      return VisitFailed(mapError(e, st));
    }
  }

  static String? _blankToNull(String? text) {
    final String? t = text?.trim();
    return t == null || t.isEmpty ? null : t;
  }
}

final visitRepositoryProvider = Provider<VisitRepository>((ref) {
  return SupabaseVisitRepository(ref.watch(supabaseClientProvider));
});

/// The bookable days, fetched each time the booking screen opens.
final visitDaysProvider = FutureProvider.autoDispose<VisitDaysResult>(
  (ref) => ref.watch(visitRepositoryProvider).fetchDays(),
);

// ---------------------------------------------------------------------------
// The booked-day note

/// Remembers the day of the last booking. Never throws: a note that cannot be
/// written only costs the guest-home banner.
Future<void> saveBookedVisit(DateTime day) async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(kVisitBookedOnKey, formatVisitDay(day));
  } catch (_) {
    // See above.
  }
}

/// The remembered booked day, or null (none, unreadable, garbled).
Future<DateTime?> readBookedVisit() async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return parseVisitDay(prefs.getString(kVisitBookedOnKey));
  } catch (_) {
    return null;
  }
}

/// True while [day] is today or later in the gym's timezone at [now].
bool isBookedVisitUpcoming(DateTime day, DateTime now) =>
    !day.isBefore(todayInOrgTimezone(now: now));

/// The booked day for the guest-home banner (whether it is still upcoming is
/// the screen's call, against its own clock).
class BookedVisitController extends AsyncNotifier<DateTime?> {
  @override
  Future<DateTime?> build() => readBookedVisit();

  /// Saves [day] and shows it at once.
  Future<void> record(DateTime day) async {
    state = AsyncData<DateTime?>(day);
    await saveBookedVisit(day);
  }
}

final bookedVisitProvider =
    AsyncNotifierProvider<BookedVisitController, DateTime?>(
      BookedVisitController.new,
    );
