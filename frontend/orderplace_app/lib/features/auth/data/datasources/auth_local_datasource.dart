import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/models/models.dart';

class AuthLocalDataSource {
  AuthLocalDataSource(this._storage, this._prefs);

  final FlutterSecureStorage _storage;
  final SharedPreferences _prefs;

  Future<void> saveAuth(AuthResponse auth) async {
    await _storage.write(
      key: StorageKeys.accessToken,
      value: auth.accessToken,
    );
    await _storage.write(
      key: StorageKeys.refreshToken,
      value: auth.refreshToken,
    );
    await _storage.write(key: StorageKeys.userId, value: auth.user.id);
    await _storage.write(
      key: StorageKeys.userFirstName,
      value: auth.user.firstName,
    );
    if (auth.user.email != null) {
      await _storage.write(
        key: StorageKeys.userEmail,
        value: auth.user.email,
      );
    }
    await _storage.write(
      key: StorageKeys.userRole,
      value: roleToApiString(auth.user.role),
    );
    if (auth.user.restaurantId != null) {
      await _storage.write(
        key: StorageKeys.restaurantId,
        value: auth.user.restaurantId,
      );
    }
    if (auth.user.branchId != null) {
      await _storage.write(
        key: StorageKeys.branchId,
        value: auth.user.branchId,
      );
    }
  }

  Future<String?> getUserId() => _storage.read(key: StorageKeys.userId);

  Future<UserModel?> getStoredUser() async {
    final userId = await getUserId();
    final role = await getUserRole();
    if (userId == null || role == null) return null;

    return UserModel(
      id: userId,
      firstName:
          await _storage.read(key: StorageKeys.userFirstName) ?? 'User',
      email: await _storage.read(key: StorageKeys.userEmail),
      role: userRoleFromString(role),
      restaurantId: await getRestaurantId(),
      branchId: await _storage.read(key: StorageKeys.branchId),
    );
  }

  Future<String?> getAccessToken() =>
      _storage.read(key: StorageKeys.accessToken);

  Future<String?> getRestaurantId() =>
      _storage.read(key: StorageKeys.restaurantId);

  Future<String?> getUserRole() => _storage.read(key: StorageKeys.userRole);

  Future<bool> isOnboardingComplete() async =>
      _prefs.getBool(StorageKeys.onboardingComplete) ?? false;

  Future<void> setOnboardingComplete() =>
      _prefs.setBool(StorageKeys.onboardingComplete, true);

  Future<void> saveTableSession({
    required String tableId,
    required String qrCode,
  }) async {
    await _storage.write(key: StorageKeys.tableId, value: tableId);
    await _storage.write(key: StorageKeys.tableQrCode, value: qrCode);
  }

  Future<void> clearAuth() => _storage.deleteAll();
}
