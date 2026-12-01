import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:noji/features/webview/data/connectivity_guard.dart';
import 'package:noji/features/webview/data/webview_settings.dart';
import 'package:noji/features/webview/presentation/cubit/webview_state.dart';

class WebviewOfflineDelegate {
  late final ConnectivityGuard _guard;
  final InAppWebViewController? Function() controller;
  final bool Function() isTablet;
  final WebviewState Function() getState;
  final void Function(WebviewState) emit;

  WebviewOfflineDelegate({
    Connectivity? connectivity,
    ReachabilityProbe? reachabilityProbe,
    Duration debounce = const Duration(milliseconds: 1500),
    required this.controller,
    required this.isTablet,
    required this.getState,
    required this.emit,
  }) {
    _guard = ConnectivityGuard(
      connectivity: connectivity,
      reachabilityProbe: reachabilityProbe,
      debounce: debounce,
      onOnline: _onOnline,
      onConfirmedOffline: _onConfirmedOffline,
    );
  }

  void _onOnline() {
    unawaited(
      WebviewSettings.applyCacheMode(
        controller(),
        CacheMode.LOAD_DEFAULT,
        isTablet: isTablet(),
      ),
    );
    final WebviewState s = getState();
    if (s.isOffline) emit(s.copyWith(isOffline: false, clearFailedUrl: true));
  }

  void _onConfirmedOffline() {
    unawaited(
      WebviewSettings.applyCacheMode(
        controller(),
        CacheMode.LOAD_CACHE_ELSE_NETWORK,
        isTablet: isTablet(),
      ),
    );
    final WebviewState s = getState();
    emit(
      s.copyWith(
        isOffline: true,
        isLoading: false,
        failedUrl: s.failedUrl ?? s.currentUrl,
      ),
    );
  }

  void resetPending() => _guard.resetPending();

  Future<ErrorDecision> evaluateWebError({
    required String? url,
    required bool? isForMainFrame,
    required WebResourceErrorType? errorType,
    String? description,
  }) =>
      _guard.evaluateWebError(
        url: url,
        isForMainFrame: isForMainFrame,
        errorType: errorType,
        description: description,
      );

  Future<void> dispose() => _guard.dispose();
}
