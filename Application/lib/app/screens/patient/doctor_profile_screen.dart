import 'package:cached_network_image/cached_network_image.dart';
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
import 'widgets/doctor_avatar.dart';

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
      body: Consumer<DoctorProvider>(
        builder: (context, doctorProvider, child) {
          if (doctorProvider.isLoading && doctorProvider.doctorUser == null) {
            return const AppLoadingSpinner(message: 'Loading doctor...');
          }

          final doctor = doctorProvider.doctorUser?.doctorProfile;
          if (doctor == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Doctor profile')),
              body: Center(
                child: Text(
                  doctorProvider.errorMessage ?? 'Doctor not found.',
                  style: AppTextStyles.bodySmall,
                ),
              ),
            );
          }

          final screenSize = MediaQuery.sizeOf(context);
          final heroWidth = screenSize.width;
          final heroHeight = (screenSize.height * 0.33).clamp(220.0, 320.0);

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: heroHeight,
                pinned: true,
                stretch: true,
                backgroundColor: AppColors.scaffoldBackground,
                leading: IconButton(
                  icon: const Icon(AppIconly.arrowBack),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  stretchModes: const [
                    StretchMode.zoomBackground,
                    StretchMode.blurBackground,
                  ],
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      _DoctorProfileHero(
                        imageUrl: doctor.avatarUrl,
                        width: heroWidth,
                        height: heroHeight,
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (doctorProvider.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: AppErrorBox(message: doctorProvider.errorMessage!),
                      ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doctor.fullName ?? 'Doctor',
                          style: AppTextStyles.heading2,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          doctor.specialization,
                          style: AppTextStyles.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              AppIconly.starBold,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              doctor.rating.toStringAsFixed(1),
                              style: AppTextStyles.label,
                            ),
                            const SizedBox(width: 16),
                            Text(
                              '\$${doctor.consultationFee.toStringAsFixed(0)} consultation',
                              style: AppTextStyles.label.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () => AppRouter.goReviewsList(context),
                          child: Text(
                            'View Reviews',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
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
                                    Text(
                                      service.title,
                                      style: AppTextStyles.label,
                                    ),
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
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DoctorProfileHero extends StatelessWidget {
  const _DoctorProfileHero({
    required this.imageUrl,
    required this.width,
    required this.height,
  });

  final String? imageUrl;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return SizedBox(
        width: width,
        height: height,
        child: CachedNetworkImage(
          imageUrl: imageUrl!,
          width: width,
          height: height,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          placeholder: (_, _) => _assetHero(width, height),
          errorWidget: (_, _, _) => _assetHero(width, height),
        ),
      );
    }

    return _assetHero(width, height);
  }

  Widget _assetHero(double width, double height) {
    return SizedBox(
      width: width,
      height: height,
      child: Image.asset(
        kDefaultDoctorAvatarAsset,
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
      ),
    );
  }
}
