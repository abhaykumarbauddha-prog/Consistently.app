/// Compile-time feature flag for optional accounts and cloud sync.
/// Defaults to `false` so v1 stays 100% offline-first with zero login UI.
abstract final class AuthFeatureFlags {
  static const bool enableCloudSync = bool.fromEnvironment(
    'ENABLE_CLOUD_SYNC',
    defaultValue: false,
  );
}

enum AuthProviderKind { google, apple, emailOtp }

enum AuthStatus { disabled, guest, signedIn }

enum AuthTargetOs { android, ios, macos, windows, linux, web }

/// Minimal authenticated user profile (email, name, avatar only).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.displayName,
    this.avatarUrl,
  });

  final String id;
  final String email;
  final String? displayName;
  final String? avatarUrl;
}

/// Platform-aware capability table matching `docs/AUTH_DESIGN.md`.
class PlatformAuthCapability {
  const PlatformAuthCapability({
    required this.supportsNativeGoogle,
    required this.supportsBrowserGoogleFallback,
    required this.requiresAppleWhenGoogleOffered,
    required this.supportsNativeApple,
  });

  final bool supportsNativeGoogle;
  final bool supportsBrowserGoogleFallback;
  final bool requiresAppleWhenGoogleOffered;
  final bool supportsNativeApple;

  List<AuthProviderKind> get offeredProviders {
    final list = <AuthProviderKind>[AuthProviderKind.emailOtp];
    if (supportsNativeGoogle || supportsBrowserGoogleFallback) {
      list.add(AuthProviderKind.google);
    }
    if (supportsNativeApple || requiresAppleWhenGoogleOffered) {
      list.add(AuthProviderKind.apple);
    }
    return list;
  }

  static PlatformAuthCapability forOs(AuthTargetOs os) {
    return switch (os) {
      AuthTargetOs.android => const PlatformAuthCapability(
        supportsNativeGoogle: true,
        supportsBrowserGoogleFallback: true,
        requiresAppleWhenGoogleOffered: false,
        supportsNativeApple: false,
      ),
      AuthTargetOs.ios => const PlatformAuthCapability(
        supportsNativeGoogle: true,
        supportsBrowserGoogleFallback: true,
        requiresAppleWhenGoogleOffered: true,
        supportsNativeApple: true,
      ),
      AuthTargetOs.macos => const PlatformAuthCapability(
        supportsNativeGoogle: true,
        supportsBrowserGoogleFallback: true,
        requiresAppleWhenGoogleOffered: false,
        supportsNativeApple: true,
      ),
      AuthTargetOs.windows => const PlatformAuthCapability(
        supportsNativeGoogle: false,
        supportsBrowserGoogleFallback: true,
        requiresAppleWhenGoogleOffered: false,
        supportsNativeApple: false,
      ),
      AuthTargetOs.linux => const PlatformAuthCapability(
        supportsNativeGoogle: false,
        supportsBrowserGoogleFallback: true,
        requiresAppleWhenGoogleOffered: false,
        supportsNativeApple: false,
      ),
      AuthTargetOs.web => const PlatformAuthCapability(
        supportsNativeGoogle: true,
        supportsBrowserGoogleFallback: true,
        requiresAppleWhenGoogleOffered: false,
        supportsNativeApple: false,
      ),
    };
  }
}

/// Abstract auth remote client (implemented later by Supabase behind the flag,
/// and by `FakeAuthClient` in unit/widget tests).
abstract interface class AuthClient {
  AuthUser? get currentUser;

  Future<void> sendEmailOtp(String email);

  Future<AuthUser> verifyEmailOtp({
    required String email,
    required String code,
  });

  Future<AuthUser> signInWithGoogle();

  Future<AuthUser> signInWithApple();

  Future<void> signOut();

  /// Deletes the user's cloud account (`auth.users` + cascaded rows).
  Future<void> deleteAccount();
}

