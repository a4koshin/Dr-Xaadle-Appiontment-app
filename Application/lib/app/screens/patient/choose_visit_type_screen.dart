import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'widgets/booking_flow_header.dart';
import 'widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum _VisitType { video, chat }

class ChooseVisitTypeScreen extends StatefulWidget {
  const ChooseVisitTypeScreen({super.key});

  @override
  State<ChooseVisitTypeScreen> createState() => _ChooseVisitTypeScreenState();
}

class _ChooseVisitTypeScreenState extends State<ChooseVisitTypeScreen> {
  _VisitType _selectedType = _VisitType.video;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DoctorProvider>().loadProfile();
    });
  }

  void _continue() {
    if (_selectedType == _VisitType.chat) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chat consultation is coming soon.')),
      );
      return;
    }

    AppRouter.goDoctorSlots(context);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DoctorProvider>(
      builder: (context, doctorProvider, child) {
        if (doctorProvider.isLoading && doctorProvider.doctorUser == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: const Text('Book appointment')),
            body: const AppLoadingSpinner(message: 'Loading...'),
          );
        }

        final doctor = doctorProvider.doctorUser?.doctorProfile;
        final doctorName =
            doctorProvider.doctorUser?.fullName.trim().isNotEmpty == true
                ? doctorProvider.doctorUser!.fullName.trim()
                : 'Dr. Xaadle';
        final specialization = doctor?.specialization ?? 'General Practice';
        final rating = doctor?.rating ?? 0;
        final fee = doctor?.consultationFee ?? 0;
        final feeLabel = fee == fee.roundToDouble()
            ? '\$${fee.toInt()}'
            : '\$${fee.toStringAsFixed(2)}';

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text('Book with $doctorName'),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BookingFlowHeader(
                        doctorName: doctorName,
                        subtitle: 'Choose visit type',
                        activeStep: 1,
                        showNavigation: false,
                      ),
                      SizedBox(height: 20.h),
                      if (doctorProvider.errorMessage != null)
                        Padding(
                          padding: EdgeInsets.only(bottom: 16.h),
                          child: AppErrorBox(
                            message: doctorProvider.errorMessage!,
                          ),
                        ),
                      _DoctorSummaryCard(
                        doctorName: doctorName,
                        specialization: specialization,
                        rating: rating,
                        avatarUrl: doctor?.avatarUrl,
                      ),
                      SizedBox(height: 24.h),
                      _VisitOptionTile(
                        icon: AppIconly.videoBold,
                        title: 'Video consultation',
                        subtitle: 'Talk face-to-face from home',
                        priceLabel: feeLabel,
                        isSelected: _selectedType == _VisitType.video,
                        onTap: () {
                          setState(() {
                            _selectedType = _VisitType.video;
                          });
                        },
                      ),
                      SizedBox(height: 12.h),
                      _VisitOptionTile(
                        icon: AppIconly.chat,
                        title: 'Chat consultation',
                        subtitle: 'Message the doctor, reply within 2h',
                        priceLabel: 'Free',
                        priceIsFree: true,
                        isSelected: _selectedType == _VisitType.chat,
                        onTap: () {
                          setState(() {
                            _selectedType = _VisitType.chat;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 0.h, 20.w, 16.h),
                child: AppButton(
                  label: 'Continue →',
                  onPressed: _continue,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DoctorSummaryCard extends StatelessWidget {
  const _DoctorSummaryCard({
    required this.doctorName,
    required this.specialization,
    required this.rating,
    this.avatarUrl,
  });

  final String doctorName;
  final String specialization;
  final double rating;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => AppRouter.goDoctorProfile(context),
        borderRadius: BorderRadius.circular(16.r),
        child: Ink(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Row(
            children: [
              DoctorAvatar(
                name: doctorName,
                imageUrl: avatarUrl,
                size: 48.sp,
                backgroundColor: AppColors.primary,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctorName,
                      style: AppTextStyles.label.copyWith(
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      specialization,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIconly.starBold,
                      size: 12.sp,
                      color: AppColors.textOnPrimary,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      rating.toStringAsFixed(1),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textOnPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 4.w),
              Icon(
                AppIconly.chevronRight,
                size: 18.sp,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VisitOptionTile extends StatelessWidget {
  const _VisitOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.priceLabel,
    required this.isSelected,
    required this.onTap,
    this.priceIsFree = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String priceLabel;
  final bool isSelected;
  final bool priceIsFree;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isSelected ? Colors.transparent : AppColors.border,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44.w,
              height: 44.h,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                icon,
                size: 22.sp,
                color: isSelected ? AppColors.textOnPrimary : AppColors.primary,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.label.copyWith(
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  priceLabel,
                  style: AppTextStyles.label.copyWith(
                    color: priceIsFree ? AppColors.primary : AppColors.secondary,
                  ),
                ),
                SizedBox(height: 12.h),
                Icon(
                  isSelected ? AppIconly.radioOn : AppIconly.radioOff,
                  size: 22.sp,
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
