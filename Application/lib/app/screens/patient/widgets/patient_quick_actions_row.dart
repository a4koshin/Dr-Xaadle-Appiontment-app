import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';

class PatientQuickActionsRow extends StatelessWidget {
  const PatientQuickActionsRow({
    super.key,
    required this.onBookVideo,
    required this.onMessage,
    required this.onMyMedicines,
    required this.onLabResults,
  });

  final VoidCallback onBookVideo;
  final VoidCallback onMessage;
  final VoidCallback onMyMedicines;
  final VoidCallback onLabResults;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Quick Action',
          style: AppTextStyles.heading4.copyWith(
            color: AppColors.secondary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _QuickActionItem(
                label: 'Consult',
                icon: AppIconly.video,
                onTap: onBookVideo,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionItem(
                label: 'Chat',
                icon: AppIconly.message,
                onTap: onMessage,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionItem(
                label: 'Meds',
                icon: AppIconly.medicines,
                onTap: onMyMedicines,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionItem(
                label: 'Results',
                icon: AppIconly.labResults,
                onTap: onLabResults,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  const _QuickActionItem({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  static const _iconSize = 44.0;
  static const _labelHeight = 16.0;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: _iconSize,
              height: _iconSize,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.secondary.withValues(alpha: 0.8),
                  width: 1,
                ),
              ),
              child: Icon(
                icon,
                color: AppColors.textOnSecondary,
                size: 22,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: _labelHeight,
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.secondary,
                    height: 1.2,
                    fontSize: 11,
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
