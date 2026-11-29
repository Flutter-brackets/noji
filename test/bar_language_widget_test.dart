import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noji/core/constants/app_constants.dart';
import 'package:noji/core/services/cache_helper.dart';
import 'package:noji/features/webview/data/nav_routes.dart';
import 'package:noji/features/webview/presentation/cubit/webview_cubit.dart';
import 'package:noji/features/webview/presentation/widgets/bottom_nav/nav_tab_item.dart';
import 'package:noji/features/webview/presentation/widgets/bottom_nav/solid_bottom_nav_bar.dart';
import 'package:noji/features/webview/presentation/widgets/webview_bottom_bar_connector.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<WebviewCubit> startBar(
    WidgetTester tester, {
    String? cached,
    StoreLangReader? reader,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.barLanguageCacheKey: ?cached,
    });
    await CacheHelper.init();
    final WebviewCubit cubit = WebviewCubit(readStoreLanguage: reader);
    addTearDown(cubit.close);
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: BlocProvider<WebviewCubit>.value(
          value: cubit,
          child: const Scaffold(
            bottomNavigationBar: WebviewBottomBarConnector(
              controller: null,
              bottomInset: 0,
            ),
          ),
        ),
      ),
    ));
    return cubit;
  }

  TextDirection barDir(WidgetTester t) => t
      .widget<Directionality>(find
          .descendant(
            of: find.byType(SolidBottomNavBar),
            matching: find.byType(Directionality),
          )
          .first)
      .textDirection;

  group('WebviewBottomBarConnector bar language UI', () {
    testWidgets('restores cached en on first frame without flash', (t) async {
      await startBar(t, cached: 'en');
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('الرئيسية'), findsNothing);
      expect(barDir(t), TextDirection.ltr);
    });

    testWidgets('keeps en LTR and Account highlighted on SSO login page',
        (t) async {
      final cubit = await startBar(
        t,
        reader: (_) async => (lang: 'en-SA', dir: 'ltr'),
      );
      await cubit.onLoadStop('https://nojiksa.com/en-sa/');
      await t.pump();
      await cubit.onLoadStop(
        'https://sso.zid.store/auth/login?redirect_to=https://nojiksa.com',
      );
      await t.pump();

      expect(find.text('Account'), findsOneWidget);
      expect(find.text('حسابي'), findsNothing);
      expect(barDir(t), TextDirection.ltr);
      expect(t.getCenter(find.text('Home')).dx,
          lessThan(t.getCenter(find.text('Account')).dx));
      final NavTabItem account = t.widget<NavTabItem>(
        find.byWidgetPredicate((w) => w is NavTabItem && w.tab == NavTab.account),
      );
      expect(account.isActive, isTrue);
    });

    testWidgets('switches direction and labels for ar <-> en reloads',
        (t) async {
      String lang = 'ar';
      final cubit = await startBar(t, reader: (_) async => (lang: lang, dir: null));
      expect(barDir(t), TextDirection.rtl);
      expect(t.getCenter(find.text('الرئيسية')).dx,
          greaterThan(t.getCenter(find.text('حسابي')).dx));

      lang = 'en';
      await cubit.onLoadStop('https://nojiksa.com/');
      await t.pump();
      expect(barDir(t), TextDirection.ltr);
      expect(t.getCenter(find.text('Home')).dx,
          lessThan(t.getCenter(find.text('Account')).dx));

      lang = 'ar';
      await cubit.onLoadStop('https://nojiksa.com/');
      await t.pump();
      expect(barDir(t), TextDirection.rtl);
    });
  });
}
