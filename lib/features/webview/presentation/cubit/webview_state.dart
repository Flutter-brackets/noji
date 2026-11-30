import 'package:equatable/equatable.dart';
import 'package:noji/features/webview/data/bar_language_helper.dart';

class WebviewState extends Equatable {
  final bool isLoading;
  final bool isOffline;
  final bool canGoBack;
  final String? currentUrl;
  final bool hasLoadedOnce;
  final bool isDrawerOpen;
  final String barLanguage;
  final String? failedUrl;

  const WebviewState({
    this.isLoading = true,
    this.isOffline = false,
    this.canGoBack = false,
    this.currentUrl,
    this.hasLoadedOnce = false,
    this.isDrawerOpen = false,
    this.barLanguage = BarLanguageHelper.defaultLanguage,
    this.failedUrl,
  });

  bool get isEnglish => barLanguage == 'en';

  WebviewState copyWith({
    bool? isLoading,
    bool? isOffline,
    bool? canGoBack,
    String? currentUrl,
    bool? hasLoadedOnce,
    bool? isDrawerOpen,
    String? barLanguage,
    String? failedUrl,
    bool clearFailedUrl = false,
  }) {
    return WebviewState(
      isLoading: isLoading ?? this.isLoading,
      isOffline: isOffline ?? this.isOffline,
      canGoBack: canGoBack ?? this.canGoBack,
      currentUrl: currentUrl ?? this.currentUrl,
      hasLoadedOnce: hasLoadedOnce ?? this.hasLoadedOnce,
      isDrawerOpen: isDrawerOpen ?? this.isDrawerOpen,
      barLanguage: barLanguage ?? this.barLanguage,
      failedUrl: clearFailedUrl ? null : (failedUrl ?? this.failedUrl),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    isLoading,
    isOffline,
    canGoBack,
    currentUrl,
    hasLoadedOnce,
    isDrawerOpen,
    barLanguage,
    failedUrl,
  ];
}
