import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noji/features/webview/data/url_handler_service.dart';
import 'package:noji/features/webview/presentation/cubit/webview_cubit.dart';
import 'package:noji/features/webview/presentation/widgets/offline_view.dart';
import 'package:noji/features/webview/presentation/widgets/webview_status_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (MethodCall call) async => true,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      null,
    );
  });

  group('UrlHandlerService subdomains and redirects', () {
    test('treats zid/nojiksa domains and all subdomains as internal', () async {
      for (final String url in const <String>[
        'https://sso.zid.store/auth/login',
        'https://cdn.zid.store/assets/app.js',
        'https://zid.store/',
        'https://oauth.zid.sa/callback',
        'https://zid.sa/',
        'https://nojiksa.com/auth/callback',
        'https://shop.nojiksa.com/',
      ]) {
        expect(await UrlHandlerService.handleUrl(url), isTrue);
        final NavigationActionPolicy policy =
            await UrlHandlerService.resolvePolicy(NavigationAction(
          request: URLRequest(url: WebUri(url)), isForMainFrame: true,
        ));
        expect(policy, NavigationActionPolicy.ALLOW);
      }

      expect(await UrlHandlerService.handleUrl('https://evilzid.store/'), isFalse);
      expect(await UrlHandlerService.handleUrl('https://zid.sa.evil.com/'), isFalse);
      expect(
        await UrlHandlerService.resolvePolicy(NavigationAction(
          request: URLRequest(url: WebUri('https://wa.me/966500000000')),
          isForMainFrame: true,
        )),
        NavigationActionPolicy.CANCEL,
      );
      expect(
        await UrlHandlerService.resolvePolicy(NavigationAction(
          request: URLRequest(url: WebUri('https://challenges.cloudflare.com/turnstile')),
          isForMainFrame: false,
        )),
        NavigationActionPolicy.ALLOW,
      );
    });
  });

  group('Offline overlay preserves WebView stack and failedUrl retry', () {
    testWidgets('keeps child mounted and passes failedUrl to retry callback',
        (WidgetTester tester) async {
      final WebviewCubit cubit = WebviewCubit(reachabilityProbe: () async => false);
      addTearDown(cubit.close);
      const String failedUrl = 'https://sso.zid.store/auth/register?email=x';
      String? retriedUrl;

      await tester.pumpWidget(MaterialApp(
        home: BlocProvider<WebviewCubit>.value(
          value: cubit,
          child: Stack(children: <Widget>[
            const SizedBox(key: ValueKey<String>('webview-child')),
            WebviewStatusOverlay(onRetry: () {
              retriedUrl = cubit.state.failedUrl;
              cubit.setOffline(false);
            }),
          ]),
        ),
      ));

      cubit.onLoadStart(failedUrl);
      await cubit.handleReceivedError(
        url: failedUrl, isForMainFrame: true, errorType: WebResourceErrorType.HOST_LOOKUP,
      );
      await tester.pump();
      expect(find.byKey(const ValueKey<String>('webview-child')), findsOneWidget);
      expect(find.byType(OfflineView), findsOneWidget);

      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pump();
      expect(retriedUrl, failedUrl);
      expect(cubit.state.isOffline, isFalse);
    });
  });
}
