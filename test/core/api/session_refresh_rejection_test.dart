import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/api_client.dart';

DioException _err(DioExceptionType type, {int? status}) {
  final req = RequestOptions(path: '/api/auth/refresh');
  return DioException(
    requestOptions: req,
    type: type,
    response: status == null
        ? null
        : Response<void>(requestOptions: req, statusCode: status),
  );
}

void main() {
  test('401 and 403 end the session', () {
    expect(
      ApiClient.isSessionRejection(
        _err(DioExceptionType.badResponse, status: 401),
      ),
      isTrue,
    );
    expect(
      ApiClient.isSessionRejection(
        _err(DioExceptionType.badResponse, status: 403),
      ),
      isTrue,
    );
  });

  test('network failures and server errors do not end the session', () {
    expect(
      ApiClient.isSessionRejection(_err(DioExceptionType.connectionError)),
      isFalse,
    );
    expect(
      ApiClient.isSessionRejection(_err(DioExceptionType.connectionTimeout)),
      isFalse,
    );
    expect(
      ApiClient.isSessionRejection(
        _err(DioExceptionType.badResponse, status: 502),
      ),
      isFalse,
    );
    expect(ApiClient.isSessionRejection(StateError('x')), isFalse);
  });
}
