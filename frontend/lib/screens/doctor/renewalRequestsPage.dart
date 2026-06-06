import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/renewalController.dart';
import '../../app/theme/appColors.dart';
import '../../app/theme/appIcons.dart';

class RenewalRequestsPage extends StatefulWidget {
  const RenewalRequestsPage({super.key});

  @override
  State<RenewalRequestsPage> createState() => _RenewalRequestsPageState();
}

class _RenewalRequestsPageState extends State<RenewalRequestsPage> {
  final RenewalController _controller = Get.find<RenewalController>();

  @override
  void initState() {
    super.initState();
    _controller.fetchPending();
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
          child: const Icon(AppIcons.back, color: AppColors.dark, size: 20),
        ),
        title: Text(
          'Renewal Requests',
          style: GoogleFonts.spaceGrotesk(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.dark),
        ),
      ),
      body: Obx(() {
        if (_controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final list = _controller.pendingRenewals;
        if (list.isEmpty) {
          return Center(
            child: Text(
              'No pending renewal requests',
              style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final req = list[index];
            final patient = req['patient'] as Map<String, dynamic>?;
            final rx = req['sourcePrescription'] as Map<String, dynamic>?;
            final meds = (rx?['medications'] as List<dynamic>? ?? []).length;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    patient?['fullName']?.toString() ?? 'Patient',
                    style: GoogleFonts.spaceGrotesk(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rx?['diagnosis']?.toString() ?? 'Prescription',
                    style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  Text(
                    '$meds medication(s)',
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textHint),
                  ),
                  if (req['patientNote'] != null && req['patientNote'].toString().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Note: ${req['patientNote']}',
                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.dark),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _controller.isSubmitting.value
                              ? null
                              : () => _controller.decline(req['id'].toString()),
                          child: const Text('Decline'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _controller.isSubmitting.value
                              ? null
                              : () => _controller.approve(req['id'].toString()),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                          child: const Text('Approve'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}
