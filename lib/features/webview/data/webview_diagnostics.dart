import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:noji/core/constants/app_constants.dart';

abstract final class WebviewDiagnostics {
  static const int maxEvents = 60;
  static final List<String> _events = <String>[];
  static InAppWebViewController? _controller;
  static final RegExp _urlQueryRegex = RegExp(r'(https?://[^\s?#]+)[?#][^\s]*');
  static final RegExp _secretRegex = RegExp(
    r'(cookie|token|authorization|password|otp|code)\s*[:=]\s*[^\s,;]+',
    caseSensitive: false,
  );

  static List<String> get events => List<String>.unmodifiable(_events);

  static void attachController(InAppWebViewController? controller) {
    if (!AppConstants.enableDiagnostics) return;
    _controller = controller;
  }

  static void clear() => _events.clear();

  @visibleForTesting
  static void pushEventForTest(String entry) {
    if (_events.length >= maxEvents) _events.removeAt(0);
    _events.add(entry);
  }

  static void _add(String entry) {
    if (!AppConstants.enableDiagnostics) return;
    if (_events.length >= maxEvents) _events.removeAt(0);
    _events.add(entry);
  }

  static String sanitizeUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return '';
    final Uri? uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || (!uri.hasScheme && uri.host.isEmpty)) {
      return '<invalid-url>';
    }
    final String queryMark = uri.hasQuery ? '?<redacted>' : '';
    return '${uri.scheme}://${uri.host}${uri.path}$queryMark';
  }

  static String sanitizeText(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    String clean = raw.replaceAllMapped(_urlQueryRegex, (m) => '${m[1]}?<redacted>');
    clean = clean.replaceAllMapped(_secretRegex, (m) => '${m[1]}=<redacted>');
    return clean.length > 220 ? '${clean.substring(0, 220)}...' : clean;
  }

  static void recordConsole(ConsoleMessage msg) {
    if (!AppConstants.enableDiagnostics) return;
    _add('[console:${msg.messageLevel}] ${sanitizeText(msg.message)}');
  }

  static void recordBlockedNav(String? url, bool isForMainFrame) {
    if (!AppConstants.enableDiagnostics) return;
    _add('[nav:blocked] url=${sanitizeUrl(url)} isForMainFrame=$isForMainFrame');
  }

  static void recordError(
    String? url,
    bool? isForMainFrame,
    WebResourceErrorType? type,
    String? desc,
  ) {
    if (!AppConstants.enableDiagnostics) return;
    _add(
      '[error] url=${sanitizeUrl(url)} isForMainFrame=$isForMainFrame '
      'type=$type desc=${sanitizeText(desc)}',
    );
  }

  static void recordHttpError(WebResourceRequest req, WebResourceResponse res) {
    if (!AppConstants.enableDiagnostics) return;
    final String host = req.url.host.toLowerCase();
    if (!host.contains('cloudflare') && !host.contains('zid')) return;
    _add('[http] url=${sanitizeUrl(req.url.toString())} status=${res.statusCode}');
  }

  static Future<String> readUserAgent() async {
    if (!AppConstants.enableDiagnostics) return '';
    final InAppWebViewController? ctrl = _controller;
    if (ctrl == null) return 'WebView not ready yet';
    try {
      final dynamic res =
          await ctrl.evaluateJavascript(source: 'navigator.userAgent');
      return res?.toString() ?? 'null';
    } catch (e) {
      return 'error: $e';
    }
  }

  static String buildReport(String userAgent) => <String>[
    'Noji ${AppConstants.appVersion}+${AppConstants.buildNumber}',
    'navigator.userAgent: $userAgent',
    'Events (${_events.length}/$maxEvents):',
    ..._events,
  ].join('\n');
}
