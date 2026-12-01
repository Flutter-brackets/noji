import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:noji/core/constants/app_constants.dart';
import 'package:noji/features/webview/data/nav_routes.dart';
import 'package:noji/features/webview/presentation/widgets/bottom_nav/nav_bar_style.dart';
import 'package:noji/features/webview/presentation/widgets/bottom_nav/nav_indicator_line.dart';
import 'package:noji/features/webview/presentation/widgets/diagnostics_hold_detector.dart';

class NavTabItem extends StatelessWidget {
  const NavTabItem({
    required this.tab,
    required this.isActive,
    required this.onTap,
    this.onLongHold,
    this.isEnglish = false,
    this.style = NavBarStyle.current,
    super.key,
  });

  final NavTab tab;
  final bool isActive;
  final bool isEnglish;
  final VoidCallback onTap;
  final VoidCallback? onLongHold;
  final NavBarStyle style;

  (IconData, IconData, String) get _tabMeta => switch (tab) {
    NavTab.home => (Icons.home_outlined, Icons.home_rounded, isEnglish ? 'Home' : 'الرئيسية'),
    NavTab.categories => (Icons.grid_view_outlined, Icons.grid_view_rounded, isEnglish ? 'Categories' : 'الأقسام'),
    NavTab.cart => (Icons.shopping_bag_outlined, Icons.shopping_bag_rounded, isEnglish ? 'Cart' : 'السلة'),
    NavTab.account => (Icons.person_outline_rounded, Icons.person_rounded, isEnglish ? 'Account' : 'حسابي'),
  };

  Widget _buildTile(BuildContext context, {bool Function()? consumeSuppressed}) {
    final (IconData outline, IconData filled, String label) = _tabMeta;
    final bool isNarrow = MediaQuery.sizeOf(context).width <= 340.0;
    final Color iconColor = isActive ? style.activeIconColor : style.inactiveColor;
    final Color labelColor = isActive ? style.activeLabelColor : style.inactiveColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (consumeSuppressed != null && consumeSuppressed()) return;
        HapticFeedback.lightImpact();
        onTap();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            NavIndicatorLine(isActive: isActive, color: style.indicatorLineColor),
            const SizedBox(height: 2),
            Icon(isActive ? filled : outline, size: 23, color: iconColor),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isNarrow ? 10.0 : 10.5,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: labelColor,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = AppConstants.enableDiagnostics && onLongHold != null
        ? DiagnosticsHoldDetector(
            onHold: onLongHold!,
            builder: (consume) => _buildTile(context, consumeSuppressed: consume),
          )
        : _buildTile(context);
    return Expanded(child: child);
  }
}
