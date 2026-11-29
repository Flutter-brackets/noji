import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:noji/core/services/cache_helper.dart';
import 'package:noji/features/webview/data/bar_language_helper.dart';
import 'package:noji/features/webview/presentation/cubit/webview_state.dart';
import 'package:noji/features/webview/presentation/widgets/webview_nav_helper.dart';

typedef StoreLangReader = Future<({String? lang, String? dir})?> Function(
  String url,
);

class WebviewCubit extends Cubit<WebviewState> {
  final Connectivity _connectivity;
  final StoreLangReader? readStoreLanguage;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  InAppWebViewController? _controller;
  int _langSyncToken = 0;

  WebviewCubit({Connectivity? connectivity, this.readStoreLanguage})
      : _connectivity = connectivity ?? Connectivity(),
        super(WebviewState(barLanguage: CacheHelper.getBarLanguage())) {
    _initConnectivity();
  }

  void attachController(InAppWebViewController? controller) =>
      _controller = controller;

  InAppWebViewController? get controller => _controller;

  void _initConnectivity() {
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final bool offline =
          results.contains(ConnectivityResult.none) && results.length == 1;
      _handleConnectivityChange(offline);
    });
  }

  void _handleConnectivityChange(bool offline) {
    if (offline) {
      _controller?.setSettings(
        settings:
            InAppWebViewSettings(cacheMode: CacheMode.LOAD_CACHE_ELSE_NETWORK),
      );
    } else {
      _controller?.setSettings(
        settings: InAppWebViewSettings(cacheMode: CacheMode.LOAD_DEFAULT),
      );
      if (state.isOffline) emit(state.copyWith(isOffline: false));
    }
  }

  void onLoadStart(String? url) {
    emit(state.copyWith(
      isLoading: true,
      currentUrl: url,
      isOffline: false,
      isDrawerOpen: false,
    ));
  }

  Future<void> onLoadStop(String? url) async {
    emit(state.copyWith(isLoading: false, currentUrl: url, hasLoadedOnce: true));
    if (!BarLanguageHelper.isStoreHost(url)) return;
    final int token = ++_langSyncToken;
    final ({String? lang, String? dir})? dom = readStoreLanguage != null
        ? await readStoreLanguage!(url!)
        : await WebviewNavHelper.readPageLanguage(_controller);
    if (isClosed || token != _langSyncToken || dom == null) return;
    await applyPageLanguage(url: url, lang: dom.lang, dir: dom.dir);
  }

  Future<void> applyPageLanguage({
    required String? url,
    String? lang,
    String? dir,
  }) async {
    if (!BarLanguageHelper.isStoreHost(url)) return;
    final String? resolved = BarLanguageHelper.resolve(lang: lang, dir: dir);
    if (resolved == null || resolved == state.barLanguage) return;
    emit(state.copyWith(barLanguage: resolved));
    await CacheHelper.setBarLanguage(resolved);
  }

  void setOffline(bool offline) =>
      emit(state.copyWith(isOffline: offline, isLoading: false));

  void updateCanGoBack(bool canGoBack) =>
      emit(state.copyWith(canGoBack: canGoBack));

  void updateUrl(String? url) => emit(state.copyWith(currentUrl: url));

  void setDrawerOpen(bool isOpen) {
    if (state.isDrawerOpen != isOpen) emit(state.copyWith(isDrawerOpen: isOpen));
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
