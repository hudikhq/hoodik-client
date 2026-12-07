import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/api/api_client.dart';
import 'package:hoodik_app/core/api/auth_client.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final List<_Reply> replies;
  int _index = 0;

  _RecordingAdapter(this.replies);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final captured = options.copyWith();
    if (requestStream != null) {
      final chunks = <int>[];
      await for (final c in requestStream) {
        chunks.addAll(c);
      }
      if (chunks.isNotEmpty) {
        captured.data = jsonDecode(utf8.decode(chunks));
      }
    }
    requests.add(captured);

    if (_index >= replies.length) {
      throw StateError('unexpected request to ${options.path}');
    }
    final reply = replies[_index++];
    return ResponseBody.fromBytes(
      reply.bytes,
      reply.statusCode,
      headers: reply.headers,
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Reply {
  final int statusCode;
  final List<int> bytes;
  final Map<String, List<String>> headers;

  _Reply(this.statusCode, this.bytes, this.headers);

  factory _Reply.json(Map<String, dynamic> body, {int status = 200}) {
    return _Reply(status, utf8.encode(jsonEncode(body)), {
      'content-type': ['application/json'],
    });
  }
}

({Dio dio, _RecordingAdapter adapter}) _buildDio(List<_Reply> replies) {
  final adapter = _RecordingAdapter(replies);
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://example.test',
      headers: {'Content-Type': 'application/json'},
    ),
  );
  dio.httpClientAdapter = adapter;
  return (dio: dio, adapter: adapter);
}

Map<String, dynamic> _body(RequestOptions request) {
  final data = request.data;
  expect(data, isA<Map>());
  return (data as Map).cast<String, dynamic>();
}

void main() {
  const args = (
    fingerprint: 'fp',
    signature: 'sig',
    timestamp: 1700000000,
    nonce: 'abc',
  );

  Map<String, dynamic> okBody() => {
    'user': {'id': 'u1', 'email': 'user@test.io'},
    'session': {'expires_at': 2000000000},
  };

  group('AuthClient.signatureLogin token field', () {
    test('omits token when the caller has none', () async {
      final env = _buildDio([_Reply.json(okBody())]);
      await AuthClient(env.dio).signatureLogin(
        fingerprint: args.fingerprint,
        signature: args.signature,
        timestamp: args.timestamp,
        nonce: args.nonce,
      );

      expect(_body(env.adapter.requests.single).containsKey('token'), isFalse);
    });

    test('omits a blank token', () async {
      final env = _buildDio([_Reply.json(okBody())]);
      await AuthClient(env.dio).signatureLogin(
        fingerprint: args.fingerprint,
        signature: args.signature,
        timestamp: args.timestamp,
        nonce: args.nonce,
        token: '   ',
      );

      expect(_body(env.adapter.requests.single).containsKey('token'), isFalse);
    });

    test('sends a trimmed token when the user typed one', () async {
      final env = _buildDio([_Reply.json(okBody())]);
      await AuthClient(env.dio).signatureLogin(
        fingerprint: args.fingerprint,
        signature: args.signature,
        timestamp: args.timestamp,
        nonce: args.nonce,
        token: ' 123456 ',
      );

      final body = _body(env.adapter.requests.single);
      expect(body['fingerprint'], 'fp');
      expect(body['signature'], 'sig');
      expect(body['timestamp'], 1700000000);
      expect(body['nonce'], 'abc');
      expect(body['token'], '123456');
    });
  });

  group('401 on /api/auth/signature', () {
    test('does not refresh and retry the same challenge', () async {
      final adapter = _RecordingAdapter([
        _Reply.json({'message': 'two_factor_required'}, status: 401),
        // A refresh-retry would consume this and hide the 401.
        _Reply.json(okBody()),
      ]);
      final client = ApiClient.createTemporary(baseUrl: 'https://example.test');
      client.dio.httpClientAdapter = adapter;

      await expectLater(
        client.auth.signatureLogin(
          fingerprint: 'fp',
          signature: 'sig',
          timestamp: 1,
          nonce: 'nonce-1',
        ),
        throwsA(isA<DioException>()),
      );

      expect(adapter.requests.map((r) => r.path).toList(), [
        '/api/auth/signature',
      ]);
    });
  });
}
