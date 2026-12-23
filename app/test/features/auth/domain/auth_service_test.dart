import 'package:consistently/features/auth/domain/auth_models.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuthClient implements AuthClient {
  AuthUser? user;
  int sendOtpCalls = 0;
  int verifyOtpCalls = 0;
  int googleCalls = 0;
  int appleCalls = 0;
  int signOutCalls = 0;
  int deleteCalls = 0;

  @override
  AuthUser? get currentUser => user;

  @override
  Future<void> sendEmailOtp(String email) async {
    sendOtpCalls++;
  }

  @override
  Future<AuthUser> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    verifyOtpCalls++;
    user = AuthUser(id: 'u-otp', email: email, displayName: 'Student');
    return user!;
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    googleCalls++;
    user = const AuthUser(
      id: 'u-google',
      email: 'student@example.com',
      displayName: 'Student',
      avatarUrl: 'https://example.invalid/avatar.png',
    );
    return user!;
  }

  @override
  Future<AuthUser> signInWithApple() async {
    appleCalls++;
    user = const AuthUser(
      id: 'u-apple',
      email: 'hidden@privaterelay.appleid.com',
      displayName: 'Student',
    );
    return user!;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    user = null;
  }

  @override
  Future<void> deleteAccount() async {
    deleteCalls++;
    user = null;
  }
}

void main() {
  test('disabled flag makes zero client calls and stays disabled', () async {
    final client = FakeAuthClient();
    final service = AuthService(client: client, enabled: false);

    expect(service.initialState().status, AuthStatus.disabled);
    await service.sendEmailOtp('a@b.com');
    await service.verifyEmailOtp(email: 'a@b.com', code: '123456');
    await service.signInWithGoogle();
    await service.signInWithApple();
    await service.signOut();
    await service.deleteAccount();

    expect(client.sendOtpCalls, 0);
    expect(client.verifyOtpCalls, 0);
    expect(client.googleCalls, 0);
    expect(client.appleCalls, 0);
    expect(client.signOutCalls, 0);
    expect(client.deleteCalls, 0);
  });

  test('email OTP sign-in validates input and invokes merge hook', () async {
    final client = FakeAuthClient();
    var merged = false;
    final service = AuthService(
      client: client,
      enabled: true,
      onSignedInMergeLocalData: (_) async => merged = true,
    );

    expect(service.initialState().status, AuthStatus.guest);
    await expectLater(service.sendEmailOtp('bad-email'), throwsArgumentError);
    await expectLater(
      service.verifyEmailOtp(email: 'a@b.com', code: '12'),
      throwsArgumentError,
    );

    await service.sendEmailOtp('student@example.com');
    final signed = await service.verifyEmailOtp(
      email: 'student@example.com',
      code: '123456',
    );
    expect(signed.isSignedIn, isTrue);
    expect(merged, isTrue);
    expect(client.sendOtpCalls, 1);
    expect(client.verifyOtpCalls, 1);
  });

  test(
    'signOut keeps local data; deleteAccount deletes cloud + local',
    () async {
      final client = FakeAuthClient();
      var localWiped = false;
      final service = AuthService(
        client: client,
        enabled: true,
        onDeleteLocalData: () async => localWiped = true,
      );

      await service.signInWithGoogle();
      final afterOut = await service.signOut();
      expect(afterOut.status, AuthStatus.guest);
      expect(localWiped, isFalse);

      await service.signInWithApple();
      final afterDel = await service.deleteAccount();
      expect(afterDel.status, AuthStatus.guest);
      expect(client.deleteCalls, 1);
      expect(localWiped, isTrue);
    },
  );

  test(
    'iOS always offers Apple whenever Google is offered (Guideline 4.8)',
    () {
      final ios = PlatformAuthCapability.forOs(AuthTargetOs.ios);
      expect(ios.offeredProviders, contains(AuthProviderKind.google));
      expect(ios.offeredProviders, contains(AuthProviderKind.apple));

      final android = PlatformAuthCapability.forOs(AuthTargetOs.android);
      expect(android.offeredProviders, contains(AuthProviderKind.google));
      expect(android.offeredProviders, isNot(contains(AuthProviderKind.apple)));
    },
  );
}
