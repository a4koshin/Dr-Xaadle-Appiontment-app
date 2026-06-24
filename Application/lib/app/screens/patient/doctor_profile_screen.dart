import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/app_network_image.dart';
import '../../../router/app_router.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final doctorProvider = context.read<DoctorProvider>();
      doctorProvider.loadProfile();
      doctorProvider.loadServices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Doctor profile'),
      ),
      body: Consumer<DoctorProvider>(
        builder: (context, doctorProvider, child) {
          if (doctorProvider.isLoading && doctorProvider.doctorUser == null) {
            return const AppLoadingSpinner(message: 'Loading doctor...');
          }

          final doctor = doctorProvider.doctorUser?.doctorProfile;
          if (doctor == null) {
            return Center(
              child: Text(
                doctorProvider.errorMessage ?? 'Doctor not found.',
                style: AppTextStyles.bodySmall,
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (doctorProvider.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: AppErrorBox(message: doctorProvider.errorMessage!),
                ),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(60),
                  child: doctor.avatarUrl != null && doctor.avatarUrl!.isNotEmpty
                      ? AppNetworkImage(
                          imageUrl: doctor.avatarUrl!,
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 120,
                          height: 120,
                          color: AppColors.surfaceVariant,
                          child: const Icon(
                            AppIconly.person,
                            size: 56,
                            color: AppColors.textMuted,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                doctor.fullName ?? 'Doctor',
                style: AppTextStyles.heading2,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                doctor.specialization,
                style: AppTextStyles.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(AppIconly.starBold, color: AppColors.warning),
                  const SizedBox(width: 4),
                  Text(
                    doctor.rating.toStringAsFixed(1),
                    style: AppTextStyles.label,
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '\$${doctor.consultationFee.toStringAsFixed(0)} consultation',
                    style: AppTextStyles.label.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
              if (doctor.bio != null && doctor.bio!.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(doctor.bio!, style: AppTextStyles.body),
              ],
              const SizedBox(height: 24),
              Text('Services', style: AppTextStyles.heading4),
              const SizedBox(height: 12),
              if (doctorProvider.services.isEmpty)
                Text(
                  'No services listed yet.',
                  style: AppTextStyles.bodySmall,
                )
              else
                ...doctorProvider.services.map((service) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(service.title, style: AppTextStyles.label),
                              if (service.description != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  service.description!,
                                  style: AppTextStyles.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                        Text(
                          '${service.durationMin} min',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 24),
              AppButton(
                label: 'Book Now',
                onPressed: () {
                  AppRouter.goDoctorSlots(context);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
