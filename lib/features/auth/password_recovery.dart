import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// New emails from production/Android return to the official Firebase host.
/// The fixed preview channel must return to itself so a preview test cannot
/// silently open the old production build. Keep the root URL for allowlists.
const officialPasswordRecoveryUrl = 'https://lamhaacademy.web.app/';
const previewPasswordRecoveryUrl = 'https://lamhaacademy--preview-ci-xrh7s5cx.web.app/';
const passwordRecoveryRoute = '/reset-password';

String passwordRecoveryRedirectUrl(Uri? currentUri) {
  final preview = Uri.parse(previewPasswordRecoveryUrl);
  if (currentUri?.scheme == preview.scheme && currentUri?.host == preview.host) {
    return previewPasswordRecoveryUrl;
  }
  return officialPasswordRecoveryUrl;
}

const _authParameters = {
  'access_token',
  'code',
  'error',
  'error_code',
  'error_description',
  'expires_at',
  'expires_in',
  'provider_refresh_token',
  'provider_token',
  'refresh_token',
  'sb',
  'token_type',
  'type',
};

bool _isResetPath(String path) {
  final normalized = path.isEmpty ? '/' : path.replaceAll(RegExp(r'/+$'), '');
  return normalized == passwordRecoveryRoute;
}

bool isPasswordRecoveryRoute(String route) {
  final uri = Uri.tryParse(route);
  if (uri == null) return false;
  if (_isResetPath(uri.path)) return true;
  if (uri.fragment.startsWith('/')) {
    final fragmentRoute = Uri.tryParse(uri.fragment);
    return fragmentRoute != null && _isResetPath(fragmentRoute.path);
  }
  return false;
}

Map<String, String> _parameters(Uri uri) {
  final query = uri.queryParameters;
  final fragment = uri.fragment;
  try {
    final fragmentUri = fragment.startsWith('/') ? Uri.tryParse(fragment) : null;
    final fragmentParameters = fragmentUri?.queryParameters ??
        (fragment.isEmpty ? const <String, String>{} : Uri.splitQueryString(fragment));
    return {...query, ...fragmentParameters};
  } on FormatException {
    return query;
  }
}

bool _hasValue(Map<String, String> parameters, String key) =>
    (parameters[key] ?? '').isNotEmpty;

enum PasswordRecoveryLinkKind { none, route, callback, invalid }

class PasswordRecoveryLink {
  final PasswordRecoveryLinkKind kind;

  /// A root PKCE `?code` could also be a legacy sign-up or magic-link callback.
  /// Only Supabase's passwordRecovery event should open the form in that case.
  final bool ambiguous;

  const PasswordRecoveryLink.none()
      : kind = PasswordRecoveryLinkKind.none,
        ambiguous = false;

  const PasswordRecoveryLink.route()
      : kind = PasswordRecoveryLinkKind.route,
        ambiguous = false;

  const PasswordRecoveryLink._(this.kind, {this.ambiguous = false});

  bool get isRecovery => kind != PasswordRecoveryLinkKind.none;

  static PasswordRecoveryLink fromUri(Uri? uri) {
    if (uri == null) return const PasswordRecoveryLink.none();
    final parameters = _parameters(uri);
    final root = uri.path.isEmpty || uri.path == '/';
    final explicitRoute = isPasswordRecoveryRoute(uri.toString());
    final explicitType = parameters['type']?.toLowerCase() == 'recovery';
    final explicit = explicitRoute || explicitType;
    final hasError = const ['error', 'error_code', 'error_description']
        .any((key) => _hasValue(parameters, key));

    if (hasError && (explicit || root)) {
      return PasswordRecoveryLink._(PasswordRecoveryLinkKind.invalid,
          ambiguous: !explicit);
    }
    if (explicit &&
        (_hasValue(parameters, 'access_token') || _hasValue(parameters, 'code'))) {
      return const PasswordRecoveryLink._(PasswordRecoveryLinkKind.callback);
    }
    if (root && _hasValue(parameters, 'code')) {
      return const PasswordRecoveryLink._(PasswordRecoveryLinkKind.callback,
          ambiguous: true);
    }
    if (explicit) return const PasswordRecoveryLink.route();
    return const PasswordRecoveryLink.none();
  }

  @override
  bool operator ==(Object other) =>
      other is PasswordRecoveryLink && kind == other.kind && ambiguous == other.ambiguous;

  @override
  int get hashCode => Object.hash(kind, ambiguous);
}

enum PasswordRecoveryStatus { normal, checking, unavailable, ready, completed }

class PasswordRecoveryGateState {
  final PasswordRecoveryStatus status;
  final bool ambiguous;

  const PasswordRecoveryGateState.normal()
      : status = PasswordRecoveryStatus.normal,
        ambiguous = false;

  const PasswordRecoveryGateState._(this.status, this.ambiguous);

  factory PasswordRecoveryGateState.fromLink(PasswordRecoveryLink link) {
    switch (link.kind) {
      case PasswordRecoveryLinkKind.none:
        return const PasswordRecoveryGateState.normal();
      case PasswordRecoveryLinkKind.callback:
        return PasswordRecoveryGateState._(PasswordRecoveryStatus.checking, link.ambiguous);
      case PasswordRecoveryLinkKind.route:
      case PasswordRecoveryLinkKind.invalid:
        return PasswordRecoveryGateState._(PasswordRecoveryStatus.unavailable, link.ambiguous);
    }
  }

  bool get isRecovery => status != PasswordRecoveryStatus.normal;

