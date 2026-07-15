import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import '../../../state/renewal_provider.dart';
import '../../../widgets/app_text_field.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Shared approve/decline confirmation dialog for renewal requests.
abstract final class RespondRenewalDialog {
  static Future<void> run(
    BuildContext context,
    String requestId, {
    required bool approve,
  }) async {
    final note = await showDialog<String>(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (_) => _RespondRenewalDialogContent(approve: approve),
    );

    if (note == null || !context.mounted) {
      return;
    }

    final provider = context.read<RenewalProvider>();
    final success = approve
        ? await provider.approveRequest(
            requestId,
            doctorNote: note.isEmpty ? null : note,
          )
        : await provider.declineRequest(
            requestId,
            doctorNote: note.isEmpty ? null : note,
          );

    if (!context.mounted) {
      return;
    }

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve ? 'Renewal approved.' : 'Renewal declined.',
          ),
        ),
      );
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }
}

class _RespondRenewalDialogContent extends StatefulWidget {
  const _RespondRenewalDialogContent({required this.approve});

  final bool approve;

  @override
  State<_RespondRenewalDialogContent> createState() =>
      _RespondRenewalDialogContentState();
}

class _RespondRenewalDialogContentState
    extends State<_RespondRenewalDialogContent> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final confirmColor = widget.approve ? AppColors.primary : AppColors.error;

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      title: Text(
        widget.approve ? 'Approve renewal?' : 'Decline renewal?',
        style: AppTextStyles.heading4.copyWith(color: AppColors.secondary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.approve
                ? 'A new prescription will be issued to the patient.'
                : 'Let the patient know why (optional).',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            controller: _controller,
            label: 'Note (optional)',
            hint: 'Add a note for the patient',
            maxLines: 3,
            textInputAction: TextInputAction.done,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: AppTextStyles.label.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(
            widget.approve ? 'Approve' : 'Decline',
            style: AppTextStyles.label.copyWith(color: confirmColor),
          ),
        ),
      ],
    );
  }
}
