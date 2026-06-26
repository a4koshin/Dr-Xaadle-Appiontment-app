import 'package:flutter/material.dart';

import '../../../design/app_fonts.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';

class PatientProfileMenuTile extends StatelessWidget {
  const PatientProfileMenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.showDivider = true,
    this.fullWidthDivider = false,
    this.minimal = false,
    this.showChevron = true,
    this.iconBackgroundColor = AppColors.primaryLight,
    this.iconColor = AppColors.primary,
    this.titleColor = AppColors.secondary,
    this.isLoading = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool showDivider;
  final bool fullWidthDivider;
  final bool minimal;
  final bool showChevron;
  final Color iconBackgroundColor;
  final Color iconColor;
  final Color titleColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: isLoading ? null : onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: fullWidthDivider ? 20 : 0,
              vertical: minimal ? 14 : 12,
            ),
            child: Row(
              children: [
                if (minimal)
                  Icon(
                    icon,
                    color: AppColors.textSecondary,
                    size: 20,
                  )
                else
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: iconBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      color: iconColor,
                      size: 20,
                    ),
                  ),
                SizedBox(width: minimal ? 16 : 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.body.copyWith(
                          color: titleColor,
                          fontSize: 15,
                          fontWeight: AppFonts.light,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.error,
                    ),
                  )
                else if (showChevron)
                  Icon(
                    AppIconly.chevronRight,
                    color: AppColors.textMuted,
                    size: minimal ? 16 : 18,
                  ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            indent: fullWidthDivider ? 0 : 70,
            endIndent: fullWidthDivider ? 0 : 16,
            color: AppColors.border,
          ),
      ],
    );
  }
}

class PatientProfileMenuCard extends StatelessWidget {
  const PatientProfileMenuCard({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: children,
      ),
    );
  }
}
