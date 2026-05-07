import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../storage/secure_storage.dart';

const _baseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://nammahealth-worker.nammahealth.workers.dev');

final secureStorageProvider = Provider((_) => const FlutterSecureStorage());

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: _baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 60),
    headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
  ));

  // Request interceptor: attach Bearer token
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final storage = ref.read(secureStorageActionsProvider);
      final token = await storage.accessToken;
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    },
    onError: (e, handler) async {
      if (e.response?.statusCode == 401) {
        // Try refresh
        final storage = ref.read(secureStorageActionsProvider);
        final rt = await storage.refreshToken;
        if (rt != null) {
          try {
            final refreshDio = Dio(BaseOptions(baseUrl: _baseUrl));
            final res = await refreshDio.post('/api/v1/auth/refresh', data: {'refreshToken': rt});
            final data = res.data as Map<String, dynamic>;
            await storage.saveAuth(
              accessToken: data['accessToken'] as String,
              refreshToken: data['refreshToken'] as String,
              userId: data['userId'] as String? ?? '',
              phone: data['phone'] as String? ?? '',
              name: data['name'] as String? ?? '',
            );
            // Retry original request with new token using the local dio variable
            e.requestOptions.headers['Authorization'] = 'Bearer ${data['accessToken']}';
            final cloneReq = await dio.fetch(e.requestOptions);
            return handler.resolve(cloneReq);
          } catch (_) {
            await storage.clearAuth();
          }
        }
      }
      handler.next(e);
    },
  ));

  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.read(dioProvider)));

class ApiClient {
  final Dio _dio;
  ApiClient(this._dio);

  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? params}) =>
      _dio.get(path, queryParameters: params);

  Future<Response<dynamic>> post(String path, [dynamic data, Options? options]) =>
      _dio.post(path, data: data, options: options);

  Future<Response<dynamic>> patch(String path, [dynamic data]) =>
      _dio.patch(path, data: data);

  Future<Response<dynamic>> delete(String path) =>
      _dio.delete(path);
}
