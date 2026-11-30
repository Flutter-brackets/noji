import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:noji/features/webview/presentation/cubit/webview_cubit.dart';
import 'package:noji/features/webview/presentation/widgets/bottom_nav/nav_bar_style.dart';
import 'package:noji/features/webview/presentation/widgets/webview_content_view.dart';

class MainWebViewScreen extends StatelessWidget {
  const MainWebViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Color strip = NavBarStyle.current.stripColor;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: strip,
        systemNavigationBarDividerColor: strip,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: BlocProvider<WebviewCubit>(
        create: (_) => WebviewCubit(),
        child: const WebviewContentView(),
      ),
    );
  }
}
