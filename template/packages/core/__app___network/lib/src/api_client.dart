import 'package:dio/dio.dart';
import 'package:__app___core/__app___core.dart';
import 'package:__app___network/src/dio_failure_mapper.dart';

/// JSON décodé sous forme d'objet.
typedef Json = Map<String, dynamic>;

/// Client HTTP de __DISPLAY_NAME__.
///
/// Encapsule [Dio] et ne lève jamais d'exception réseau : chaque appel
/// renvoie un [Result] contenant soit le JSON, soit un [Failure].
class ApiClient {
  /// Crée un client à partir d'une instance [Dio] (injectable en test).
  new({required Dio dio}) : _dio = dio;

  /// Crée un client configuré pour l'API à [baseUrl].
  ///
  /// [userAgent] nomme l'app auprès de l'API. [timeout] borne la connexion,
  /// l'envoi du corps et la réception. [interceptors] s'ajoutent à la suite
  /// (authentification, journal…). [httpClientAdapter] remplace le
  /// transport HTTP, par exemple par un faux serveur dans les tests.
  factory create({
    required String baseUrl,
    String? userAgent,
    Duration timeout = const Duration(seconds: 15),
    List<Interceptor> interceptors = const [],
    HttpClientAdapter? httpClientAdapter,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: timeout,
        sendTimeout: timeout,
        receiveTimeout: timeout,
        contentType: Headers.jsonContentType,
        headers: {'User-Agent': ?userAgent},
      ),
    );
    if (httpClientAdapter != null) dio.httpClientAdapter = httpClientAdapter;
    dio.interceptors.addAll(interceptors);
    return ApiClient(dio: dio);
  }

  final Dio _dio;

  /// Effectue un `GET` et renvoie le corps JSON.
  Future<Result<Json>> getJson(String path, {Json? query}) {
    return _guard(() => _dio.get<Json>(path, queryParameters: query));
  }

  /// Effectue un `GET` dont la réponse est une liste JSON.
  Future<Result<List<Object?>>> getJsonList(String path, {Json? query}) async {
    try {
      final response = await _dio.get<List<Object?>>(
        path,
        queryParameters: query,
      );
      return Ok(response.data ?? const <Object?>[]);
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }

  /// Effectue un `POST` et renvoie le corps JSON.
  Future<Result<Json>> postJson(String path, {Object? body}) {
    return _guard(() => _dio.post<Json>(path, data: body));
  }

  /// Effectue un `PUT` et renvoie le corps JSON.
  Future<Result<Json>> putJson(String path, {Object? body}) {
    return _guard(() => _dio.put<Json>(path, data: body));
  }

  /// Effectue un `PATCH` et renvoie le corps JSON.
  Future<Result<Json>> patchJson(String path, {Object? body}) {
    return _guard(() => _dio.patch<Json>(path, data: body));
  }

  /// Effectue un `DELETE` et renvoie le corps JSON, vide sans corps (204).
  Future<Result<Json>> deleteJson(String path, {Object? body}) {
    return _guard(() => _dio.delete<Json>(path, data: body));
  }

  Future<Result<Json>> _guard(Future<Response<Json>> Function() request) async {
    try {
      final response = await request();
      return Ok(response.data ?? const <String, dynamic>{});
    } on DioException catch (error) {
      return Err(mapDioException(error));
    }
  }
}
