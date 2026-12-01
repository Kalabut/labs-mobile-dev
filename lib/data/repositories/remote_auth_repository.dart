import 'package:lab1_counter/data/dto/auth_response_dto.dart';
import 'package:lab1_counter/data/repositories/local_auth_repository.dart';
import 'package:lab1_counter/data/services/api_client.dart';
import 'package:lab1_counter/data/services/token_storage.dart';
import 'package:lab1_counter/domain/models/api_exception.dart';
import 'package:lab1_counter/domain/models/user_model.dart';
import 'package:lab1_counter/domain/repositories/i_auth_repository.dart';

class RemoteAuthRepository implements IAuthRepository {
  RemoteAuthRepository({
    required this._apiClient,
    required this._tokenStorage,
    required this._localCache,
  });

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  final LocalAuthRepository _localCache;

  @override
  Future<void> register(UserModel user) async {
    final data = await _apiClient.post(
      '/auth/register',
      data: {'name': user.name, 'email': user.email, 'password': user.password},
    );
    final dto = AuthResponseDto.fromJson(data as Map<String, dynamic>);
    await _tokenStorage.saveToken(dto.token);
    await _localCache.cacheUserProfile(dto.user);
  }

  @override
  Future<UserModel?> login(String email, String password) async {
    try {
      final data = await _apiClient.post(
        '/auth/login',
        data: {'email': email, 'password': password},
      );
      final dto = AuthResponseDto.fromJson(data as Map<String, dynamic>);
      await _tokenStorage.saveToken(dto.token);
      await _localCache.cacheUserProfile(dto.user);
      return dto.user;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final token = await _tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final data = await _apiClient.get('/auth/me') as Map<String, dynamic>;
      final userJson = data['user'] as Map<String, dynamic>;
      final user = UserModel(
        name: userJson['name'] as String,
        email: userJson['email'] as String,
        password: '',
      );
      await _localCache.cacheUserProfile(user);
      return user;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await logout();
        return null;
      }
      final cached = await _localCache.getCachedUserProfile();
      if (cached != null) {
        return cached;
      }
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    await _tokenStorage.clearToken();
    await _localCache.logout();
  }
}
