import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noji/core/constants/app_constants.dart';
import 'package:noji/features/webview/data/url_handler_service.dart';
import 'package:noji/features/webview/data/webview_diagnostics.dart';
import 'package:noji/features/webview/presentation/widgets/diagnostics_hold_detector.dart';

void main() {
  group('UrlHandlerService.decideCreateWindow', () {
    test('loads internal hosts and subdomains in same WebView', () {
      for (final String url in const <String>[
        'https://sso.zid.store/auth/login',
        'https://cdn.zid.store/widget',
        'https://oauth.zid.sa/authorize',
        'https://nojiksa.com/checkout',
        'https://shop.nojiksa.com/cart',
      ]) {
        expect(
          UrlHandlerService.decideCreateWindow(url),
          WindowOpenDecision.loadInSameWebview,
        );
      }
    });

    test('opens external hosts externally and ignores empty URLs', () {
      expect(
        UrlHandlerService.decideCreateWindow('https://wa.me/966500000000'),
        WindowOpenDecision.openExternal,
      );
      expect(
        UrlHandlerService.decideCreateWindow('https://apple.com/support'),
        WindowOpenDecision.openExternal,
      );
      expect(UrlHandlerService.decideCreateWindow(null), WindowOpenDecision.ignore);
      expect(UrlHandlerService.decideCreateWindow('  '), WindowOpenDecision.ignore);
    });
  });

  group('WebviewDiagnostics and 3s hold detector', () {
    test('uses ENABLE_DIAGNOSTICS define, 60-event ring buffer, and sanitizes',
        () {
      expect(
        AppConstants.enableDiagnostics,
        const bool.fromEnvironment('ENABLE_DIAGNOSTICS'),
      );
      WebviewDiagnostics.clear();
      for (int i = 0; i < 65; i++) {
        WebviewDiagnostics.pushEventForTest('event-$i');
      }
      expect(WebviewDiagnostics.events.length, 60);
      expect(WebviewDiagnostics.events.first, 'event-5');
      expect(WebviewDiagnostics.events.last, 'event-64');
      expect(
        WebviewDiagnostics.sanitizeUrl(
          'https://sso.zid.store/auth/register?token=secret123&email=a@b.com',
        ),
        'https://sso.zid.store/auth/register?<redacted>',
      );
      expect(
        WebviewDiagnostics.sanitizeText('err https://zid.sa/cb?code=999 token=abc'),
        'err https://zid.sa/cb?<redacted> token=<redacted>',
      );
    });

    testWidgets('DiagnosticsHoldDetector triggers at 3s and suppresses tap',
        (WidgetTester tester) async {
      int held = 0, tapped = 0;
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox(
            width: 80,
            height: 48,
            child: DiagnosticsHoldDetector(
              onHold: () => held++,
              builder: (consume) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (!consume()) tapped++;
                },
                child: const Text('Account'),
              ),
            ),
          ),
        ),
      ));

      await tester.tap(find.text('Account'));
      await tester.pump();
      expect(held, 0);
      expect(tapped, 1);

      final TestGesture g = await tester.startGesture(tester.getCenter(find.text('Account')));
      await tester.pump(const Duration(milliseconds: 2900));
      expect(held, 0);
      await tester.pump(const Duration(milliseconds: 150));
      expect(held, 1);
      await g.up();
      await tester.pump();
      expect(tapped, 1);
    });
  });
}
