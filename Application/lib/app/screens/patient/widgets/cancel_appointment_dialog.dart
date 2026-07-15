import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import '../../../state/appointment_provider.dart';
import '../../../widgets/app_text_field.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Shared cancel-appointment confirmation dialog and API call.
abstract final class CancelAppointmentDialog {
  static Future<void> run(BuildContext context, String appointmentId) async {
    final reason = await showDialog<String>(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (_) => const _CancelAppointmentDialogContent(),
    );

    if (reason == null || !context.mounted) {
      return;
    }

    final provider = context.read<AppointmentProvider>();
    final success = await provider.cancelAppointment(
      appointmentId,
      reason: reason.isEmpty ? null : reason,
    );

    if (!context.mounted) {
      return;
    }

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment cancelled.')),
      );
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }
}

class _CancelAppointmentDialogContent extends StatefulWidget {
  const _CancelAppointmentDialogContent();

  @override
  State<_CancelAppointmentDialogContent> createState() =>
      _CancelAppointmentDialogContentState();
}

class _CancelAppointmentDialogContentState
    extends State<_CancelAppointmentDialogContent> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
      ),
      title: Text(
        'Cancel appointment?',
        style: AppTextStyles.heading4.copyWith(color: AppColors.secondary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Let the doctor know why you\'re cancelling (optional).',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            controller: _controller,
            label: 'Reason',
            hint: 'e.g. Patient unavailable',
            maxLines: 3,
            textInputAction: TextInputAction.done,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Keep appointment',
            style: AppTextStyles.label.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(_controller.text.trim()),
          child: Text(
            'Cancel appointment',
            style: AppTextStyles.label.copyWith(color: AppColors.error),
          ),
        ),
      ],
    );
  }
}
