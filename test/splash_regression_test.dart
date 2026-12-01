import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noji/core/constants/app_constants.dart';
import 'package:noji/core/services/cache_helper.dart';
import 'package:noji/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:noji/features/splash/cubit/splash_cubit.dart';
import 'package:noji/features/splash/cubit/splash_state.dart';
import 'package:noji/features/splash/presentation/screens/splash_screen.dart';
import 'package:noji/features/splash/presentation/widgets/animated_logo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Splash regression checks', () {
    test('SplashCubit routes to onboarding vs home based on cache', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppConstants.onboardingCacheKey: false,
      });
      await CacheHelper.init();
      final SplashCubit toOnboarding = SplashCubit()..initialize();
      expect(toOnboarding.state, isA<SplashNavigateToOnboarding>());
      await toOnboarding.close();

      SharedPreferences.setMockInitialValues(<String, Object>{
        AppConstants.onboardingCacheKey: true,
      });
      await CacheHelper.init();
      final SplashCubit toHome = SplashCubit()..initialize();
      expect(toHome.state, isA<SplashNavigateToHome>());
      await toHome.close();
    });

    testWidgets(
        'Splash animation, Powered by Hout, no hidden gesture when flag off, and routing',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppConstants.onboardingCacheKey: false,
      });
      await CacheHelper.init();

      await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
      await tester.pump(const Duration(milliseconds: 1800));
      expect(find.text(AppConstants.poweredByHout), findsOneWidget);
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byType(AnimatedLogo),
          matching: find.byType(GestureDetector),
        ),
        findsNothing,
      );

      for (int i = 0; i < 7; i++) {
        await tester.tap(find.byType(AnimatedLogo));
      }
      expect(find.text('Noji Diagnostics'), findsNothing);

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      expect(find.byType(OnboardingScreen), findsOneWidget);
    });
  });
}
