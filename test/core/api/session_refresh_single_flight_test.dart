import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hoodik_app/core/api/api_client.dart';

/// Holds every refresh open until the test releases it, so concurrent
/// callers genuinely overlap.
class _GatedAdapter implements HttpClientAdapter {
  int refreshCalls = 0;
  final gate = Completer<void>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/api/auth/refresh') refreshCalls++;
    await gate.future;
    return ResponseBody.fromBytes(
      utf8.encode(jsonEncode(<String, dynamic>{})),
      200,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('concurrent session refreshes share one request', () async {
    final client = ApiClient.createTemporary(baseUrl: 'https://example.test');
    final adapter = _GatedAdapter();
    client.dio.httpClientAdapter = adapter;

    final a = client.refreshOnce();
    final b = client.refreshOnce();
    final c = client.refreshOnce();
    expect(identical(a, b) && identical(b, c), isTrue);

    adapter.gate.complete();
    await Future.wait([a, b, c]);
    expect(adapter.refreshCalls, 1);

    // Once settled, the next refresh is a fresh request.
    await client.refreshOnce();
    expect(adapter.refreshCalls, 2);
  });
}
