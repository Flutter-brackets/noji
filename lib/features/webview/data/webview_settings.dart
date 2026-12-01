import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

abstract final class WebviewSettings {
  static const String _androidPhoneUserAgent =
      'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/128.0.0.0 Mobile Safari/537.36 '
      'NojiApp/1.0';

  /// iOS: keep WebKit's real user agent and only append Safari tokens,
  /// so it stays consistent with the device (needed for Cloudflare Turnstile).
  static String _iosApplicationName() {
    if (kIsWeb) return 'Version/17.0 Safari/604.1';
    final RegExpMatch? m = RegExp(
      r'(\d+)\.(\d+)',
    ).firstMatch(Platform.operatingSystemVersion);
    final String version = m == null ? '17.0' : '${m.group(1)}.${m.group(2)}';
    return 'Version/$version Safari/604.1';
  }

  static InAppWebViewSettings getSettings({
    bool isTablet = false,
    CacheMode cacheMode = CacheMode.LOAD_DEFAULT,
  }) {
    final bool isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    return InAppWebViewSettings(
      // Common
      cacheEnabled: true,
      domStorageEnabled: true,
      databaseEnabled: true,
      incognito: false,
      supportZoom: false,
      javaScriptEnabled: true,
      thirdPartyCookiesEnabled: true,
      useShouldOverrideUrlLoading: true,
      mediaPlaybackRequiresUserGesture: false,
      // Android
      cacheMode: cacheMode,
      hardwareAcceleration: true,
      useWideViewPort: true,
      loadWithOverviewMode: true,
      mixedContentMode: MixedContentMode.MIXED_CONTENT_NEVER_ALLOW,
      allowFileAccess: false,
      allowContentAccess: false,
      safeBrowsingEnabled: true,
      // iOS
      allowsInlineMediaPlayback: true,
      allowsBackForwardNavigationGestures: true,
      isFraudulentWebsiteWarningEnabled: true,
      sharedCookiesEnabled: true,
      javaScriptCanOpenWindowsAutomatically: true,
      limitsNavigationsToAppBoundDomains: false,
      // User agent:
      // - iOS (phone and iPad): keep the real WebKit UA and append Safari tokens.
      // - Android tablets: default UA; Android phones: custom UA unchanged.
      userAgent: (isIOS || isTablet) ? null : _androidPhoneUserAgent,
      applicationNameForUserAgent: isIOS ? _iosApplicationName() : null,
    );
  }

  static InAppWebViewSettings get defaultSettings => getSettings();

  static InAppWebViewSettings get offlineSettings =>
      getSettings(cacheMode: CacheMode.LOAD_CACHE_ELSE_NETWORK);

  static Future<void> applyCacheMode(
    InAppWebViewController? controller,
    CacheMode mode, {
    bool isTablet = false,
  }) async {
    if (defaultTargetPlatform != TargetPlatform.android || controller == null) {
      return;
    }
    await controller.setSettings(
      settings: getSettings(isTablet: isTablet, cacheMode: mode),
    );
  }
}
