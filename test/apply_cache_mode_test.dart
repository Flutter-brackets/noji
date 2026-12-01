import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noji/features/webview/data/webview_settings.dart';

class _StubController implements InAppWebViewController {
  InAppWebViewSettings? lastSettings;
  int callCount = 0;

  @override
  Future<void> setSettings({required InAppWebViewSettings settings}) async {
    callCount++;
    lastSettings = settings;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  void usePlatform(TargetPlatform platform) {
    debugDefaultTargetPlatformOverride = platform;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
  }

  group('WebviewSettings.applyCacheMode', () {
    test('is a no-op on iOS', () async {
      usePlatform(TargetPlatform.iOS);
      final _StubController ctrl = _StubController();
      await WebviewSettings.applyCacheMode(
        ctrl,
        CacheMode.LOAD_CACHE_ELSE_NETWORK,
      );
      expect(ctrl.callCount, 0);
      expect(ctrl.lastSettings, isNull);
    });

    test('sends full Android phone settings with updated cacheMode', () async {
      usePlatform(TargetPlatform.android);
      final _StubController ctrl = _StubController();
      await WebviewSettings.applyCacheMode(
        ctrl,
        CacheMode.LOAD_CACHE_ELSE_NETWORK,
      );
      expect(ctrl.callCount, 1);
      final InAppWebViewSettings s = ctrl.lastSettings!;
      expect(s.cacheMode, CacheMode.LOAD_CACHE_ELSE_NETWORK);
      expect(s.useShouldOverrideUrlLoading, isTrue);
      expect(s.thirdPartyCookiesEnabled, isTrue);
      expect(s.userAgent, contains('Android'));
      expect(s.userAgent, contains('NojiApp/1.0'));
      expect(s.applicationNameForUserAgent, isNull);
    });

    test('preserves Android tablet null userAgent on cacheMode update',
        () async {
      usePlatform(TargetPlatform.android);
      final _StubController ctrl = _StubController();
      await WebviewSettings.applyCacheMode(
        ctrl,
        CacheMode.LOAD_DEFAULT,
        isTablet: true,
      );
      final InAppWebViewSettings s = ctrl.lastSettings!;
      expect(s.cacheMode, CacheMode.LOAD_DEFAULT);
      expect(s.userAgent, isNull);
      expect(s.useShouldOverrideUrlLoading, isTrue);
      expect(s.applicationNameForUserAgent, isNull);
    });
  });
}
