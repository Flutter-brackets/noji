import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:noji/core/constants/app_constants.dart';
import 'package:noji/features/webview/data/webview_diagnostics.dart';

abstract final class OfflineErrorPolicy {
  static final Set<WebResourceErrorType> _networkTypes = <WebResourceErrorType>{
    WebResourceErrorType.HOST_LOOKUP,
    WebResourceErrorType.CANNOT_CONNECT_TO_HOST,
    WebResourceErrorType.TIMEOUT,
    WebResourceErrorType.NOT_CONNECTED_TO_INTERNET,
    WebResourceErrorType.NETWORK_CONNECTION_LOST,
    WebResourceErrorType.SERVER_UNREACHABLE,
  };

  static final Set<WebResourceErrorType> _ignoredTypes = <WebResourceErrorType>{
    WebResourceErrorType.CANCELLED,
    WebResourceErrorType.CONNECTION_ABORTED,
    WebResourceErrorType.UNSUPPORTED_SCHEME,
    WebResourceErrorType.USER_CANCELLED_AUTHENTICATION,
    WebResourceErrorType.BAD_URL,
    WebResourceErrorType.FILE_NOT_FOUND,
    WebResourceErrorType.GENERIC_FILE_ERROR,
  };

  static const List<String> _networkHints = <String>[
    'err_internet_disconnected',
    'err_name_not_resolved',
    'err_connection_timed_out',
    'err_timed_out',
    'err_connection_refused',
    'err_connection_reset',
    'err_connection_closed',
    'err_network_changed',
    'err_address_unreachable',
  ];

  static void logDebug(String message) {
    if (kDebugMode) debugPrint('[Noji OfflineDebug] $message');
  }

  static void logHttpError(
    WebResourceRequest request,
    WebResourceResponse errorResponse,
  ) {
    if (AppConstants.enableDiagnostics) {
      WebviewDiagnostics.recordHttpError(request, errorResponse);
    }
    logDebug(
      'onReceivedHttpError url=${request.url} '
      'isForMainFrame=${request.isForMainFrame} '
      'statusCode=${errorResponse.statusCode} '
      'reason=${errorResponse.reasonPhrase} -> ignored',
    );
  }

  static bool shouldProbeForError({
    required String? url,
    required bool? isForMainFrame,
    required WebResourceErrorType? errorType,
    String? description,
  }) {
    if (AppConstants.enableDiagnostics) {
      WebviewDiagnostics.recordError(url, isForMainFrame, errorType, description);
    }
    final bool decision = _classify(url, isForMainFrame, errorType, description);
    logDebug(
      'onReceivedError url=$url isForMainFrame=$isForMainFrame '
      'type=$errorType desc=$description -> probe=$decision',
    );
    return decision;
  }

  static bool _classify(
    String? url,
    bool? isForMainFrame,
    WebResourceErrorType? errorType,
    String? description,
  ) {
    if (isForMainFrame != true) return false;
    final Uri? uri = url != null ? Uri.tryParse(url.trim()) : null;
    final String scheme = uri?.scheme.toLowerCase() ?? '';
    if (scheme != 'http' && scheme != 'https') return false;

    final String desc = (description ?? '').toLowerCase();
    if (desc.contains('err_aborted') ||
        desc.contains('err_unknown_url_scheme') ||
        desc.contains('cancelled') ||
        desc.contains('canceled')) {
      return false;
    }
    if (errorType == null || _ignoredTypes.contains(errorType)) return false;
    if (_networkTypes.contains(errorType)) return true;
    if (errorType == WebResourceErrorType.UNKNOWN ||
        errorType == WebResourceErrorType.IO) {
      return _networkHints.any(desc.contains);
    }
    return false;
  }
}
