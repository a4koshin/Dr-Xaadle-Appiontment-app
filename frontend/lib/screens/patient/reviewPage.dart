import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/reviewController.dart';
import '../../app/theme/appColors.dart';
import '../../app/theme/appIcons.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final ReviewController _reviewController = Get.find<ReviewController>();
  final String appointmentId = Get.arguments as String;
  final TextEditingController _commentController = TextEditingController();

  int _selectedRating = 0;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Get.back(),
          child: const Icon(
            AppIcons.back,
            color: AppColors.dark,
            size: 20,
          ),
        ),
        title: Text(
          'Rate Your Consultation',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 16),

            // Doctor icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.medical,
                color: AppColors.primary,
                size: 40,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'How was your experience?',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Your feedback helps improve the service.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 32),

            // Star rating
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final star = index + 1;
                return GestureDetector(
                  onTap: () => setState(() => _selectedRating = star),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(
                      star <= _selectedRating
                          ? AppIcons.starBold
                          : AppIcons.starEmpty,
                      size: 48,
                      color: star <= _selectedRating
                          ? const Color(0xFFFFC107)
                          : AppColors.border,
                    ),
                  ),
                );
              }),
            ),

            const SizedBox(height: 12),

            if (_selectedRating > 0)
              Text(
                _ratingLabel(_selectedRating),
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),

            const SizedBox(height: 32),

            // Comment field
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _commentController,
                maxLines: 5,
                maxLength: 1000,
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
                decoration: InputDecoration(
                  hintText: 'Share your experience (optional)',
                  hintStyle: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.textHint,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                  counterStyle: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.textHint,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Error message
            Obx(() {
              final err = _reviewController.errorMessage.value;
              if (err.isEmpty) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  err,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.error,
                  ),
                ),
              );
            }),

            const SizedBox(height: 24),

            // Submit button
            Obx(() {
              final submitting = _reviewController.isSubmitting.value;
              return SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _selectedRating == 0 || submitting
                      ? null
                      : () => _reviewController.submitReview(
                            appointmentId: appointmentId,
                            rating: _selectedRating,
                            comment: _commentController.text,
                          ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor: AppColors.border,
                    minimumSize: const Size(double.infinity, 54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: AppColors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          'Submit Review',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              );
            }),

            const SizedBox(height: 16),

            TextButton(
              onPressed: () => Get.back(),
              child: Text(
                'Skip for now',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String _ratingLabel(int rating) {
    switch (rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent!';
      default:
        return '';
    }
  }
}
