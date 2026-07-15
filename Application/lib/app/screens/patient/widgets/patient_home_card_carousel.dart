import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Promotional home cards shown when the patient has no upcoming appointment.
///
/// Replace the slide image paths once assets are added under
/// `assets/images/home_cards/`.
class PatientHomeCardCarousel extends StatefulWidget {
  const PatientHomeCardCarousel({
    super.key,
    required this.onBookNow,
  });

  final VoidCallback onBookNow;

  /// Swap in real assets when available, e.g. `assets/images/home_cards/slide_1.png`.
  static List<HomeCardSlide> slidesFor(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      HomeCardSlide(
        imageAsset: null,
        title: l10n.videoConsultationsTitle,
        subtitle: l10n.videoConsultationsSubtitle,
        icon: AppIconly.video,
        gradient: const [Color(0xFF061A40), Color(0xFF0C2D5A)],
      ),
      HomeCardSlide(
        imageAsset: null,
        title: l10n.digitalPrescriptionsTitle,
        subtitle: l10n.digitalPrescriptionsSubtitle,
        icon: AppIconly.medicines,
        gradient: const [Color(0xFF2E9A73), Color(0xFF3FB489)],
      ),
      HomeCardSlide(
        imageAsset: null,
        title: l10n.secureMessagingTitle,
        subtitle: l10n.secureMessagingSubtitle,
        icon: AppIconly.message,
        gradient: const [Color(0xFF061A40), Color(0xFF2E9A73)],
      ),
    ];
  }

  @override
  State<PatientHomeCardCarousel> createState() =>
      _PatientHomeCardCarouselState();
}

class _PatientHomeCardCarouselState extends State<PatientHomeCardCarousel> {
  static const _cardHeight = 148.0;

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = PatientHomeCardCarousel.slidesFor(context);

    return Column(
      children: [
        SizedBox(
          height: _cardHeight,
          child: PageView.builder(
            controller: _pageController,
            itemCount: slides.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              return _CarouselCard(
                slide: slides[index],
                onTap: widget.onBookNow,
              );
            },
          ),
        ),
        SizedBox(height: 10.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            slides.length,
            (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.symmetric(horizontal: 3.w),
              width: _currentPage == index ? 16 : 6,
              height: 6.h,
              decoration: BoxDecoration(
                color: _currentPage == index
                    ? AppColors.primary
                    : AppColors.border,
                borderRadius: BorderRadius.circular(3.r),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CarouselCard extends StatelessWidget {
  const _CarouselCard({
    required this.slide,
    required this.onTap,
  });

  final HomeCardSlide slide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Ink(
          height: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: slide.gradient,
            ),
          ),
          child: Stack(
            children: [
              if (slide.imageAsset != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16.r),
                  child: Image.asset(
                    slide.imageAsset!,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 90.w,
                  height: 90.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(16.w),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            slide.title,
                            style: AppTextStyles.heading4.copyWith(
                              color: AppColors.textOnSecondary,
                              fontSize: 16.sp,
                              height: 1.2,
                            ),
                          ),
                          SizedBox(height: 6.h),
                          Text(
                            slide.subtitle,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.heroMuted,
                              fontSize: 12.sp,
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Container(
                      width: 52.w,
                      height: 52.h,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Icon(
                        slide.icon,
                        color: AppColors.textOnSecondary,
                        size: 26.sp,
                      ),
                    ),
                  ],
                ),
              ),
              if (slide.imageAsset == null)
                Positioned(
                  right: 12,
                  bottom: 8,
                  child: Text(
                    AppLocalizations.of(context).placeholderLabel,
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white.withValues(alpha: 0.35),
                      fontSize: 10.sp,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeCardSlide {
  const HomeCardSlide({
    this.imageAsset,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
  });

  final String? imageAsset;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradient;
}
