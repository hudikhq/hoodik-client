import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoodik_app/core/services/app_update.dart';
import 'package:hoodik_app/core/services/latest_release.dart';

class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this._reply);
  final FutureOr<ResponseBody> Function(RequestOptions) _reply;

  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _reply(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromBytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {
      'content-type': ['application/json'],
    },
  );
}

Dio _dioWith(_ScriptedAdapter adapter) {
  final dio = Dio();
  dio.httpClientAdapter = adapter;
  return dio;
}

Map<String, dynamic> _lookup(String version, {String? trackViewUrl}) => {
  'resultCount': 1,
  'results': [
    {'version': version, 'trackViewUrl': ?trackViewUrl},
  ],
};

void main() {
  group('AppStoreVersionFetcher', () {
    test('parses version and trackViewUrl from a lookup response', () async {
      final adapter = _ScriptedAdapter(
        (_) => _jsonBody(
          _lookup('2.0.1', trackViewUrl: 'https://apps.apple.com/app/id123'),
        ),
      );
      final fetcher = AppStoreVersionFetcher(dio: _dioWith(adapter));

      final result = await fetcher.fetch();

      expect(result, isNotNull);
      expect(result!.version, '2.0.1');
      expect(result.storeUrl, 'https://apps.apple.com/app/id123');
    });

    test('queries the iTunes lookup endpoint with the bundle id', () async {
      final adapter = _ScriptedAdapter((_) => _jsonBody(_lookup('1.0.0')));
      final fetcher = AppStoreVersionFetcher(dio: _dioWith(adapter));

      await fetcher.fetch();

      final uri = adapter.requests.single.uri;
      expect(uri.path, '/lookup');
      expect(uri.host, 'itunes.apple.com');
      expect(uri.queryParameters['bundleId'], 'com.hudikhq.hoodik');
    });

    test('empty storeUrl when trackViewUrl is absent', () async {
      final adapter = _ScriptedAdapter((_) => _jsonBody(_lookup('3.1.4')));
      final fetcher = AppStoreVersionFetcher(dio: _dioWith(adapter));

      final result = await fetcher.fetch();
      expect(result!.version, '3.1.4');
      expect(result.storeUrl, '');
    });

    test('returns null when results is empty (app not found)', () async {
      final adapter = _ScriptedAdapter(
        (_) => _jsonBody({'resultCount': 0, 'results': <dynamic>[]}),
      );
      final fetcher = AppStoreVersionFetcher(dio: _dioWith(adapter));

      expect(await fetcher.fetch(), isNull);
    });

    test('returns null on non-200 status', () async {
      final adapter = _ScriptedAdapter(
        (_) => _jsonBody({'results': <dynamic>[]}, status: 503),
      );
      final fetcher = AppStoreVersionFetcher(dio: _dioWith(adapter));

      expect(await fetcher.fetch(), isNull);
    });

    test('returns null when version is missing', () async {
      final adapter = _ScriptedAdapter(
        (_) => _jsonBody({
          'resultCount': 1,
          'results': [
            {'trackViewUrl': 'https://apps.apple.com/app/id123'},
          ],
        }),
      );
      final fetcher = AppStoreVersionFetcher(dio: _dioWith(adapter));

      expect(await fetcher.fetch(), isNull);
    });

    test('returns null when version is the wrong type', () async {
      final adapter = _ScriptedAdapter(
        (_) => _jsonBody({
          'resultCount': 1,
          'results': [
            {'version': 201},
          ],
        }),
      );
      final fetcher = AppStoreVersionFetcher(dio: _dioWith(adapter));

      expect(await fetcher.fetch(), isNull);
    });

    test('returns null on transport failure', () async {
      final adapter = _ScriptedAdapter(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'no network',
        ),
      );
      final fetcher = AppStoreVersionFetcher(dio: _dioWith(adapter));

      expect(await fetcher.fetch(), isNull);
    });

    test('returns null when the body is not a JSON object', () async {
      final adapter = _ScriptedAdapter(
        (_) => ResponseBody.fromBytes(
          utf8.encode('[]'),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        ),
      );
      final fetcher = AppStoreVersionFetcher(dio: _dioWith(adapter));

      expect(await fetcher.fetch(), isNull);
    });
  });

  group('appUpdateAvailable', () {
    const store = AppStoreVersion(version: '2.0.1', storeUrl: '');

    test('true when the store version is strictly newer', () {
      expect(appUpdateAvailable(current: '2.0.0', store: store), isTrue);
    });

    test('false when running the same version as the store', () {
      expect(appUpdateAvailable(current: '2.0.1', store: store), isFalse);
    });

    test('false when running ahead of the store (unreleased build)', () {
      expect(appUpdateAvailable(current: '2.1.0', store: store), isFalse);
    });

    test('false when the running version is unknown', () {
      expect(appUpdateAvailable(current: null, store: store), isFalse);
    });

    test('false when the store version is unknown (Android / offline)', () {
      expect(appUpdateAvailable(current: '2.0.0', store: null), isFalse);
    });
  });

  group('shouldUsePlayInAppUpdates', () {
    test('true for a Play install with Play Store and Play Services', () {
      expect(
        shouldUsePlayInAppUpdates(
          installerStore: kGooglePlayInstallerStore,
          playStoreAvailable: true,
          playServicesAvailable: true,
        ),
        isTrue,
      );
    });

    test('false when the Play Store package is missing', () {
      expect(
        shouldUsePlayInAppUpdates(
          installerStore: kGooglePlayInstallerStore,
          playStoreAvailable: false,
          playServicesAvailable: true,
        ),
        isFalse,
      );
    });

    test('false when Play Services are missing', () {
      expect(
        shouldUsePlayInAppUpdates(
          installerStore: kGooglePlayInstallerStore,
          playStoreAvailable: true,
          playServicesAvailable: false,
        ),
        isFalse,
      );
    });

    for (final installer in <String?>[
      null,
      '',
      'com.android.packageinstaller',
      'com.google.android.packageinstaller',
      'com.android.shell',
      'org.fdroid.fdroid',
      'com.amazon.venezia',
    ]) {
      final label = switch (installer) {
        null => 'null',
        '' => 'empty',
        final name => name,
      };
      test('false for installer $label even when Play is available', () {
        expect(
          shouldUsePlayInAppUpdates(
            installerStore: installer,
            playStoreAvailable: true,
            playServicesAvailable: true,
          ),
          isFalse,
        );
      });
    }
  });

  group('fetchLatestGitHubClientVersion', () {
    test(
      'fetches hudikhq/hoodik-client latest release and strips +build metadata',
      () async {
        final adapter = _ScriptedAdapter(
          (_) => _jsonBody({
            'tag_name': 'v2.6.5+75',
            'html_url':
                'https://github.com/hudikhq/hoodik-client/releases/tag/v2.6.5+75',
          }),
        );
        final fetcher = LatestReleaseFetcher(dio: _dioWith(adapter));

        final result = await fetchLatestGitHubClientVersion(fetcher: fetcher);

        expect(result, isNotNull);
        expect(result!.version, '2.6.5');
        expect(
          result.storeUrl,
          'https://github.com/hudikhq/hoodik-client/releases/tag/v2.6.5+75',
        );
        expect(
          adapter.requests.single.uri.toString(),
          'https://api.github.com/repos/hudikhq/hoodik-client/releases/latest',
        );
      },
    );

    test('falls back to releases page URL when html_url is absent', () async {
      final adapter = _ScriptedAdapter(
        (_) => _jsonBody({'tag_name': 'v2.6.5'}),
      );
      final fetcher = LatestReleaseFetcher(dio: _dioWith(adapter));

      final result = await fetchLatestGitHubClientVersion(fetcher: fetcher);

      expect(result, isNotNull);
      expect(result!.version, '2.6.5');
      expect(result.storeUrl, kClientGitHubReleasesUrl);
    });

    test('returns null when GitHub is unreachable', () async {
      final adapter = _ScriptedAdapter(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );
      final fetcher = LatestReleaseFetcher(dio: _dioWith(adapter));

      expect(await fetchLatestGitHubClientVersion(fetcher: fetcher), isNull);
    });
  });

  group('resolveLatestAppVersion', () {
    const appleVersion = AppStoreVersion(
      version: '2.6.5',
      storeUrl: 'https://apps.apple.com/app/id123',
    );
    const githubVersion = AppStoreVersion(
      version: '2.6.5',
      storeUrl:
          'https://github.com/hudikhq/hoodik-client/releases/tag/v2.6.5+75',
    );

    test('queries App Store on Apple platforms', () async {
      var playChecked = false;
      var githubCalled = false;
      final res = await resolveLatestAppVersion(
        isApple: true,
        isAndroid: false,
        playUpdatesAllowed: () async {
          playChecked = true;
          return false;
        },
        fetchAppStore: () async => appleVersion,
        fetchGitHubRelease: () async {
          githubCalled = true;
          return githubVersion;
        },
      );
      expect(res, same(appleVersion));
      expect(playChecked, isFalse);
      expect(githubCalled, isFalse);
    });

    test(
      'returns null on Play-installed Android without hitting GitHub',
      () async {
        var githubCalled = false;
        final res = await resolveLatestAppVersion(
          isApple: false,
          isAndroid: true,
          playUpdatesAllowed: () async => true,
          fetchAppStore: () async => appleVersion,
          fetchGitHubRelease: () async {
            githubCalled = true;
            return githubVersion;
          },
        );
        expect(res, isNull);
        expect(githubCalled, isFalse);
      },
    );

    test('falls back to GitHub Releases on non-Play Android', () async {
      var appStoreCalled = false;
      final res = await resolveLatestAppVersion(
        isApple: false,
        isAndroid: true,
        playUpdatesAllowed: () async => false,
        fetchAppStore: () async {
          appStoreCalled = true;
          return appleVersion;
        },
        fetchGitHubRelease: () async => githubVersion,
      );
      expect(res, same(githubVersion));
      expect(appStoreCalled, isFalse);
    });

    test('returns null on unsupported platforms', () async {
      final res = await resolveLatestAppVersion(
        isApple: false,
        isAndroid: false,
        playUpdatesAllowed: () async => false,
        fetchAppStore: () async => appleVersion,
        fetchGitHubRelease: () async => githubVersion,
      );
      expect(res, isNull);
    });
  });
}
