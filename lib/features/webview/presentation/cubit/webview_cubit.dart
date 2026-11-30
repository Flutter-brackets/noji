import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:noji/core/services/cache_helper.dart';
import 'package:noji/features/webview/data/bar_language_helper.dart';
import 'package:noji/features/webview/data/connectivity_guard.dart';
import 'package:noji/features/webview/presentation/cubit/webview_state.dart';
import 'package:noji/features/webview/presentation/widgets/webview_nav_helper.dart';

export 'package:noji/features/webview/data/bar_language_helper.dart' show StoreLangReader;

class WebviewCubit extends Cubit<WebviewState> {
  late final BarLanguageTracker _langTracker;
  late final ConnectivityGuard _guard;
  InAppWebViewController? _controller;

  WebviewCubit({
    Connectivity? connectivity,
    StoreLangReader? readStoreLanguage,
    ReachabilityProbe? reachabilityProbe,
    Duration connectivityDebounce = const Duration(milliseconds: 1500),
  }) : super(WebviewState(barLanguage: CacheHelper.getBarLanguage())) {
    _langTracker = BarLanguageTracker(reader: readStoreLanguage);
    _guard = ConnectivityGuard(
      connectivity: connectivity,
      reachabilityProbe: reachabilityProbe,
      debounce: connectivityDebounce,
      onOnline: () {
        _setCacheMode(CacheMode.LOAD_DEFAULT);
        if (state.isOffline) emit(state.copyWith(isOffline: false, clearFailedUrl: true));
      },
      onConfirmedOffline: () {
        if (isClosed) return;
        _setCacheMode(CacheMode.LOAD_CACHE_ELSE_NETWORK);
        emit(state.copyWith(isOffline: true, isLoading: false, failedUrl: state.failedUrl ?? state.currentUrl));
      },
    );
  }

  void attachController(InAppWebViewController? c) => _controller = c;
  InAppWebViewController? get controller => _controller;
  void _setCacheMode(CacheMode m) => _controller?.setSettings(settings: InAppWebViewSettings(cacheMode: m));

  void onLoadStart(String? url) {
    _guard.resetPending();
    emit(state.copyWith(
      isLoading: true, currentUrl: url, isOffline: false, isDrawerOpen: false, clearFailedUrl: true,
    ));
  }

  Future<void> onLoadStop(String? url) async {
    emit(state.copyWith(isLoading: false, currentUrl: url, hasLoadedOnce: true, clearFailedUrl: !state.isOffline));
    final String? next = await _langTracker.syncFromPage(
      url, currentLang: state.barLanguage, fallback: () => WebviewNavHelper.readPageLanguage(_controller),
    );
    await _commitLang(next);
  }

  Future<void> applyPageLanguage({required String? url, String? lang, String? dir}) async {
    if (BarLanguageHelper.isStoreHost(url)) await _commitLang(BarLanguageHelper.resolve(lang: lang, dir: dir));
  }

  Future<void> _commitLang(String? next) async {
    if (isClosed || next == null || next == state.barLanguage) return;
    emit(state.copyWith(barLanguage: next));
    await CacheHelper.setBarLanguage(next);
  }

  Future<void> handleReceivedError({
    required String? url, required bool? isForMainFrame,
    required WebResourceErrorType? errorType, String? description,
  }) async {
    final ErrorDecision decision = await _guard.evaluateWebError(
      url: url, isForMainFrame: isForMainFrame,
      errorType: errorType, description: description,
    );
    if (isClosed || decision == ErrorDecision.ignore) return;
    if (decision == ErrorDecision.keepOnline) {
      if (state.isLoading) emit(state.copyWith(isLoading: false));
      return;
    }
    final String? failed = (url != null && url.trim().isNotEmpty) ? url : state.currentUrl;
    emit(state.copyWith(isOffline: true, isLoading: false, failedUrl: failed));
  }

  void setOffline(bool offline) {
    if (!offline) _guard.resetPending();
    emit(state.copyWith(isOffline: offline, isLoading: false, clearFailedUrl: !offline));
  }

  void updateCanGoBack(bool v) => emit(state.copyWith(canGoBack: v));
  void updateUrl(String? url) => emit(state.copyWith(currentUrl: url));
  void setDrawerOpen(bool v) {
    if (state.isDrawerOpen != v) emit(state.copyWith(isDrawerOpen: v));
  }

  @override
  Future<void> close() async {
    await _guard.dispose();
    return super.close();
  }
}
