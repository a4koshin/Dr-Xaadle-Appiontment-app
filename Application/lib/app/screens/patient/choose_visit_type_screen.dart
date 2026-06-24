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
import 'patient_formatters.dart';
import 'widgets/booking_flow_header.dart';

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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer<DoctorProvider>(
          builder: (context, doctorProvider, child) {
            if (doctorProvider.isLoading && doctorProvider.doctorUser == null) {
              return const AppLoadingSpinner(message: 'Loading...');
            }

            final doctor = doctorProvider.doctorUser?.doctorProfile;
            final doctorName = doctorProvider.doctorUser?.fullName.trim().isNotEmpty ==
                    true
                ? doctorProvider.doctorUser!.fullName.trim()
                : 'Dr. Xaadle';
            final specialization =
                doctor?.specialization ?? 'General Practice';
            final rating = doctor?.rating ?? 0;
            final fee = doctor?.consultationFee ?? 0;
            final feeLabel = fee == fee.roundToDouble()
                ? '\$${fee.toInt()}'
                : '\$${fee.toStringAsFixed(2)}';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BookingFlowHeader(
                          doctorName: doctorName,
                          subtitle: 'Choose visit type',
                          activeStep: 1,
                        ),
                        const SizedBox(height: 20),
                        if (doctorProvider.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: AppErrorBox(
                              message: doctorProvider.errorMessage!,
                            ),
                          ),
                        _DoctorSummaryCard(
                          doctorName: doctorName,
                          specialization: specialization,
                          rating: rating,
                        ),
                        const SizedBox(height: 24),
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
                        const SizedBox(height: 12),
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
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: AppButton(
                    label: 'Continue →',
                    onPressed: _continue,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DoctorSummaryCard extends StatelessWidget {
  const _DoctorSummaryCard({
    required this.doctorName,
    required this.specialization,
    required this.rating,
  });

  final String doctorName;
  final String specialization;
  final double rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primary,
            child: Text(
              initialsFromName(doctorName),
              style: AppTextStyles.label.copyWith(
                color: AppColors.textOnPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctorName,
                  style: AppTextStyles.label.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  specialization,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  AppIconly.starBold,
                  size: 12,
                  color: AppColors.textOnPrimary,
                ),
                const SizedBox(width: 4),
                Text(
                  rating.toStringAsFixed(1),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textOnPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.transparent : AppColors.border,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 22,
                color: isSelected ? AppColors.textOnPrimary : AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.label.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  priceLabel,
                  style: AppTextStyles.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: priceIsFree ? AppColors.primary : AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 12),
                Icon(
                  isSelected ? AppIconly.radioOn : AppIconly.radioOff,
                  size: 22,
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
