import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:__app___core/__app___core.dart';
import 'package:__app___network/__app___network.dart';
import 'package:test/test.dart';

class _MockDio extends Mock implements Dio;

/// Un faux serveur qui garde les options de la dernière requête.
final class _Serveur implements HttpClientAdapter {
  RequestOptions? options;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    this.options = options;
    return ResponseBody.fromString(
      '{"ok": true}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _MockDio dio;
  late ApiClient client;
  final options = RequestOptions(path: '/x');
  final timeout = DioException(
    requestOptions: options,
    type: DioExceptionType.connectionTimeout,
  );

  setUp(() {
    dio = _MockDio();
    client = ApiClient(dio: dio);
  });

  group('ApiClient', () {
    test('getJson renvoie Ok avec le corps JSON', () async {
      when(
        () => dio.get<Json>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => Response(requestOptions: options, data: {'a': 1}),
      );

      expect(await client.getJson('/x'), const Ok<Json>({'a': 1}));
    });

    test('getJsonList : la liste, vide sans corps, Err sur échec', () async {
      when(
        () => dio.get<List<Object?>>(
          '/l',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => Response(requestOptions: options, data: [1, 'a']),
      );
      when(
        () => dio.get<List<Object?>>(
          '/vide',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => Response(requestOptions: options));
      when(
        () => dio.get<List<Object?>>(
          '/ko',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(timeout);

      expect(await client.getJsonList('/l'), const Ok<List<Object?>>([1, 'a']));
      expect(await client.getJsonList('/vide'), const Ok<List<Object?>>([]));
      expect(
        await client.getJsonList('/ko'),
        const Err<List<Object?>>(NetworkFailure()),
      );
    });

    test('post, put, patch et delete renvoient le corps, vide sans '
        'corps', () async {
      when(
        () => dio.post<Json>(any(), data: any(named: 'data')),
      ).thenAnswer((_) async => Response(requestOptions: options, data: {}));
      when(
        () => dio.put<Json>(any(), data: any(named: 'data')),
      ).thenAnswer(
        (_) async => Response(requestOptions: options, data: {'p': 1}),
      );
      when(
        () => dio.patch<Json>(any(), data: any(named: 'data')),
      ).thenAnswer(
        (_) async => Response(requestOptions: options, data: {'m': 2}),
      );
      when(
        () => dio.delete<Json>(any(), data: any(named: 'data')),
      ).thenAnswer((_) async => Response(requestOptions: options));

      expect(await client.postJson('/x', body: {'a': 1}), const Ok<Json>({}));
      expect(await client.putJson('/x'), const Ok<Json>({'p': 1}));
      expect(await client.patchJson('/x'), const Ok<Json>({'m': 2}));
      expect(await client.deleteJson('/x'), const Ok<Json>({}));
    });

    test('une exception Dio devient un Err, jamais une exception', () async {
      when(
        () => dio.post<Json>(any(), data: any(named: 'data')),
      ).thenThrow(timeout);

      expect(
        await client.postJson('/x'),
        const Err<Json>(NetworkFailure()),
      );
    });
  });

  test('ApiClient.create : URL de base, User-Agent et transport', () async {
    final serveur = _Serveur();
    final client = ApiClient.create(
      baseUrl: 'https://api.exemple.dev',
      userAgent: 'App/1.0.0 (ios 18)',
      httpClientAdapter: serveur,
    );

    final result = await client.getJson('/ping');

    expect(result, const Ok<Json>({'ok': true}));
    expect(serveur.options?.uri.toString(), 'https://api.exemple.dev/ping');
    expect(serveur.options?.headers['User-Agent'], 'App/1.0.0 (ios 18)');
  });
}
