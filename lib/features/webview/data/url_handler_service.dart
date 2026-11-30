import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:noji/core/constants/app_constants.dart';
import 'package:noji/features/webview/data/offline_error_policy.dart';
import 'package:url_launcher/url_launcher.dart';

abstract final class UrlHandlerService {
  static bool isInternalHost(String host) {
    final String h = host.toLowerCase();
    if (h.isEmpty) return false;
    for (final String allowedHost in AppConstants.allowedHosts) {
      if (h == allowedHost || h.endsWith('.$allowedHost')) return true;
    }
    return false;
  }

  static Future<NavigationActionPolicy> resolvePolicy(
    NavigationAction action,
  ) async {
    final String? url = action.request.url?.toString();
    if (url == null) return NavigationActionPolicy.ALLOW;

    final Uri? uri = Uri.tryParse(url.trim());
    final String scheme = uri?.scheme.toLowerCase() ?? '';
    final String host = uri?.host.toLowerCase() ?? '';
    if (!action.isForMainFrame && !_isExternalComms(scheme, host)) {
      if (!isInternalHost(host)) {
        OfflineErrorPolicy.logDebug(
          'shouldOverrideUrlLoading subframe ALLOW url=$url',
        );
      }
      return NavigationActionPolicy.ALLOW;
    }

    final bool allow = await handleUrl(url);
    if (!allow) {
      OfflineErrorPolicy.logDebug(
        'shouldOverrideUrlLoading CANCEL url=$url '
        'isForMainFrame=${action.isForMainFrame}',
      );
    }
    return allow ? NavigationActionPolicy.ALLOW : NavigationActionPolicy.CANCEL;
  }

  static Future<bool> handleUrl(String urlString) async {
    final Uri? uri = Uri.tryParse(urlString.trim());
    if (uri == null) return false;

    final String scheme = uri.scheme.toLowerCase();
    final String host = uri.host.toLowerCase();
    if (_isExternalComms(scheme, host)) {
      await _launchExternal(uri);
      return false;
    }
    if (scheme == 'about' || scheme == 'data' || scheme == 'blob') {
      return true;
    }
    if (isInternalHost(host)) return true;

    await _launchExternal(uri);
    return false;
  }

  static bool _isExternalComms(String scheme, String host) =>
      scheme == 'tel' ||
      scheme == 'mailto' ||
      scheme == 'whatsapp' ||
      host.contains('wa.me') ||
      host.contains('whatsapp.com');

  static Future<void> _launchExternal(Uri uri) async {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
