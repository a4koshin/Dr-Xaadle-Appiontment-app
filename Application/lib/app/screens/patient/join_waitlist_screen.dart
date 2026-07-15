import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/waitlist_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_text_field.dart';
import 'patient_formatters.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class JoinWaitlistScreen extends StatefulWidget {
  const JoinWaitlistScreen({super.key, required this.date});

  /// yyyy-mm-dd, matching the backend waitlist date format.
  final String date;

  @override
  State<JoinWaitlistScreen> createState() => _JoinWaitlistScreenState();
}

class _JoinWaitlistScreenState extends State<JoinWaitlistScreen> {
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final provider = context.read<WaitlistProvider>();
    final success = await provider.join(
      date: widget.date,
      notes: _notesController.text.trim(),
    );

    if (!mounted) {
      return;
    }

    if (success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Added to waitlist. We\'ll notify you if a slot opens.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayDate = formatReviewDate(DateTime.parse(widget.date));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Join waitlist')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'This day is fully booked. We\'ll notify you the moment a slot opens up.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 20.h),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 14.h,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      AppIconly.calendar,
                      size: 18.sp,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 10.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Preferred date',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          displayDate,
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              AppTextField(
                controller: _notesController,
                label: 'Notes (optional)',
                hint: 'e.g. Prefer morning slots',
                maxLines: 3,
              ),
              SizedBox(height: 24.h),
              Consumer<WaitlistProvider>(
                builder: (context, waitlistProvider, child) {
                  if (waitlistProvider.errorMessage == null) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: AppErrorBox(
                      message: waitlistProvider.errorMessage!,
                    ),
                  );
                },
              ),
              Consumer<WaitlistProvider>(
                builder: (context, waitlistProvider, child) {
                  return AppButton(
                    label: 'Join waitlist',
                    isLoading: waitlistProvider.isSubmitting,
                    onPressed: waitlistProvider.isSubmitting ? null : _submit,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
