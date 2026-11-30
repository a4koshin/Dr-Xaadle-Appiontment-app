import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_responsive.dart';
import '../../../design/app_text_styles.dart';
import 'auth_header_link.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Split auth layout: dark header on top, white rounded sheet below.
class AuthSplitScaffold extends StatelessWidget {
  const AuthSplitScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.alternateActionLabel,
    this.onAlternateAction,
  });

  final String title;
  final String subtitle;
  final String? alternateActionLabel;
  final VoidCallback? onAlternateAction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.secondary,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(4.w, 0.h, 16.w, 0.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(
                            AppIconly.arrowBack,
                            color: AppColors.textOnSecondary,
                            size: 20.sp,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        const Spacer(),
                        if (alternateActionLabel != null &&
                            onAlternateAction != null)
                          AuthHeaderLink(
                            label: alternateActionLabel!,
                            onPressed: onAlternateAction!,
                          )
                        else
                          SizedBox(width: 48.w),
                      ],
                    ),
                    AppResponsive.constrainContent(
                      maxWidth: AppResponsive.authContentMaxWidth,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 22.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: AppTextStyles.heading2.copyWith(
                                color: AppColors.textOnSecondary,
                                fontSize: 28.sp,
                                height: 1.15,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            Text(
                              subtitle,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.heroMuted,
                                fontSize: 14.sp,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(12.r),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 24.h),
                    child: AppResponsive.constrainContent(
                      maxWidth: AppResponsive.authContentMaxWidth,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
