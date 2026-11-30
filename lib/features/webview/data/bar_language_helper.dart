import 'dart:convert';

typedef StoreLangReader = Future<({String? lang, String? dir})?> Function(
  String url,
);

abstract final class BarLanguageHelper {
  static const String defaultLanguage = 'ar';
  static const String storeHost = 'nojiksa.com';

  static bool isStoreHost(String? urlStr) {
    if (urlStr == null) return false;
    final String trimmed = urlStr.trim();
    if (trimmed.isEmpty) return false;
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    final String scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') return false;
    final String host = uri.host.toLowerCase();
    return host == storeHost || host.endsWith('.$storeHost');
  }

  static String? resolve({String? lang, String? dir}) {
    final String cleanLang = (lang ?? '').trim().toLowerCase();
    if (cleanLang.isNotEmpty) {
      if (cleanLang.length >= 2) {
        final String code = cleanLang.substring(0, 2);
        if (code == 'ar' || code == 'en') return code;
      }
      return null;
    }
    final String cleanDir = (dir ?? '').trim().toLowerCase();
    if (cleanDir == 'rtl') return 'ar';
    if (cleanDir == 'ltr') return 'en';
    return null;
  }

  static ({String? lang, String? dir})? parseDomPayload(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map) {
      return (lang: raw['lang']?.toString(), dir: raw['dir']?.toString());
    }
    if (raw is String) {
      final String trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      try {
        final dynamic decoded = jsonDecode(trimmed);
        if (decoded is Map || decoded is String) return parseDomPayload(decoded);
      } on FormatException {
        return (lang: trimmed, dir: null);
      }
      return (lang: trimmed, dir: null);
    }
    return null;
  }
}

class BarLanguageTracker {
  final StoreLangReader? reader;
  int _token = 0;
  BarLanguageTracker({this.reader});

  Future<String?> syncFromPage(
    String? url, {
    required String currentLang,
    required Future<({String? lang, String? dir})?> Function() fallback,
  }) async {
    if (!BarLanguageHelper.isStoreHost(url)) return null;
    final int token = ++_token;
    final ({String? lang, String? dir})? dom =
        reader != null ? await reader!(url!) : await fallback();
    if (token != _token || dom == null) return null;
    final String? next = BarLanguageHelper.resolve(lang: dom.lang, dir: dom.dir);
    if (next == null || next == currentLang) return null;
    return next;
  }
}
