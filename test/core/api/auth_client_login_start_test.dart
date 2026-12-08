import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/auth_client.dart';
import 'package:hoodik_app/core/auth/login_errors.dart';

class _ScriptedDio extends Fake implements Dio {
  _ScriptedDio({required this.statusCode, this.body});

  final int statusCode;
  final Object? body;

  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final request = RequestOptions(path: path);
    if (statusCode < 200 || statusCode >= 300) {
      throw DioException(
        requestOptions: request,
        response: Response<T>(
          requestOptions: request,
          statusCode: statusCode,
          data: body as T?,
        ),
      );
    }
    return Response<T>(
      requestOptions: request,
      statusCode: statusCode,
      data: body as T?,
    );
  }
}

void main() {
  const email = 'user@example.com';
  const request = 'credential-request';

  test('a 404 is a typed error, not a password login', () async {
    final client = AuthClient(_ScriptedDio(statusCode: 404));

    await expectLater(
      client.loginStart(email: email, credentialRequest: request),
      throwsA(isA<SecureSignInUnsupported>()),
    );
  });

  test('a non-map body is a typed error', () async {
    final client = AuthClient(_ScriptedDio(statusCode: 200, body: 'nope'));

    await expectLater(
      client.loginStart(email: email, credentialRequest: request),
      throwsA(isA<SecureSignInUnsupported>()),
    );
  });

  test('any other HTTP error is left as a DioException', () async {
    final client = AuthClient(_ScriptedDio(statusCode: 500));

    await expectLater(
      client.loginStart(email: email, credentialRequest: request),
      throwsA(isA<DioException>()),
    );
  });

  test('a map body is returned as-is', () async {
    final client = AuthClient(
      _ScriptedDio(
        statusCode: 200,
        body: {'method': 'opaque', 'login_id': 'abc'},
      ),
    );

    final body = await client.loginStart(
      email: email,
      credentialRequest: request,
    );

    expect(body['method'], 'opaque');
    expect(body['login_id'], 'abc');
  });
}
