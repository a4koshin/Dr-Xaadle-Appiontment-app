import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../../l10n/app_localizations.dart';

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
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.quickAction,
          style: AppTextStyles.heading4.copyWith(
            color: AppColors.secondary,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _QuickActionItem(
                label: l10n.consult,
                icon: AppIconly.video,
                onTap: onBookVideo,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionItem(
                label: l10n.chat,
                icon: AppIconly.message,
                onTap: onMessage,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionItem(
                label: l10n.meds,
                icon: AppIconly.medicines,
                onTap: onMyMedicines,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionItem(
                label: l10n.results,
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

  static const _iconSize = 48.0;
  static const _labelHeight = 18.0;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: _iconSize,
            height: _iconSize,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(height: 8),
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
                  height: 1.1,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
