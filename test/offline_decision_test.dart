import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noji/features/webview/data/offline_error_policy.dart';
import 'package:noji/features/webview/presentation/cubit/webview_cubit.dart';

class _FakeConnectivity implements Connectivity {
  final StreamController<List<ConnectivityResult>> ctrl =
      StreamController<List<ConnectivityResult>>.broadcast();
  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => ctrl.stream;
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      <ConnectivityResult>[ConnectivityResult.wifi];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WebviewCubit offline decision logic', () {
    test('Zid flow keeps rendered page on sub-resource, aborted, HTTP 404/500',
        () async {
      final WebviewCubit cubit = WebviewCubit(reachabilityProbe: () async => false);
      addTearDown(cubit.close);
      await cubit.onLoadStop('https://sso.zid.store/auth/login');
      await cubit.handleReceivedError(
        url: 'https://cdn.zid.store/captcha.js',
        isForMainFrame: false,
        errorType: WebResourceErrorType.TIMEOUT,
      );
      await cubit.handleReceivedError(
        url: 'https://sso.zid.store/auth/register?email=x',
        isForMainFrame: true,
        errorType: WebResourceErrorType.UNKNOWN,
        description: 'net::ERR_ABORTED',
      );
      OfflineErrorPolicy.logHttpError(
        WebResourceRequest(url: WebUri('https://sso.zid.store/auth/register'), isForMainFrame: true),
        WebResourceResponse(statusCode: 404, reasonPhrase: 'Not Found'),
      );
      OfflineErrorPolicy.logHttpError(
        WebResourceRequest(url: WebUri('https://sso.zid.store/api'), isForMainFrame: false),
        WebResourceResponse(statusCode: 500, reasonPhrase: 'Server Error'),
      );
      expect(cubit.state.isOffline, isFalse);
      expect(cubit.state.hasLoadedOnce, isTrue);
    });

    test('real main-frame error: probe failure shows offline & saves failedUrl, success stays online',
        () async {
      bool reachable = false;
      final WebviewCubit cubit = WebviewCubit(reachabilityProbe: () async => reachable);
      addTearDown(cubit.close);
      const String regUrl = 'https://sso.zid.store/auth/register?email=test';

      cubit.onLoadStart(regUrl);
      await cubit.handleReceivedError(
        url: regUrl, isForMainFrame: true, errorType: WebResourceErrorType.HOST_LOOKUP,
      );
      expect(cubit.state.isOffline, isTrue);
      expect(cubit.state.failedUrl, regUrl);

      reachable = true;
      cubit.onLoadStart(regUrl);
      await cubit.handleReceivedError(
        url: regUrl, isForMainFrame: true, errorType: WebResourceErrorType.TIMEOUT,
      );
      expect(cubit.state.isOffline, isFalse);
      expect(cubit.state.isLoading, isFalse);
    });

    test('connectivity debounces flapping and probes before showing offline', () async {
      final _FakeConnectivity fake = _FakeConnectivity();
      int probeCalls = 0;
      bool reachable = true;
      final WebviewCubit cubit = WebviewCubit(
        connectivity: fake,
        connectivityDebounce: const Duration(milliseconds: 50),
        reachabilityProbe: () async { probeCalls++; return reachable; },
      );
      addTearDown(() async { await cubit.close(); await fake.ctrl.close(); });

      fake.ctrl.add(<ConnectivityResult>[ConnectivityResult.none]);
      await Future<void>.delayed(const Duration(milliseconds: 15));
      fake.ctrl.add(<ConnectivityResult>[ConnectivityResult.wifi]);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(probeCalls, 0);
      expect(cubit.state.isOffline, isFalse);

      fake.ctrl.add(<ConnectivityResult>[ConnectivityResult.none]);
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(probeCalls, 1);
      expect(cubit.state.isOffline, isFalse);

      reachable = false;
      fake.ctrl.add(<ConnectivityResult>[ConnectivityResult.none]);
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(probeCalls, 2);
      expect(cubit.state.isOffline, isTrue);
    });
  });
}
