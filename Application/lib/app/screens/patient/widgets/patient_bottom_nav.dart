import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_fonts.dart';
import '../../../design/app_responsive.dart';
import '../../../design/app_text_styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientBottomNav extends StatelessWidget {
  const PatientBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    this.onFabPressed,
    this.messagesUnreadCount = 0,
  });

  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback? onFabPressed;
  final int messagesUnreadCount;

  static const double _fabSize = 56;
  static const double _fabOverlap = 20;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Padding(
          padding: EdgeInsets.only(top: _fabOverlap),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(8.w, 10.h, 8.w, 6.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: math.min(
                        MediaQuery.sizeOf(context).width - 16.w,
                        AppResponsive.navContentMaxWidth,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _NavItem(
                              label: 'Home',
                              icon: AppIconly.home,
                              isSelected: currentIndex == 0,
                              onTap: () => onTabSelected(0),
                            ),
                          ),
                          Expanded(
                            child: _NavItem(
                              label: 'Visits',
                              icon: AppIconly.visits,
                              isSelected: currentIndex == 1,
                              onTap: () => onTabSelected(1),
                            ),
                          ),
                          SizedBox(width: _fabSize + 12),
                          Expanded(
                            child: _NavItem(
                              label: 'Chat',
                              icon: AppIconly.chat,
                              isSelected: currentIndex == 2,
                              badgeCount: messagesUnreadCount,
                              onTap: () => onTabSelected(2),
                            ),
                          ),
                          Expanded(
                            child: _NavItem(
                              label: 'Profile',
                              icon: AppIconly.profile,
                              isSelected: currentIndex == 3,
                              onTap: () => onTabSelected(3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          child: _CenterFab(size: _fabSize, onPressed: onFabPressed),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.navActive : AppColors.navInactive;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 2.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: color, size: 24.sp),
                if (badgeCount > 0)
                  Positioned(
                    right: -6.w,
                    top: -4.h,
                    child: Container(
                      constraints: BoxConstraints(minWidth: 16.w),
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        badgeCount > 9 ? '9+' : '$badgeCount',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textOnPrimary,
                          fontSize: 9.sp,
                          fontWeight: AppFonts.medium,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 4.h),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                color: color,
                fontSize: 11.sp,
                fontWeight: isSelected ? AppFonts.medium : AppFonts.light,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterFab extends StatelessWidget {
  const _CenterFab({required this.size, this.onPressed});

  final double size;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18.r),
        child: Ink(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.navActive,
            borderRadius: BorderRadius.circular(18.r),
            boxShadow: [
              BoxShadow(
                color: AppColors.navActive.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            AppIconly.add,
            color: AppColors.textOnPrimary,
            size: 28.sp,
          ),
        ),
      ),
    );
  }
}
