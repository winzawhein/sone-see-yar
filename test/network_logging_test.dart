import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/network/interceptors/logging_interceptor.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  late List<String> logs;
  late Dio dio;

  setUp(() {
    logs = [];
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1/'));
    dio.interceptors.add(LoggingInterceptor(log: logs.add));
  });

  tearDown(() => dio.close(force: true));

  test('logs endpoint, request and response', () async {
    dio.httpClientAdapter = _FakeAdapter(
      (_) => ResponseBody.fromString(
        '{"success":true,"data":{"id":1}}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );

    await dio.post('/listings', data: {'title': 'Bike'});

    final output = logs.join('\n');
    expect(output, contains('--> POST https://example.test/api/v1/listings'));
    expect(output, contains('"title": "Bike"'));
    expect(
      output,
      contains('<-- 200 POST https://example.test/api/v1/listings'),
    );
    expect(output, contains('"success": true'));
  });

  test('masks sensitive headers', () async {
    dio.httpClientAdapter = _FakeAdapter(
      (_) => ResponseBody.fromString('{}', 200),
    );

    await dio.get(
      '/me',
      options: Options(headers: {'Authorization': 'Bearer secret-token'}),
    );

    final output = logs.join('\n');
    expect(output, contains('Authorization: ***'));
    expect(output, isNot(contains('secret-token')));
  });

  test('logs error responses', () async {
    dio.httpClientAdapter = _FakeAdapter(
      (_) => ResponseBody.fromString(
        '{"success":false,"message":"Invalid"}',
        422,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );

    await expectLater(dio.get('/me'), throwsA(isA<DioException>()));

    final output = logs.join('\n');
    expect(output, contains('<-- 422 GET https://example.test/api/v1/me'));
    expect(output, contains('"message": "Invalid"'));
  });

  test('logs multipart fields and file names', () async {
    dio.httpClientAdapter = _FakeAdapter(
      (_) => ResponseBody.fromString('{}', 200),
    );

    await dio.post(
      '/me/avatar',
      data: FormData.fromMap({
        'name': 'shop',
        'avatar': MultipartFile.fromBytes([1, 2, 3], filename: 'avatar.png'),
      }),
    );

    final output = logs.join('\n');
    expect(output, contains('fields: {name: shop}'));
    expect(output, contains('avatar: avatar.png'));
  });
}
