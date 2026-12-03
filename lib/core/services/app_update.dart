import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'server_version.dart';

/// The version currently live on the App Store for a bundle id, plus a deep
/// link to its store page. Read from Apple's public iTunes lookup endpoint.
class AppStoreVersion {
  final String version;
  final String storeUrl;

  const AppStoreVersion({required this.version, required this.storeUrl});

  @override
  String toString() => 'AppStoreVersion(version=$version, storeUrl=$storeUrl)';
}

/// Reads the latest published App Store version from Apple's iTunes lookup
/// API. Returns `null` on any failure — callers MUST treat `null` as "we
/// don't know" and never as grounds to nudge (same stance as
/// [LatestReleaseFetcher]).
///
/// A dedicated [Dio] keeps Hoodik session cookies and the server base URL off
/// itunes.apple.com. Tests inject their own client.
class AppStoreVersionFetcher {
  final Dio _dio;

  AppStoreVersionFetcher({Dio? dio}) : _dio = dio ?? _defaultClient();

  static Dio _defaultClient() => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      responseType: ResponseType.json,
    ),
  );

  Future<AppStoreVersion?> fetch({
    String bundleId = 'com.hudikhq.hoodik',
  }) async {
    try {
      final resp = await _dio.get<dynamic>(
        'https://itunes.apple.com/lookup',
        queryParameters: {'bundleId': bundleId},
      );
      if (resp.statusCode != 200) return null;
      final data = resp.data;
      if (data is! Map) return null;
      final results = data['results'];
      if (results is! List || results.isEmpty) return null;
      final first = results.first;
      if (first is! Map) return null;
      final version = first['version'];
      if (version is! String || version.trim().isEmpty) return null;
      final storeUrl = first['trackViewUrl'];
      return AppStoreVersion(
        version: version.trim(),
        storeUrl: storeUrl is String ? storeUrl : '',
      );
    } catch (_) {
      return null;
    }
  }
}

/// True only when we know both the running version and the store version and
/// the store is strictly newer. A `null` on either side means "we don't know"
/// so we stay quiet — the same no-guesswork rule the outdated-server banner
/// follows. On Android [store] is always null (Play drives its own flow), so
/// this banner is effectively Apple-only.
bool appUpdateAvailable({
  required String? current,
  required AppStoreVersion? store,
}) {
  if (current == null || store == null) return false;
  return compareSemver(current, store.version) < 0;
}

/// Installer package name for an app installed or updated by Google Play.
const String kGooglePlayInstallerStore = 'com.android.vending';

/// Whether the Play in-app update API may be called for this install.
///
/// True only when [installerStore] is [kGooglePlayInstallerStore] and both
/// the Play Store and Play Services are installed and enabled. Null, empty,
/// and any other installer are false, as is a device missing either package.
/// No platform check — callers resolve the inputs.
bool shouldUsePlayInAppUpdates({
  required String? installerStore,
  required bool playStoreAvailable,
  required bool playServicesAvailable,
}) {
  return installerStore == kGooglePlayInstallerStore &&
      playStoreAvailable &&
      playServicesAvailable;
}

const _playAvailabilityChannel = MethodChannel(
  'io.hoodik.app/play_availability',
);

/// Installer plus Play Store / Play Services availability. A missing channel,
/// a non-Android host, or any lookup error counts as Play unavailable so the
/// caller never touches the Play in-app update API.
Future<bool> _playInAppUpdatesAllowed() async {
  try {
    final installerStore = (await PackageInfo.fromPlatform()).installerStore;
    final availability = await _playAvailabilityChannel
        .invokeMapMethod<Object?, Object?>('isPlayAvailable');
    return shouldUsePlayInAppUpdates(
      installerStore: installerStore,
      playStoreAvailable: availability?['playStore'] == true,
      playServicesAvailable: availability?['playServices'] == true,
    );
  } catch (_) {
    return false;
  }
}

/// Starts Google Play's flexible in-app update when a newer build is live on
/// Play.
///
/// Play Core shows a blocking system dialog ("Get the app from Google Play")
/// when [InAppUpdate.checkForUpdate] runs on a sideload or a device without
/// Play, and that dialog is not a Dart exception. Returns `false` immediately,
/// without calling any [InAppUpdate] method, unless
/// [shouldUsePlayInAppUpdates] is true. Never throws. Returns `true` once the
/// update has finished downloading and is ready to install, so the caller can
/// offer the restart.
Future<bool> startPlayFlexibleUpdateIfAvailable() async {
  if (!Platform.isAndroid) return false;
  if (!await _playInAppUpdatesAllowed()) return false;
  try {
    final info = await InAppUpdate.checkForUpdate();
    if (info.updateAvailability != UpdateAvailability.updateAvailable) {
      return false;
    }
    if (!info.flexibleUpdateAllowed) return false;
    final result = await InAppUpdate.startFlexibleUpdate();
    return result == AppUpdateResult.success;
  } catch (_) {
    return false;
  }
}

/// Installs a flexible update that already finished downloading. Restarts the
/// app as part of the install; safe to call only after
/// [startPlayFlexibleUpdateIfAvailable] returned `true`.
Future<void> completePlayFlexibleUpdate() async {
  if (!Platform.isAndroid) return;
  try {
    await InAppUpdate.completeFlexibleUpdate();
  } catch (_) {}
}
