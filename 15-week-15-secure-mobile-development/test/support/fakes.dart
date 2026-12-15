import 'package:secure_campus_notes/data/auth_repository.dart';
import 'package:secure_campus_notes/security/secure_token_store.dart';

class FakeTokenStore implements TokenStore {
  FakeTokenStore({this.access, this.refresh});

  String? access;
  String? refresh;

  String? get storedAccess => access;
  String? get storedRefresh => refresh;

  @override
  Future<void> save({required String access, required String refresh}) async {
    this.access = access;
    this.refresh = refresh;
  }

  @override
  Future<String?> readAccess() async => access;

  @override
  Future<String?> readRefresh() async => refresh;

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.accessToken = 'fake-access-token',
    this.refreshToken = 'fake-refresh-token',
  });

  String accessToken;
  String refreshToken;
  bool failRefresh = false;
  bool failRevoke = false;
  int loginCalls = 0;
  int refreshCalls = 0;
  int revokeCalls = 0;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    loginCalls += 1;
    return AuthSession(accessToken: accessToken, refreshToken: refreshToken);
  }

  @override
  Future<AuthSession> refresh(String refreshToken) async {
    refreshCalls += 1;
    if (failRefresh) {
      throw const AuthException('Refresh token sudah dicabut.');
    }
    return AuthSession(
      accessToken: '$accessToken-refreshed-$refreshCalls',
      refreshToken: '$refreshToken-rotated-$refreshCalls',
    );
  }

  @override
  Future<void> revoke(String refreshToken) async {
    revokeCalls += 1;
    if (failRevoke) {
      throw const AuthException('Server tidak dapat dijangkau.');
    }
  }
}
