import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noji/features/webview/data/webview_settings.dart';

void main() {
  group('WebviewSettings Tests', () {
    test('defaultSettings has all required common, android, and iOS flags', () {
      final InAppWebViewSettings s = WebviewSettings.defaultSettings;
      expect(s.cacheEnabled, isTrue);
      expect(s.domStorageEnabled, isTrue);
      expect(s.databaseEnabled, isTrue);
      expect(s.incognito, isFalse);
      expect(s.supportZoom, isFalse);
      expect(s.javaScriptEnabled, isTrue);
      expect(s.thirdPartyCookiesEnabled, isTrue);
      expect(s.cacheMode, equals(CacheMode.LOAD_DEFAULT));
      expect(s.hardwareAcceleration, isTrue);
      expect(s.useWideViewPort, isTrue);
      expect(s.loadWithOverviewMode, isTrue);
      expect(s.mixedContentMode, equals(MixedContentMode.MIXED_CONTENT_NEVER_ALLOW));
      expect(s.allowFileAccess, isFalse);
      expect(s.allowContentAccess, isFalse);
      expect(s.safeBrowsingEnabled, isTrue);
      expect(s.allowsInlineMediaPlayback, isTrue);
      expect(s.allowsBackForwardNavigationGestures, isTrue);
      expect(s.isFraudulentWebsiteWarningEnabled, isTrue);
      expect(s.sharedCookiesEnabled, isTrue);
      expect(s.javaScriptCanOpenWindowsAutomatically, isTrue);
      expect(s.limitsNavigationsToAppBoundDomains, isFalse);
      expect(s.contentBlockers, isEmpty);
    });

    test('offlineSettings switches cacheMode and preserves UA rules', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final InAppWebViewSettings offline = WebviewSettings.offlineSettings;
      expect(offline.cacheMode, equals(CacheMode.LOAD_CACHE_ELSE_NETWORK));
      expect(offline.cacheEnabled, isTrue);
      expect(offline.domStorageEnabled, isTrue);
      expect(offline.userAgent, isNull);
      expect(offline.applicationNameForUserAgent, contains('Safari/604.1'));
    });
  });

  group('WebviewSettings user agent', () {
    void usePlatform(TargetPlatform platform) {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
    }

    test('iOS phone keeps real UA, Safari tokens, and required iOS flags', () {
      usePlatform(TargetPlatform.iOS);
      final InAppWebViewSettings s = WebviewSettings.getSettings();
      expect(s.userAgent, isNull);
      expect(s.applicationNameForUserAgent, contains('Safari/604.1'));
      expect(s.applicationNameForUserAgent, startsWith('Version/'));
      expect(s.sharedCookiesEnabled, isTrue);
      expect(s.javaScriptCanOpenWindowsAutomatically, isTrue);
      expect(s.limitsNavigationsToAppBoundDomains, isFalse);
    });

    test('iPad keeps the real user agent too', () {
      usePlatform(TargetPlatform.iOS);
      final InAppWebViewSettings s = WebviewSettings.getSettings(isTablet: true);
      expect(s.userAgent, isNull);
      expect(s.applicationNameForUserAgent, contains('Safari/604.1'));
    });

    test('Android phone keeps custom UA and null applicationName', () {
      usePlatform(TargetPlatform.android);
      final InAppWebViewSettings s = WebviewSettings.getSettings();
      expect(s.userAgent, contains('Android'));
      expect(s.userAgent, contains('NojiApp/1.0'));
      expect(s.applicationNameForUserAgent, isNull);
    });

    test('Android tablet uses default UA and null applicationName', () {
      usePlatform(TargetPlatform.android);
      final InAppWebViewSettings s = WebviewSettings.getSettings(isTablet: true);
      expect(s.userAgent, isNull);
      expect(s.applicationNameForUserAgent, isNull);
    });
  });
}
