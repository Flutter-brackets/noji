import 'package:flutter_test/flutter_test.dart';
import 'package:noji/core/constants/app_constants.dart';
import 'package:noji/core/services/cache_helper.dart';
import 'package:noji/features/webview/data/bar_language_helper.dart';
import 'package:noji/features/webview/presentation/cubit/webview_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await CacheHelper.init();
  });

  group('WebviewCubit bar language', () {
    test('defaults to ar and restores cached language on start', () async {
      final WebviewCubit fresh = WebviewCubit();
      expect(fresh.state.barLanguage, 'ar');
      await fresh.close();

      SharedPreferences.setMockInitialValues(<String, Object>{
        AppConstants.barLanguageCacheKey: 'en',
      });
      await CacheHelper.init();
      final WebviewCubit restored = WebviewCubit();
      expect(restored.state.barLanguage, 'en');
      expect(restored.state.isEnglish, isTrue);
      await restored.close();
    });

    test('store page en -> SSO and non-store pages ar keep en', () async {
      final Map<String, ({String? lang, String? dir})> pages =
          <String, ({String? lang, String? dir})>{
        'https://nojiksa.com/en-sa/': (lang: 'en-SA', dir: 'ltr'),
        'https://sso.zid.store/auth/login': (lang: 'ar', dir: 'rtl'),
        'https://zid.store/auth': (lang: 'ar', dir: 'rtl'),
        'https://zid.sa/': (lang: 'ar', dir: 'rtl'),
        'https://evilnojiksa.com/': (lang: 'ar', dir: 'rtl'),
      };
      bool nonStoreQueried = false;
      final WebviewCubit cubit = WebviewCubit(
        readStoreLanguage: (String url) async {
          if (!url.contains('://nojiksa.com/')) nonStoreQueried = true;
          return pages[url];
        },
      );
      await cubit.onLoadStop('https://nojiksa.com/en-sa/');
      expect(cubit.state.barLanguage, 'en');

      cubit.onLoadStart('https://sso.zid.store/auth/login');
      for (final String url in pages.keys.skip(1)) {
        await cubit.onLoadStop(url);
      }
      expect(cubit.state.barLanguage, 'en');
      expect(CacheHelper.getBarLanguage(), 'en');
      expect(nonStoreQueried, isFalse);
      await cubit.close();
    });

    test('store page updates in both directions (ar -> en and en -> ar)',
        () async {
      String lang = 'en-US';
      final WebviewCubit cubit = WebviewCubit(
        readStoreLanguage: (_) async => (lang: lang, dir: null),
      );
      await cubit.onLoadStop('https://nojiksa.com/');
      expect(cubit.state.barLanguage, 'en');
      expect(CacheHelper.getBarLanguage(), 'en');

      lang = 'ar-SA';
      await cubit.onLoadStop('https://shop.nojiksa.com/');
      expect(cubit.state.barLanguage, 'ar');
      expect(CacheHelper.getBarLanguage(), 'ar');
      await cubit.close();
    });

    test('uses dir fallback and ignores unknown or empty values', () async {
      final WebviewCubit cubit = WebviewCubit();
      await cubit.applyPageLanguage(
        url: 'https://nojiksa.com/', lang: '', dir: 'ltr',
      );
      expect(cubit.state.barLanguage, 'en');

      for (final (String?, String?) bad in const <(String?, String?)>[
        ('fr', 'ltr'), ('xx', null), ('', ''), (null, 'auto'),
      ]) {
        await cubit.applyPageLanguage(
          url: 'https://nojiksa.com/', lang: bad.$1, dir: bad.$2,
        );
        expect(cubit.state.barLanguage, 'en');
      }
      await cubit.applyPageLanguage(
        url: 'https://nojiksa.com/', lang: null, dir: 'rtl',
      );
      expect(cubit.state.barLanguage, 'ar');
      expect(
        BarLanguageHelper.parseDomPayload('{"lang":"en-SA","dir":"ltr"}'),
        (lang: 'en-SA', dir: 'ltr'),
      );
      await cubit.close();
    });
  });
}
