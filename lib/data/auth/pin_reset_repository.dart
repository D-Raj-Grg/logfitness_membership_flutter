// "Forgot your PIN?" from the login screen (pin-reset spec 2026-12-09).
//
// One call to the public `pin-reset` Edge Function (verify_jwt off; the org
// comes from the build's ORG_SLUG, never from user input):
//   POST {org_slug, identifier} -> 200 {result: 'ok', mode: 'sms' | 'desk'}
//                                | 429 {result: 'rate_limited'} | 400 | 500
// The answer is the same whether or not the card or phone belongs to a
// member, so nothing here (or in the UI) can tell the two apart. `mode` is
// the gym's setting: 'sms' means a new PIN may be texted, 'desk' means the
// front desk handles it.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_membership_flutter/supabase/supabase_config.dart';
import 'package:logfitness_membership_flutter/supabase/supabase_providers.dart';

const String _function = 'pin-reset';

/// How the gym answers a PIN reset request.
enum PinResetMode { sms, desk }

/// Outcome of a request. Business outcomes are values, not exceptions.
sealed class PinResetResult {
  const PinResetResult();
}

/// Accepted. Says nothing about whether the member exists.
final class PinResetSent extends PinResetResult {
  const PinResetSent(this.mode);

  final PinResetMode mode;
}

/// Too many requests from this network or for the gym.
final class PinResetRateLimited extends PinResetResult {
  const PinResetRateLimited();
}

/// Transport or server failure (offline, 4xx/5xx, malformed response).
final class PinResetFailed extends PinResetResult {
  const PinResetFailed(this.failure);

  final AppFailure failure;
}

abstract interface class PinResetRepository {
  /// [identifier]: digits only; 1-4 digits = printed card number, 10 = phone.
  Future<PinResetResult> request({required String identifier});
}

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

const AppFailure _failure = AppFailure(
  FailureKind.unknown,
  'Could not send the request. Please try again.',
);

/// Maps a `pin-reset` response. An unknown or missing `mode` is [desk] (the
/// safe promise: never tell someone a text is coming when it may not be).
/// Anything unrecognised is [PinResetFailed], never a false "sent".
PinResetResult mapPinResetResponse(int? status, Object? body) {
  final Map<String, dynamic>? map = _asMap(body);
  switch (map?['result']) {
    case 'ok':
      return PinResetSent(
        map?['mode'] == 'sms' ? PinResetMode.sms : PinResetMode.desk,
      );
    case 'rate_limited':
      return const PinResetRateLimited();
  }
  if (status == 429) {
    return const PinResetRateLimited();
  }
  return const PinResetFailed(_failure);
}

class SupabasePinResetRepository implements PinResetRepository {
  SupabasePinResetRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<PinResetResult> request({required String identifier}) async {
    try {
      final FunctionResponse response = await _client.functions.invoke(
        _function,
        body: <String, dynamic>{
          'org_slug': SupabaseConfig.orgSlug,
          'identifier': identifier,
        },
      );
      return mapPinResetResponse(response.status, response.data);
    } on FunctionException catch (e) {
      // Non-2xx: 429 (rate limited), 400 (malformed), 500.
      return mapPinResetResponse(e.status, e.details);
    } catch (e, st) {
      return PinResetFailed(mapError(e, st));
    }
  }
}

final pinResetRepositoryProvider = Provider<PinResetRepository>((ref) {
  return SupabasePinResetRepository(ref.watch(supabaseClientProvider));
});
