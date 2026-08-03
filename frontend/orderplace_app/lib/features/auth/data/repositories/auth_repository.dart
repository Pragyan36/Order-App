import '../../../../core/models/models.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepository {
  AuthRepository(this._remote, this._local);

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final auth = await _remote.login(email: email, password: password);
    await _local.saveAuth(auth);
    return auth.user;
  }

  Future<UserModel> register({
    required String email,
    required String password,
    required String firstName,
    String? lastName,
  }) async {
    final auth = await _remote.register(
      email: email,
      password: password,
      firstName: firstName,
      lastName: lastName,
    );
    await _local.saveAuth(auth);
    return auth.user;
  }

  Future<UserModel> guestLogin({required String firstName}) async {
    final auth = await _remote.guestLogin(firstName: firstName);
    await _local.saveAuth(auth);
    return auth.user;
  }

  Future<void> logout() => _local.clearAuth();

  Future<bool> isOnboardingComplete() => _local.isOnboardingComplete();

  Future<void> completeOnboarding() => _local.setOnboardingComplete();

  Future<String?> getAccessToken() => _local.getAccessToken();

  Future<String?> getUserRole() => _local.getUserRole();

  Future<String?> getRestaurantId() => _local.getRestaurantId();

  Future<UserModel?> getStoredUser() => _local.getStoredUser();
}
