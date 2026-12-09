import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/data/auth/pin_reset_repository.dart';
import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_membership_flutter/supabase/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mapPinResetResponse', () {
    test('ok with mode sms is a text on its way', () {
      final PinResetResult r = mapPinResetResponse(200, <String, dynamic>{
        'result': 'ok',
        'mode': 'sms',
      });
      expect(r, isA<PinResetSent>());
      expect((r as PinResetSent).mode, PinResetMode.sms);
    });

    test('ok with mode desk, missing or unknown is the desk', () {
      for (final Map<String, dynamic> body in <Map<String, dynamic>>[
        <String, dynamic>{'result': 'ok', 'mode': 'desk'},
        <String, dynamic>{'result': 'ok'},
        <String, dynamic>{'result': 'ok', 'mode': 'pigeon'},
        <String, dynamic>{'result': 'ok', 'mode': 7},
      ]) {
        final PinResetResult r = mapPinResetResponse(200, body);
        expect(r, isA<PinResetSent>(), reason: '$body');
        expect((r as PinResetSent).mode, PinResetMode.desk, reason: '$body');
      }
    });

    test('rate_limited, by body or by 429', () {
      expect(
        mapPinResetResponse(429, <String, dynamic>{'result': 'rate_limited'}),
        isA<PinResetRateLimited>(),
      );
      expect(mapPinResetResponse(429, null), isA<PinResetRateLimited>());
    });

    test('a JSON-string body (some non-2xx paths) is decoded', () {
      expect(
        mapPinResetResponse(429, '{"result":"rate_limited"}'),
        isA<PinResetRateLimited>(),
      );
      final PinResetResult r = mapPinResetResponse(
        200,
        '{"result":"ok","mode":"sms"}',
      );
      expect((r as PinResetSent).mode, PinResetMode.sms);
    });

    test('anything else is a failure, never a false "sent"', () {
      expect(
        mapPinResetResponse(400, <String, dynamic>{'error': 'bad'}),
        isA<PinResetFailed>(),
      );
      expect(mapPinResetResponse(500, null), isA<PinResetFailed>());
      expect(mapPinResetResponse(500, 'not json'), isA<PinResetFailed>());
      expect(
        mapPinResetResponse(200, <String, dynamic>{'result': 'banana'}),
        isA<PinResetFailed>(),
      );
    });
  });

  group('SupabasePinResetRepository', () {
    test('posts the org slug and identifier to pin-reset', () async {
      final _FakeFunctions fn = _FakeFunctions(
        respond: () async => const FunctionResponse(
          status: 200,
          data: <String, dynamic>{'result': 'ok', 'mode': 'sms'},
        ),
      );
      final PinResetResult r = await SupabasePinResetRepository(
        _FakeClient(fn),
      ).request(identifier: '9817276038');

      expect(fn.name, 'pin-reset');
      expect(fn.body, <String, dynamic>{
        'org_slug': SupabaseConfig.orgSlug,
        'identifier': '9817276038',
      });
      expect((r as PinResetSent).mode, PinResetMode.sms);
    });

    test('desk when the server names no mode', () async {
      final PinResetResult r = await SupabasePinResetRepository(
        _FakeClient(
          _FakeFunctions(
            respond: () async => const FunctionResponse(
              status: 200,
              data: <String, dynamic>{'result': 'ok'},
            ),
          ),
        ),
      ).request(identifier: '0004');
      expect((r as PinResetSent).mode, PinResetMode.desk);
    });

    test('a 429 FunctionException is rate limited', () async {
      final PinResetResult r = await SupabasePinResetRepository(
        _FakeClient(
          _FakeFunctions(
            respond: () async => throw const FunctionException(
              status: 429,
              details: <String, dynamic>{'result': 'rate_limited'},
            ),
          ),
        ),
      ).request(identifier: '0004');
      expect(r, isA<PinResetRateLimited>());
    });

    test('a transport error is a failure carrying an AppFailure', () async {
      final PinResetResult r = await SupabasePinResetRepository(
        _FakeClient(
          _FakeFunctions(
            respond: () async => throw const SocketException('offline'),
          ),
        ),
      ).request(identifier: '0004');
      expect(r, isA<PinResetFailed>());
      expect((r as PinResetFailed).failure, isA<AppFailure>());
    });

    test('a 500 is a failure', () async {
      final PinResetResult r = await SupabasePinResetRepository(
        _FakeClient(
          _FakeFunctions(
            respond: () async => throw const FunctionException(status: 500),
          ),
        ),
      ).request(identifier: '0004');
      expect(r, isA<PinResetFailed>());
    });
  });
}

class _FakeClient implements SupabaseClient {
  _FakeClient(this.functions);

  @override
  final FunctionsClient functions;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('only functions.invoke is expected');
}

/// Records the one call and answers with [respond].
class _FakeFunctions implements FunctionsClient {
  _FakeFunctions({required this.respond});

  final Future<FunctionResponse> Function() respond;
  String? name;
  Object? body;

  @override
  Future<FunctionResponse> invoke(
    String functionName, {
    Map<String, String>? headers,
    Object? body,
    Iterable<Object?>? files,
    Map<String, dynamic>? queryParameters,
    HttpMethod method = HttpMethod.post,
    String? region,
    Future<void>? abortSignal,
  }) {
    name = functionName;
    this.body = body;
    return respond();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('only invoke is expected');
}
