import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/review_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_text_field.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final _commentController = TextEditingController();
  int _rating = 5;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    final reviewProvider = context.read<ReviewProvider>();
    reviewProvider.clearError();

    final success = await reviewProvider.submitReview(
      appointmentId: widget.appointmentId,
      rating: _rating,
      comment: _commentController.text.trim(),
    );

    if (!success || !mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Thank you for your review!')),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Write a review'),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('How was your visit?', style: AppTextStyles.heading3),
              SizedBox(height: 20.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starIndex = index + 1;
                  return IconButton(
                    onPressed: () {
                      setState(() {
                        _rating = starIndex;
                      });
                    },
                    icon: Icon(
                      starIndex <= _rating
                          ? AppIconly.starBold
                          : AppIconly.star,
                      color: AppColors.warning,
                      size: 36.sp,
                    ),
                  );
                }),
              ),
              SizedBox(height: 20.h),
              AppTextField(
                controller: _commentController,
                label: 'Comment (optional)',
                hint: 'Share your experience',
                maxLines: 4,
                textInputAction: TextInputAction.done,
              ),
              SizedBox(height: 20.h),
              Consumer<ReviewProvider>(
                builder: (context, reviewProvider, child) {
                  if (reviewProvider.errorMessage != null) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 16.h),
                      child: AppErrorBox(
                        message: reviewProvider.errorMessage!,
                        onDismiss: reviewProvider.clearError,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              const Spacer(),
              Consumer<ReviewProvider>(
                builder: (context, reviewProvider, child) {
                  return AppButton(
                    label: 'Submit review',
                    isLoading: reviewProvider.isLoading,
                    onPressed:
                        reviewProvider.isLoading ? null : _submitReview,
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
