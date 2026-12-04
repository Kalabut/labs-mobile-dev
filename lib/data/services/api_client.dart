import 'package:dio/dio.dart';
import 'package:lab1_counter/data/services/token_storage.dart';
import 'package:lab1_counter/domain/models/api_exception.dart';

class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    String baseUrl = defaultBaseUrl,
  }) : _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: const Duration(seconds: 4),
           receiveTimeout: const Duration(seconds: 4),
           sendTimeout: const Duration(seconds: 4),
           headers: const {'Content-Type': 'application/json'},
         ),
       ) {
    _dio.interceptors.add(AuthInterceptor(tokenStorage));
  }

  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  final Dio _dio;

  Future<dynamic> get(String path) => _request(() => _dio.get<dynamic>(path));

  Future<dynamic> post(String path, {Object? data}) =>
      _request(() => _dio.post<dynamic>(path, data: data));

  Future<dynamic> put(String path, {Object? data}) =>
      _request(() => _dio.put<dynamic>(path, data: data));

  Future<dynamic> delete(String path) =>
      _request(() => _dio.delete<dynamic>(path));

  Future<dynamic> _request(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      return response.data;
    } on DioException catch (error) {
      throw _mapError(error);
    } on FormatException {
      throw const ApiException('Сервер повернув некоректний формат даних.');
    }
  }

  ApiException _mapError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return const ApiException(
          'Немає звʼязку із сервером. Перевірте мережу.',
          isNetworkError: true,
        );
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        final serverMsg = _extractMessage(error.response?.data);
        return ApiException(
          serverMsg ?? _fallbackMessage(status),
          statusCode: status,
        );
      case DioExceptionType.cancel:
        return const ApiException('Запит було скасовано.');
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const ApiException(
          'Мережева помилка під час звернення до API.',
          isNetworkError: true,
        );
    }
  }

  String? _extractMessage(dynamic data) {
    if (data is Map<String, dynamic> && data['message'] is String) {
      return data['message'] as String;
    }
    return null;
  }

  String _fallbackMessage(int? status) => switch (status) {
    400 => 'Некоректні дані запиту (400).',
    401 => 'Помилка авторизації. Увійдіть повторно (401).',
    404 => 'Запитаний ресурс не знайдено (404).',
    409 => 'Конфлікт даних на сервері (409).',
    final code? when code >= 500 => 'Внутрішня помилка сервера ($code).',
    _ => 'Неочікувана відповідь сервера (${status ?? 'unknown'}).',
  };
}
