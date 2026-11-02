import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Promotional home cards shown when the patient has no upcoming appointment.
class PatientHomeCardCarousel extends StatefulWidget {
  const PatientHomeCardCarousel({
    super.key,
    required this.onBookNow,
  });

  final VoidCallback onBookNow;

  /// Banner art from PDF exports (~2.63:1). Keep order aligned with the assets.
  static List<HomeCardSlide> slidesFor(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      HomeCardSlide(
        imageAsset: 'assets/images/home_cards/slide_video.png',
        title: l10n.videoConsultationsTitle,
        subtitle: l10n.videoConsultationsSubtitle,
        icon: AppIconly.video,
        gradient: const [Color(0xFFE8F5EE), Color(0xFFE8F5EE)],
      ),
      HomeCardSlide(
        imageAsset: 'assets/images/home_cards/slide_messages.png',
        title: l10n.secureMessagingTitle,
        subtitle: l10n.secureMessagingSubtitle,
        icon: AppIconly.message,
        gradient: const [Color(0xFFE8EAF0), Color(0xFFE8EAF0)],
      ),
      HomeCardSlide(
        imageAsset: 'assets/images/home_cards/slide_prescription.png',
        title: l10n.digitalPrescriptionsTitle,
        subtitle: l10n.digitalPrescriptionsSubtitle,
        icon: AppIconly.medicines,
        gradient: const [Color(0xFFE8F5EE), Color(0xFFE8F5EE)],
      ),
    ];
  }

  @override
  State<PatientHomeCardCarousel> createState() =>
      _PatientHomeCardCarouselState();
}

class _PatientHomeCardCarouselState extends State<PatientHomeCardCarousel> {
  /// Matches the banner PNG aspect ratio (1560×593 from PDF export).
  static const _bannerAspectRatio = 1560 / 593;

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
        AspectRatio(
          aspectRatio: _bannerAspectRatio,
          child: PageView.builder(
            controller: _pageController,
            itemCount: slides.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: 2.w),
                child: _CarouselCard(
                  slide: slides[index],
                  onTap: widget.onBookNow,
                ),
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
    final hasImage = slide.imageAsset != null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Ink(
          height: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            gradient: hasImage
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: slide.gradient,
                  ),
            color: hasImage ? slide.gradient.first : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16.r),
            child: hasImage
                ? Image.asset(
                    slide.imageAsset!,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  )
                : _PlaceholderContent(slide: slide),
          ),
        ),
      ),
    );
  }
}

class _PlaceholderContent extends StatelessWidget {
  const _PlaceholderContent({required this.slide});

  final HomeCardSlide slide;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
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