  PasswordRecoveryGateState onAuthEvent(AuthChangeEvent event,
      {required bool hasSession, bool fromBroadcast = false}) {
    // A recovery event in a different browser tab must not replace that tab's
    // ordinary dashboard. The tab which opened the link has its own URI/event.
    if (fromBroadcast) return this;
    if (event == AuthChangeEvent.passwordRecovery && hasSession) {
      return PasswordRecoveryGateState._(PasswordRecoveryStatus.ready, ambiguous);
    }
    if (event == AuthChangeEvent.signedIn && hasSession && status == PasswordRecoveryStatus.checking) {
      // A root auth code without a recovery event must not silently fall back
      // to login/dashboard. New emails carry an explicit recovery fragment;
      // an old ambiguous code can safely ask the user to request a fresh link.
      return PasswordRecoveryGateState._(PasswordRecoveryStatus.unavailable, ambiguous);
    }
    if (event == AuthChangeEvent.signedOut && status == PasswordRecoveryStatus.ready) {
      return PasswordRecoveryGateState._(PasswordRecoveryStatus.unavailable, ambiguous);
    }
    return this;
  }

  PasswordRecoveryGateState failed() => status == PasswordRecoveryStatus.checking
      ? PasswordRecoveryGateState._(PasswordRecoveryStatus.unavailable, ambiguous)
      : this;

  PasswordRecoveryGateState complete() => status == PasswordRecoveryStatus.ready
      ? PasswordRecoveryGateState._(PasswordRecoveryStatus.completed, ambiguous)
      : this;

  PasswordRecoveryGateState exit() => const PasswordRecoveryGateState.normal();

  @override
  bool operator ==(Object other) =>
      other is PasswordRecoveryGateState && status == other.status && ambiguous == other.ambiguous;

  @override
  int get hashCode => Object.hash(status, ambiguous);
}

/// Removes only recovery credentials and the explicit reset route when leaving.
/// An unrelated query parameter survives on a root callback.
Uri cleanPasswordRecoveryUri(Uri uri) {
  final query = Map<String, List<String>>.from(uri.queryParametersAll)
    ..removeWhere((key, _) => _authParameters.contains(key));
  final fragment = uri.fragment;
  final resetFragment = fragment.startsWith('/') && isPasswordRecoveryRoute(fragment);
  final fragmentParameters = fragment.isEmpty || fragment.startsWith('/')
      ? const <String, List<String>>{}
      : (Map<String, List<String>>.from(Uri(query: fragment).queryParametersAll)
        ..removeWhere((key, _) => _authParameters.contains(key)));
  final fragmentText = resetFragment || fragment.isEmpty
      ? null
      : fragment.startsWith('/')
          ? fragment
          : (fragmentParameters.isEmpty ? null : Uri(queryParameters: fragmentParameters).query);
  final path = _isResetPath(uri.path) ? '/' : uri.path;
  return Uri(
    scheme: uri.scheme,
    userInfo: uri.userInfo,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: path,
    queryParameters: query.isEmpty ? null : query,
    fragment: fragmentText,
  );
}

/// Sends a recovery-only implicit link. The global Supabase client remains PKCE
/// for sign-in/sign-up. The recovery token is carried in the URL fragment (not
/// sent to Firebase), so opening the email in another browser/device still works
/// without a code verifier stored in the app/browser that requested it.
Future<void> sendPasswordRecoveryEmail(
  String email, {
  required String projectUrl,
  required String publicKey,
  Uri? currentUri,
  http.Client? httpClient,
}) async {
  final client = GoTrueClient(
    url: '${projectUrl.replaceFirst(RegExp(r'/+$'), '')}/auth/v1',
    headers: {'apikey': publicKey, 'Authorization': 'Bearer $publicKey'},
    autoRefreshToken: false,
    httpClient: httpClient,
    flowType: AuthFlowType.implicit,
  );
  try {
    await client.resetPasswordForEmail(email, redirectTo: passwordRecoveryRedirectUrl(currentUri));
  } finally {
    client.dispose();
  }
}

String? validateRecoveryPassword(String password, String confirmation) {
  if (password.trim().isEmpty) return 'أدخل كلمة المرور الجديدة';
  if (password.length < 6) return 'يجب ألا تقل كلمة المرور عن 6 أحرف';
  if (confirmation.isEmpty) return 'أعد إدخال كلمة المرور للتأكيد';
  if (password != confirmation) return 'كلمتا المرور غير متطابقتين';
  return null;
}

String passwordRecoveryUpdateError(Object error) {
  if (error is AuthException) {
    final message = error.message.toLowerCase();
    final code = (error.code ?? '').toLowerCase();
    if (message.contains('same password') || code == 'same_password') {
      return 'اختر كلمة مرور مختلفة عن كلمة المرور الحالية.';
    }
    if (message.contains('weak password') || code == 'weak_password') {
      return 'كلمة المرور ضعيفة. استخدم كلمة مرور أطول وأقوى.';
    }
    if (message.contains('password should be at least') || message.contains('password is too short')) {
      return 'كلمة المرور قصيرة جداً (6 أحرف على الأقل).';
    }
    if (message.contains('session') || message.contains('token') ||
        code == 'session_not_found' || code == 'session_expired' || code == 'bad_jwt') {
      return 'انتهت صلاحية الجلسة. اطلب رابط استعادة جديداً.';
    }
  }
  return 'تعذر تغيير كلمة المرور. تحقق من اتصالك بالإنترنت وحاول مرة أخرى.';
}
