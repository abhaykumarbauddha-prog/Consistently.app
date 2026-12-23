import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/auth_models.dart';

/// Compile-time flag provider (overridable in widget tests).
final Provider<bool> cloudSyncEnabledProvider = Provider<bool>(
  (Ref ref) => AuthFeatureFlags.enableCloudSync,
);

/// Current OS mapped to pure-Dart [AuthTargetOs] (overridable in tests).
final Provider<AuthTargetOs> authTargetOsProvider = Provider<AuthTargetOs>((
  Ref ref,
) {
  if (kIsWeb) return AuthTargetOs.web;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => AuthTargetOs.android,
    TargetPlatform.iOS => AuthTargetOs.ios,
    TargetPlatform.macOS => AuthTargetOs.macos,
    TargetPlatform.windows => AuthTargetOs.windows,
    TargetPlatform.linux => AuthTargetOs.linux,
    TargetPlatform.fuchsia => AuthTargetOs.linux,
  };
});

/// Safe default no-op client used when `ENABLE_CLOUD_SYNC=false`.
class NoopAuthClient implements AuthClient {
  const NoopAuthClient();

  @override
  AuthUser? get currentUser => null;

  @override
  Future<void> deleteAccount() async {}

  @override
  Future<void> sendEmailOtp(String email) async {}

  @override
  Future<AuthUser> signInWithApple() =>
      throw UnsupportedError('Cloud sync is disabled.');

  @override
  Future<AuthUser> signInWithGoogle() =>
      throw UnsupportedError('Cloud sync is disabled.');

  @override
  Future<void> signOut() async {}

  @override
  Future<AuthUser> verifyEmailOtp({
    required String email,
    required String code,
  }) => throw UnsupportedError('Cloud sync is disabled.');
}

final Provider<AuthClient> authClientProvider = Provider<AuthClient>(
  (Ref ref) => const NoopAuthClient(),
);

class AuthController extends Notifier<AuthSnapshot> {
  @override
  AuthSnapshot build() {
    final enabled = ref.watch(cloudSyncEnabledProvider);
    final client = ref.watch(authClientProvider);
    if (!enabled) return const AuthSnapshot.disabled();
    final existing = client.currentUser;
    if (existing == null) return const AuthSnapshot.guest();
    return AuthSnapshot.signedIn(existing);
  }

  AuthService get _service => AuthService(
    client: ref.read(authClientProvider),
    enabled: ref.read(cloudSyncEnabledProvider),
  );

  Future<void> sendEmailOtp(String email) => _service.sendEmailOtp(email);

  Future<void> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    state = await _service.verifyEmailOtp(email: email, code: code);
  }

  Future<void> signInWithGoogle() async {
    state = await _service.signInWithGoogle();
  }

  Future<void> signInWithApple() async {
    state = await _service.signInWithApple();
  }

  Future<void> signOut() async {
    state = await _service.signOut();
  }

  Future<void> deleteAccount() async {
    state = await _service.deleteAccount();
  }
}

final authStateProvider = NotifierProvider<AuthController, AuthSnapshot>(
  AuthController.new,
);
