import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noji/features/webview/data/offline_error_policy.dart';

void main() {
  group('OfflineErrorPolicy', () {
    test('detects genuine main-frame network errors', () {
      for (final WebResourceErrorType t in <WebResourceErrorType>[
        WebResourceErrorType.HOST_LOOKUP,
        WebResourceErrorType.CANNOT_CONNECT_TO_HOST,
        WebResourceErrorType.TIMEOUT,
        WebResourceErrorType.NOT_CONNECTED_TO_INTERNET,
        WebResourceErrorType.NETWORK_CONNECTION_LOST,
      ]) {
        expect(
          OfflineErrorPolicy.shouldProbeForError(
            url: 'https://sso.zid.store/auth/register?email=a@b.com',
            isForMainFrame: true,
            errorType: t,
          ),
          isTrue,
        );
      }
      expect(
        OfflineErrorPolicy.shouldProbeForError(
          url: 'https://sso.zid.store/auth/register',
          isForMainFrame: true,
          errorType: WebResourceErrorType.UNKNOWN,
          description: 'net::ERR_INTERNET_DISCONNECTED',
        ),
        isTrue,
      );
    });

    test('ignores sub-resources, aborted navigations, and bad schemes', () {
      expect(
        OfflineErrorPolicy.shouldProbeForError(
          url: 'https://www.google-analytics.com/g/collect',
          isForMainFrame: false,
          errorType: WebResourceErrorType.TIMEOUT,
        ),
        isFalse,
      );
      expect(
        OfflineErrorPolicy.shouldProbeForError(
          url: 'https://sso.zid.store/auth/register',
          isForMainFrame: true,
          errorType: WebResourceErrorType.CANCELLED,
        ),
        isFalse,
      );
      expect(
        OfflineErrorPolicy.shouldProbeForError(
          url: 'https://sso.zid.store/auth/register',
          isForMainFrame: true,
          errorType: WebResourceErrorType.UNKNOWN,
          description: 'net::ERR_ABORTED',
        ),
        isFalse,
      );
      expect(
        OfflineErrorPolicy.shouldProbeForError(
          url: 'intent://scan',
          isForMainFrame: true,
          errorType: WebResourceErrorType.UNSUPPORTED_SCHEME,
        ),
        isFalse,
      );
    });
  });
}
