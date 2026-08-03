import '../../../../core/models/models.dart';
import '../../../../core/network/api_client.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);

  final ApiClient _client;

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    return AuthResponse.fromJson(
      response.data is Map && response.data.containsKey('data')
          ? response.data['data'] as Map<String, dynamic>
          : response.data as Map<String, dynamic>,
    );
  }

  Future<AuthResponse> register({
    required String email,
    required String password,
    required String firstName,
    String? lastName,
  }) async {
    final response = await _client.post(
      '/auth/register',
      data: {
        'email': email,
        'password': password,
        'firstName': firstName,
        'lastName': lastName,
      },
    );
    return AuthResponse.fromJson(
      response.data is Map && response.data.containsKey('data')
          ? response.data['data'] as Map<String, dynamic>
          : response.data as Map<String, dynamic>,
    );
  }

  Future<AuthResponse> guestLogin({required String firstName}) async {
    final response = await _client.post(
      '/auth/guest',
      data: {'firstName': firstName},
    );
    return AuthResponse.fromJson(
      response.data is Map && response.data.containsKey('data')
          ? response.data['data'] as Map<String, dynamic>
          : response.data as Map<String, dynamic>,
    );
  }
}
