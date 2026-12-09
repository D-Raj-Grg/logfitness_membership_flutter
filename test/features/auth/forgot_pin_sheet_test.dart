import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/app/theme.dart';
import 'package:logfitness_membership_flutter/data/auth/member_auth_repository.dart';
import 'package:logfitness_membership_flutter/data/auth/pin_reset_repository.dart';
import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_membership_flutter/features/auth/forgot_pin_sheet.dart';
import 'package:logfitness_membership_flutter/features/auth/login_screen.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations_en.dart';

class _FakeReset implements PinResetRepository {
  _FakeReset(this.result);

  PinResetResult result;
  final List<String> calls = <String>[];

  /// When set, request() waits for it: lets a test see the busy state.
  Completer<void>? gate;

  @override
  Future<PinResetResult> request({required String identifier}) async {
    calls.add(identifier);
    await gate?.future;
    return result;
  }
}

class _NoAuth implements MemberAuthRepository {
  @override
  Future<LoginResult> login({
    required String identifier,
    required String pin,
  }) async => const LoginInvalid();

  @override
  Future<void> signOut() async {}
}

final AppLocalizations l10n = AppLocalizationsEn();

Future<void> _pump(
  WidgetTester tester,
  _FakeReset reset, {
  ThemeMode mode = ThemeMode.light,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        pinResetRepositoryProvider.overrideWithValue(reset),
        memberAuthRepositoryProvider.overrideWithValue(_NoAuth()),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        darkTheme: appDarkTheme,
        themeMode: mode,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const LoginScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Types [id] on the login screen and opens the sheet.
Future<void> _open(WidgetTester tester, {String id = ''}) async {
  if (id.isNotEmpty) {
    await tester.enterText(find.byKey(loginIdentifierFieldKey), id);
  }
  // Put the keyboard away so the link is on screen.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(loginForgotPinKey));
  await tester.tap(find.byKey(loginForgotPinKey));
  await tester.pumpAndSettle();
}

String _fieldText(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(forgotPinFieldKey)).controller!.text;

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.byKey(forgotPinSubmitKey));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the link opens the sheet with the login identifier', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _FakeReset(const PinResetSent(PinResetMode.desk)));
    expect(find.text(l10n.authForgotPinButton), findsOneWidget);

    await _open(tester, id: '9817276038');

    expect(find.text(l10n.pinResetTitle), findsOneWidget);
    expect(find.text(l10n.pinResetBody), findsOneWidget);
    expect(_fieldText(tester), '9817276038');
  });

  testWidgets('an invalid identifier shows the login error and sends nothing', (
    WidgetTester tester,
  ) async {
    final _FakeReset reset = _FakeReset(const PinResetSent(PinResetMode.sms));
    await _pump(tester, reset);
    await _open(tester);

    await _submit(tester);
    expect(find.text(l10n.authIdentifierInvalid), findsOneWidget);

    await tester.enterText(find.byKey(forgotPinFieldKey), '12345');
    await _submit(tester);
    expect(find.text(l10n.authIdentifierInvalid), findsOneWidget);
    expect(reset.calls, isEmpty);
  });

  testWidgets('sms: check-your-messages with the reception fallback', (
    WidgetTester tester,
  ) async {
    final _FakeReset reset = _FakeReset(const PinResetSent(PinResetMode.sms));
    await _pump(tester, reset);
    await _open(tester, id: '0004');

    await _submit(tester);

    expect(reset.calls, <String>['0004']);
    expect(find.text(l10n.pinResetSentSmsTitle), findsOneWidget);
    expect(find.text(l10n.pinResetSentSmsBody), findsOneWidget);
    expect(find.text(l10n.pinResetNoSms), findsOneWidget);
    expect(find.byKey(forgotPinFieldKey), findsNothing);
  });

  testWidgets('desk: request-sent copy, no SMS promise', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _FakeReset(const PinResetSent(PinResetMode.desk)));
    await _open(tester, id: '9817276038');

    await _submit(tester);

    expect(find.text(l10n.pinResetSentDeskTitle), findsOneWidget);
    expect(find.text(l10n.pinResetSentDeskBody), findsOneWidget);
    expect(find.text(l10n.pinResetNoSms), findsNothing);
    expect(find.text(l10n.pinResetSentSmsTitle), findsNothing);
  });

  testWidgets('busy while the request is in flight', (
    WidgetTester tester,
  ) async {
    final _FakeReset reset = _FakeReset(const PinResetSent(PinResetMode.desk))
      ..gate = Completer<void>();
    await _pump(tester, reset);
    await _open(tester, id: '0004');

    await tester.tap(find.byKey(forgotPinSubmitKey));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // A second tap while busy does not send again.
    await tester.tap(find.byKey(forgotPinSubmitKey), warnIfMissed: false);
    await tester.pump();
    expect(reset.calls, hasLength(1));

    reset.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text(l10n.pinResetSentDeskTitle), findsOneWidget);
  });

  testWidgets('rate limited: message shown, form kept', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _FakeReset(const PinResetRateLimited()));
    await _open(tester, id: '0004');

    await _submit(tester);

    expect(find.text(l10n.pinResetRateLimited), findsOneWidget);
    expect(find.byKey(forgotPinFieldKey), findsOneWidget);
    expect(_fieldText(tester), '0004');
    expect(find.text(l10n.pinResetSentDeskTitle), findsNothing);
  });

  testWidgets('failure: message shown, form kept', (WidgetTester tester) async {
    await _pump(
      tester,
      _FakeReset(
        const PinResetFailed(AppFailure(FailureKind.offline, 'offline')),
      ),
    );
    await _open(tester, id: '0004');

    await _submit(tester);

    expect(find.text(l10n.pinResetFailed), findsOneWidget);
    expect(find.byKey(forgotPinFieldKey), findsOneWidget);
  });

  testWidgets('Back to sign in closes the sheet', (WidgetTester tester) async {
    await _pump(
      tester,
      _FakeReset(const PinResetSent(PinResetMode.sms)),
      mode: ThemeMode.dark,
    );
    await _open(tester, id: '0004');
    await _submit(tester);

    await tester.tap(find.text(l10n.pinResetBack));
    await tester.pumpAndSettle();

    expect(find.text(l10n.pinResetSentSmsTitle), findsNothing);
    expect(find.byKey(forgotPinFieldKey), findsNothing);
    expect(find.byKey(loginIdentifierFieldKey), findsOneWidget);
  });
}
