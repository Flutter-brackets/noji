import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:noji/features/webview/data/offline_error_policy.dart';

typedef ReachabilityProbe = Future<bool> Function();

enum ErrorDecision { ignore, keepOnline, showOffline }

class ConnectivityGuard {
  final Connectivity _connectivity;
  final ReachabilityProbe _probe;
  final Duration debounce;
  final void Function() onOnline;
  final void Function() onConfirmedOffline;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _timer;
  int _token = 0;

  ConnectivityGuard({
    Connectivity? connectivity,
    ReachabilityProbe? reachabilityProbe,
    this.debounce = const Duration(milliseconds: 1500),
    required this.onOnline,
    required this.onConfirmedOffline,
  })  : _connectivity = connectivity ?? Connectivity(),
        _probe = reachabilityProbe ?? probeReachability {
    _sub = _connectivity.onConnectivityChanged.listen(_handle);
  }

  static Future<bool> probeReachability({
    String host = 'nojiksa.com',
    Duration timeout = const Duration(seconds: 3),
  }) async {
    if (kIsWeb) return true;
    try {
      final List<InternetAddress> addrs =
          await InternetAddress.lookup(host).timeout(timeout);
      if (addrs.isEmpty) return false;
      final HttpClient client = HttpClient()..connectionTimeout = timeout;
      try {
        final HttpClientRequest req =
            await client.headUrl(Uri.https(host, '/')).timeout(timeout);
        final HttpClientResponse res = await req.close().timeout(timeout);
        await res.drain<void>();
        return res.statusCode > 0;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }

  void resetPending() {
    _token++;
    _timer?.cancel();
  }

  void _handle(List<ConnectivityResult> results) {
    final bool offline = results.isEmpty ||
        (results.length == 1 && results.first == ConnectivityResult.none);
    OfflineErrorPolicy.logDebug('connectivityChanged results=$results offline=$offline');
    _timer?.cancel();
    if (!offline) {
      _token++;
      onOnline();
      return;
    }
    final int token = ++_token;
    _timer = Timer(debounce, () async {
      final bool reachable = await _probe();
      OfflineErrorPolicy.logDebug('connectivity probe reachable=$reachable');
      if (token == _token && !reachable) onConfirmedOffline();
    });
  }

  Future<ErrorDecision> evaluateWebError({
    required String? url,
    required bool? isForMainFrame,
    required WebResourceErrorType? errorType,
    String? description,
  }) async {
    final bool shouldProbe = OfflineErrorPolicy.shouldProbeForError(
      url: url, isForMainFrame: isForMainFrame,
      errorType: errorType, description: description,
    );
    if (!shouldProbe) return ErrorDecision.ignore;
    final int token = ++_token;
    final bool reachable = await _probe();
    OfflineErrorPolicy.logDebug('error probe reachable=$reachable');
    if (token != _token) return ErrorDecision.ignore;
    return reachable ? ErrorDecision.keepOnline : ErrorDecision.showOffline;
  }

  Future<void> dispose() async {
    _token++;
    _timer?.cancel();
    await _sub?.cancel();
  }
}
