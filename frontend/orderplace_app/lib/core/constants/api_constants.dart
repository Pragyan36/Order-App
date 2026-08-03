class ApiConstants {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000/api/v1',
  );

  static const socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: 'http://localhost:3000/orders',
  );

  static const connectTimeout = Duration(seconds: 30);
  static const receiveTimeout = Duration(seconds: 30);
}

class StorageKeys {
  static const accessToken = 'access_token';
  static const refreshToken = 'refresh_token';
  static const userRole = 'user_role';
  static const userId = 'user_id';
  static const userFirstName = 'user_first_name';
  static const userEmail = 'user_email';
  static const restaurantId = 'restaurant_id';
  static const branchId = 'branch_id';
  static const onboardingComplete = 'onboarding_complete';
  static const tableId = 'table_id';
  static const tableQrCode = 'table_qr_code';
}