/// Pure-Dart validation helpers for optional sign-in inputs.
abstract final class AuthValidator {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _otpPattern = RegExp(r'^\d{6}$');

  static String? validateEmail(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? validateOtp(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (!_otpPattern.hasMatch(trimmed)) {
      return 'Enter the 6-digit code.';
    }
    return null;
  }
}

/// Pure-Dart state snapshot for optional accounts.
class AuthSnapshot {
  const AuthSnapshot({required this.status, this.user, this.lastError});

  const AuthSnapshot.disabled()
    : status = AuthStatus.disabled,
      user = null,
      lastError = null;

  const AuthSnapshot.guest({this.lastError})
    : status = AuthStatus.guest,
      user = null;

  const AuthSnapshot.signedIn(AuthUser this.user, {this.lastError})
    : status = AuthStatus.signedIn;

  final AuthStatus status;
  final AuthUser? user;
  final String? lastError;

  bool get isSignedIn => status == AuthStatus.signedIn && user != null;
}

/// Pure-Dart orchestrator enforcing guest-by-default, feature-flag safety,
/// guest-to-account merge hook, sign-out keeping local data, and deletion.
class AuthService {
  AuthService({
    required AuthClient client,
    required this.enabled,
    Future<void> Function(AuthUser user)? onSignedInMergeLocalData,
    Future<void> Function()? onDeleteLocalData,
  }) : _client = client,
       _onSignedInMergeLocalData = onSignedInMergeLocalData,
       _onDeleteLocalData = onDeleteLocalData;

  final AuthClient _client;
  final bool enabled;
  final Future<void> Function(AuthUser user)? _onSignedInMergeLocalData;
  final Future<void> Function()? _onDeleteLocalData;

  AuthSnapshot initialState() {
    if (!enabled) return const AuthSnapshot.disabled();
    final existing = _client.currentUser;
    if (existing == null) return const AuthSnapshot.guest();
    return AuthSnapshot.signedIn(existing);
  }

  Future<void> sendEmailOtp(String email) async {
    if (!enabled) return;
    final err = AuthValidator.validateEmail(email);
    if (err != null) throw ArgumentError(err);
    await _client.sendEmailOtp(email.trim());
  }

  Future<AuthSnapshot> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    if (!enabled) return const AuthSnapshot.disabled();
    final emailErr = AuthValidator.validateEmail(email);
    if (emailErr != null) throw ArgumentError(emailErr);
    final otpErr = AuthValidator.validateOtp(code);
    if (otpErr != null) throw ArgumentError(otpErr);

    final user = await _client.verifyEmailOtp(
      email: email.trim(),
      code: code.trim(),
    );
    await _onSignedInMergeLocalData?.call(user);
    return AuthSnapshot.signedIn(user);
  }

  Future<AuthSnapshot> signInWithGoogle() async {
    if (!enabled) return const AuthSnapshot.disabled();
    final user = await _client.signInWithGoogle();
    await _onSignedInMergeLocalData?.call(user);
    return AuthSnapshot.signedIn(user);
  }

  Future<AuthSnapshot> signInWithApple() async {
    if (!enabled) return const AuthSnapshot.disabled();
    final user = await _client.signInWithApple();
    await _onSignedInMergeLocalData?.call(user);
    return AuthSnapshot.signedIn(user);
  }

  /// Signs out and clears the remote session token.
  /// Intentionally **keeps all local SQLite data** intact.
  Future<AuthSnapshot> signOut() async {
    if (!enabled) return const AuthSnapshot.disabled();
    await _client.signOut();
    return const AuthSnapshot.guest();
  }

  /// Deletes the remote account (cascading cloud data) and wipes local data.
  Future<AuthSnapshot> deleteAccount() async {
    if (!enabled) return const AuthSnapshot.disabled();
    await _client.deleteAccount();
    await _onDeleteLocalData?.call();
    return const AuthSnapshot.guest();
  }
}
