import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/doctorController.dart';
import '../../controllers/callInviteController.dart';
import '../../controllers/reviewController.dart';
import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';
import '../../app/theme/appIcons.dart';

class DoctorProfilePage extends StatefulWidget {
  const DoctorProfilePage({super.key});

  @override
  State<DoctorProfilePage> createState() => _DoctorProfilePageState();
}

class _DoctorProfilePageState extends State<DoctorProfilePage> {
  final DoctorController _doctorController = Get.find<DoctorController>();
  final ReviewController _reviewController = Get.find<ReviewController>();

  final _reviewsLoading = false.obs;
  final _reviews = <Map<String, dynamic>>[].obs;

  @override
  void initState() {
    super.initState();
    if (_doctorController.doctorProfile.value == null) {
      _doctorController.fetchDoctorProfile();
    }
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    _reviewsLoading.value = true;
    try {
      final res = await ApiClient.dio.get(ApiEndpoints.reviews);
      _reviews.value = (res.data['data'] as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      _reviews.clear();
    } finally {
      _reviewsLoading.value = false;
    }
  }

  void _showReportDialog(String reviewId) {
    final reasonController = TextEditingController();

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Report Review',
          style: GoogleFonts.spaceGrotesk(
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        content: TextField(
          controller: reasonController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Reason for report',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.length < 3) return;
              Get.back();
              final ok = await _reviewController.reportReview(
                reviewId: reviewId,
                reason: reason,
              );
              if (ok) await _loadReviews();
            },
            child: Text(
              'Submit',
              style: GoogleFonts.inter(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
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
          'Doctor Profile',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: Obx(() {
        if (_doctorController.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final doctor = _doctorController.doctorProfile.value;
        if (doctor == null) {
          return Center(
            child: Text(
              'Doctor profile not found.',
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
          );
        }

        final profile = doctor.doctorProfile;

        return SingleChildScrollView(
          child: Column(
            children: [
              // Header banner
              Container(
                width: double.infinity,
                color: AppColors.white,
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Avatar
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: profile?.avatarUrl != null &&
                              profile!.avatarUrl!.isNotEmpty
                          ? ClipOval(
                              child: CachedNetworkImage(
                                imageUrl: profile.avatarUrl!,
                                width: 90,
                                height: 90,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => const Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                errorWidget: (_, __, ___) => const Icon(
                                  AppIcons.personBold,
                                  color: AppColors.primary,
                                  size: 44,
                                ),
                              ),
                            )
                          : const Icon(
                              AppIcons.personBold,
                              color: AppColors.primary,
                              size: 44,
                            ),
                    ),

                    const SizedBox(height: 16),

                    // Name
                    Text(
                      'Dr. ${doctor.fullName}',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Specialization
                    Text(
                      profile?.specialization ?? 'General Practitioner',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Stats row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildStatItem(
                          icon: AppIcons.starBold,
                          value:
                              profile?.rating.toStringAsFixed(1) ?? '0.0',
                          label: 'Rating',
                          color: const Color(0xFFF5A623),
                        ),
                        _buildDivider(),
                        _buildStatItem(
                          icon: AppIcons.work,
                          value: '${profile?.experienceYears ?? 0}+',
                          label: 'Years',
                          color: AppColors.primary,
                        ),
                        _buildDivider(),
                        _buildStatItem(
                          icon: AppIcons.money,
                          value:
                              '\$${profile?.consultationFee.toStringAsFixed(0) ?? '5'}',
                          label: 'Fee',
                          color: AppColors.dark,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Bio
              if (profile?.bio != null)
                Container(
                  width: double.infinity,
                  color: AppColors.white,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'About',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        profile!.bio!,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 12),

              // Info cards
              Container(
                width: double.infinity,
                color: AppColors.white,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Consultation Info',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () => Get.find<CallInviteController>()
                          .showPatientCannotStartCallSnackbar(),
                      behavior: HitTestBehavior.opaque,
                      child: _buildInfoRow(
                        icon: AppIcons.videoCall,
                        label: 'Consultation Type',
                        value: 'Video / Audio Call',
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      icon: AppIcons.timer,
                      label: 'Duration',
                      value: '30 minutes',
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      icon: AppIcons.payment,
                      label: 'Consultation Fee',
                      value:
                          '\$${profile?.consultationFee.toStringAsFixed(2) ?? '5.00'}',
                    ),
                  ],
                ),
              ),

              // Reviews
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Patient Reviews',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Obx(() {
                      if (_reviewsLoading.value) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        );
                      }

                      if (_reviews.isEmpty) {
                        return Text(
                          'No reviews yet.',
                          style: GoogleFonts.inter(
                            color: AppColors.textSecondary,
                          ),
                        );
                      }

                      return Column(
                        children: _reviews.map((review) {
                          final patient = review['patient'] as Map?;
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        patient?['fullName']?.toString() ??
                                            'Patient',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.dark,
                                        ),
                                      ),
                                    ),
                                    Row(
                                      children: List.generate(
                                        5,
                                        (i) => Icon(
                                          i < (review['rating'] as int? ?? 0)
                                              ? AppIcons.starBold
                                              : AppIcons.starOutline,
                                          size: 16,
                                          color: AppColors.warning,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _showReportDialog(
                                        review['id'] as String,
                                      ),
                                      icon: const Icon(
                                        AppIcons.flag,
                                        size: 18,
                                        color: AppColors.error,
                                      ),
                                      tooltip: 'Report',
                                    ),
                                  ],
                                ),
                                if (review['comment'] != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    review['comment'].toString(),
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 100),
            ],
          ),
        );
      }),

      // Book button
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: ElevatedButton(
          onPressed: () => Get.toNamed(AppRoutes.availabilityPicker),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            minimumSize: const Size(double.infinity, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            'Book Appointment',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(width: 1, height: 50, color: AppColors.border);
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppColors.textHint,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.dark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
