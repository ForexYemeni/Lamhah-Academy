import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:lamhah_academy/core/web_entry.dart';
import 'package:lamhah_academy/features/auth/password_recovery.dart';
import 'package:lamhah_academy/features/auth/password_recovery_page.dart';

void main() {
  group('password recovery URLs', () {
    test('official implicit and legacy PKCE callbacks are recognized', () {
      final implicit = PasswordRecoveryLink.fromUri(Uri.parse(
          'https://lamhaacademy.web.app/#access_token=token&refresh_token=refresh&type=recovery'));
      expect(implicit.kind, PasswordRecoveryLinkKind.callback);
      expect(implicit.ambiguous, isFalse);
      final legacy = PasswordRecoveryLink.fromUri(Uri.parse('https://lamhaacademy.web.app/?code=old-code'));
      expect(legacy.kind, PasswordRecoveryLinkKind.callback);
      expect(legacy.ambiguous, isTrue);
      final explicit = PasswordRecoveryLink.fromUri(Uri.parse('https://lamhaacademy.web.app/reset-password?code=old-code'));
      expect(explicit.kind, PasswordRecoveryLinkKind.callback);
      expect(explicit.ambiguous, isFalse);
      final hashRoute = PasswordRecoveryLink.fromUri(Uri.parse('https://lamhaacademy.web.app/#/reset-password?code=old-code'));
      expect(hashRoute.kind, PasswordRecoveryLinkKind.callback);
      expect(hashRoute.ambiguous, isFalse);
    });

    test('errors and bare reset route show an actionable state', () {
      expect(PasswordRecoveryLink.fromUri(Uri.parse('https://lamhaacademy.web.app/reset-password')).kind,
          PasswordRecoveryLinkKind.route);
      expect(PasswordRecoveryLink.fromUri(Uri.parse('https://lamhaacademy.web.app/#/reset-password')).kind,
          PasswordRecoveryLinkKind.route);
      expect(PasswordRecoveryLink.fromUri(Uri.parse('https://lamhaacademy.web.app/?error=access_denied&error_code=otp_expired')).kind,
          PasswordRecoveryLinkKind.invalid);
      expect(PasswordRecoveryLink.fromUri(Uri.parse('https://lamhaacademy.web.app/#error=access_denied&error_description=expired')).kind,
          PasswordRecoveryLinkKind.invalid);
    });

    test('normal login, signup and certificate codes are not recovery', () {
      for (final url in [
        'https://lamhaacademy.web.app/',
        'https://lamhaacademy.web.app/verify?code=LMH-123',
        'https://lamhaacademy.web.app/download?code=ordinary',
        'https://lamhaacademy.web.app/#access_token=token&type=signup',
      ]) {
        expect(PasswordRecoveryLink.fromUri(Uri.parse(url)).kind, PasswordRecoveryLinkKind.none, reason: url);
      }
      expect(isPasswordRecoveryRoute('/reset-password?code=abc'), isTrue);
      expect(isPasswordRecoveryRoute('/#/reset-password?code=abc'), isTrue);
      expect(isPasswordRecoveryRoute('/verify?code=LMH-123'), isFalse);
    });

    test('cleaning preserves unrelated parameters but removes credentials and reset path', () {
      final cleaned = cleanPasswordRecoveryUri(Uri.parse(
          'https://lamhaacademy.web.app/reset-password?code=secret&utm_source=email#access_token=token&type=recovery&view=form'));
      expect(cleaned.path, '/');
      expect(cleaned.queryParameters, {'utm_source': 'email'});
      expect(cleaned.fragment, 'view=form');
      expect(cleaned.toString(), isNot(contains('secret')));
      expect(cleaned.toString(), isNot(contains('token')));
    });
  });

  group('password recovery gate state', () {
    test('a replayed recovery event wins over an ordinary persisted session', () {
      var state = PasswordRecoveryGateState.fromLink(PasswordRecoveryLink.fromUri(
          Uri.parse('https://lamhaacademy.web.app/#access_token=token&type=recovery')));
      expect(state.status, PasswordRecoveryStatus.checking);
      state = state.onAuthEvent(AuthChangeEvent.initialSession, hasSession: true);
      expect(state.status, PasswordRecoveryStatus.checking);
      state = state.onAuthEvent(AuthChangeEvent.passwordRecovery, hasSession: true);
      expect(state.status, PasswordRecoveryStatus.ready);
      state = state.onAuthEvent(AuthChangeEvent.tokenRefreshed, hasSession: true);
      expect(state.status, PasswordRecoveryStatus.ready);
      state = state.onAuthEvent(AuthChangeEvent.userUpdated, hasSession: true);
      expect(state.status, PasswordRecoveryStatus.ready);
      state = state.complete().onAuthEvent(AuthChangeEvent.signedOut, hasSession: false);
      expect(state.status, PasswordRecoveryStatus.completed);
      expect(state.exit().status, PasswordRecoveryStatus.normal);
    });

    test('ambiguous and explicit codes never silently return to login', () {
      final ambiguous = PasswordRecoveryGateState.fromLink(PasswordRecoveryLink.fromUri(
          Uri.parse('https://lamhaacademy.web.app/?code=legacy')));
      expect(ambiguous.onAuthEvent(AuthChangeEvent.signedIn, hasSession: true).status,
          PasswordRecoveryStatus.unavailable);
      expect(ambiguous.onAuthEvent(AuthChangeEvent.passwordRecovery, hasSession: true).status,
          PasswordRecoveryStatus.ready);
      expect(const PasswordRecoveryGateState.normal()
          .onAuthEvent(AuthChangeEvent.signedIn, hasSession: true).status,
          PasswordRecoveryStatus.normal);
      final explicit = PasswordRecoveryGateState.fromLink(PasswordRecoveryLink.fromUri(
          Uri.parse('https://lamhaacademy.web.app/reset-password?code=legacy')));
      expect(explicit.onAuthEvent(AuthChangeEvent.signedIn, hasSession: true).status,
          PasswordRecoveryStatus.unavailable);
    });

    test('failed callbacks and another tab do not open the form', () {
      final pending = PasswordRecoveryGateState.fromLink(PasswordRecoveryLink.fromUri(
          Uri.parse('https://lamhaacademy.web.app/?code=legacy')));
      expect(pending.failed().status, PasswordRecoveryStatus.unavailable);
      expect(const PasswordRecoveryGateState.normal()
          .onAuthEvent(AuthChangeEvent.passwordRecovery, hasSession: true, fromBroadcast: true).status,
          PasswordRecoveryStatus.normal);
      expect(pending.onAuthEvent(AuthChangeEvent.passwordRecovery, hasSession: true, fromBroadcast: true).status,
          PasswordRecoveryStatus.checking);
      expect(const PasswordRecoveryGateState.normal()
          .onAuthEvent(AuthChangeEvent.passwordRecovery, hasSession: true).status,
          PasswordRecoveryStatus.ready);
    });
  });

  test('recovery redirects stay on the fixed preview and otherwise use official', () {
    expect(passwordRecoveryRedirectUrl(Uri.parse('$previewPasswordRecoveryUrl?from=test')),
        previewPasswordRecoveryUrl);
    expect(passwordRecoveryRedirectUrl(Uri.parse('${previewPasswordRecoveryUrl}reset-password')),
        previewPasswordRecoveryUrl);
    expect(passwordRecoveryRedirectUrl(Uri.parse('https://lamhaacademy.web.app/')),
        officialPasswordRecoveryUrl);
    expect(passwordRecoveryRedirectUrl(Uri.parse('https://forexyemeni.github.io/Lamhah-Academy/')),
        officialPasswordRecoveryUrl);
    expect(passwordRecoveryRedirectUrl(Uri.parse('https://evil.example/')),
        officialPasswordRecoveryUrl);
    expect(passwordRecoveryRedirectUrl(Uri.parse('https://lamhaacademy--preview-ci-xrh7s5cx.web.app.evil.example/')),
        officialPasswordRecoveryUrl);
    expect(passwordRecoveryRedirectUrl(Uri.parse('http://lamhaacademy--preview-ci-xrh7s5cx.web.app/')),
        officialPasswordRecoveryUrl);
    expect(passwordRecoveryRedirectUrl(null), officialPasswordRecoveryUrl);
    if (kIsWeb) {
      expect(webCurrentUri()?.origin, Uri.base.origin);
    } else {
      expect(webCurrentUri(), isNull);
    }
  });

  test('reset email uses official root and no browser-bound PKCE verifier', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response('{}', 200, headers: {'content-type': 'application/json'});
    });
    await sendPasswordRecoveryEmail('student@example.test',
        projectUrl: 'https://project.example.test/', publicKey: 'public-test-key', httpClient: client);
    expect(sent.method, 'POST');
    expect(sent.url.path, '/auth/v1/recover');
    expect(sent.url.queryParameters['redirect_to'], officialPasswordRecoveryUrl);
    expect(sent.url.queryParameters['redirect_to'], isNot(contains('github')));
    expect(sent.headers['apikey'], 'public-test-key');
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect(body['email'], 'student@example.test');
    expect(body['code_challenge'], isNull);
    expect(body['code_challenge_method'], isNull);
    client.close();
  });

  test('preview reset email returns to preview instead of old production', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response('{}', 200, headers: {'content-type': 'application/json'});
    });
    await sendPasswordRecoveryEmail('student@example.test',
        projectUrl: 'https://project.example.test', publicKey: 'public-test-key',
        currentUri: Uri.parse(previewPasswordRecoveryUrl), httpClient: client);
    expect(sent.url.queryParameters['redirect_to'], previewPasswordRecoveryUrl);
    expect(sent.url.queryParameters['redirect_to'], isNot(officialPasswordRecoveryUrl));
    client.close();
  });

  test('reset email propagates Supabase errors', () async {
    final client = MockClient((_) async => http.Response(
        '{"code":"over_email_send_rate_limit","msg":"rate limit"}', 429,
        headers: {'content-type': 'application/json', 'x-supabase-api-version': '2024-01-01'}));
    await expectLater(
      sendPasswordRecoveryEmail('student@example.test', projectUrl: 'https://project.example.test',
          publicKey: 'public-test-key', httpClient: client),
      throwsA(isA<AuthException>()),
    );
    client.close();
  });

  test('password validation and safe API errors are localized', () {
    expect(validateRecoveryPassword('', ''), 'أدخل كلمة المرور الجديدة');
    expect(validateRecoveryPassword('short', 'short'), 'يجب ألا تقل كلمة المرور عن 6 أحرف');
    expect(validateRecoveryPassword('strong123', 'different'), 'كلمتا المرور غير متطابقتين');
    expect(validateRecoveryPassword('strong123', 'strong123'), isNull);
    expect(passwordRecoveryUpdateError(const AuthException('same password', code: 'same_password')),
        'اختر كلمة مرور مختلفة عن كلمة المرور الحالية.');
    expect(passwordRecoveryUpdateError(const AuthException('session missing', code: 'session_not_found')),
        'انتهت صلاحية الجلسة. اطلب رابط استعادة جديداً.');
  });

  testWidgets('the recovery form validates, saves once and shows success', (tester) async {
    final passwords = <String>[];
    var completed = false;
    var back = false;
    await tester.pumpWidget(MaterialApp(home: PasswordRecoveryPage(
      status: PasswordRecoveryStatus.ready,
      updatePassword: (password) async => passwords.add(password),
      onCompleted: () => completed = true,
      onBack: () => back = true,
    )));
    expect(find.text('تغيير كلمة المرور'), findsOneWidget);
    await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
    await tester.pump();
    expect(find.text('أدخل كلمة المرور الجديدة'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('recovery-password')), 'strong123');
    await tester.enterText(find.byKey(const ValueKey('recovery-confirmation')), 'different');
    await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
    await tester.pump();
    expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
    expect(passwords, isEmpty);
    await tester.enterText(find.byKey(const ValueKey('recovery-confirmation')), 'strong123');
    await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
    await tester.pumpAndSettle();
    expect(passwords, ['strong123']);
    expect(completed, isTrue);
    expect(find.text('تم تغيير كلمة المرور بنجاح'), findsOneWidget);
    await tester.tap(find.text('العودة لتسجيل الدخول'));
    expect(back, isTrue);
  });

  testWidgets('invalid links offer resend and do not expose a password form', (tester) async {
    var resend = false;
    await tester.pumpWidget(MaterialApp(home: PasswordRecoveryPage(
      status: PasswordRecoveryStatus.unavailable,
      onRequestNewLink: () => resend = true,
    )));
    expect(find.text('رابط الاستعادة غير صالح أو منتهي'), findsOneWidget);
    expect(find.text('افتح أحدث رابط استعادة من بريدك الإلكتروني، أو اطلب رابطاً جديداً من هذه الصفحة.'), findsOneWidget);
    expect(find.byKey(const ValueKey('recovery-password')), findsNothing);
    await tester.tap(find.text('طلب رابط جديد'));
    expect(resend, isTrue);
  });
}
