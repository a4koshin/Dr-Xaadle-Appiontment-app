import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../controllers/appointmentController.dart';
import '../../controllers/renewalController.dart';
import '../../data/models/appointmentModel.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';
import '../../app/theme/appIcons.dart';

class PatientHistoryPage extends StatefulWidget {
  const PatientHistoryPage({super.key});

  @override
  State<PatientHistoryPage> createState() => _PatientHistoryPageState();
}

class _PatientHistoryPageState extends State<PatientHistoryPage>
    with SingleTickerProviderStateMixin {
  final AppointmentController _appointmentController =
      Get.find<AppointmentController>();
  final RenewalController _renewalController = Get.find<RenewalController>();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _appointmentController.fetchMyAppointments();
  }

  @override
  void dispose() {
    _tabController.dispose();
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
          'History',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 2.5,
          labelStyle: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          tabs: const [
            Tab(text: 'Appointments'),
            Tab(text: 'Prescriptions'),
            Tab(text: 'Payments'),
          ],
        ),
      ),
      body: Obx(() {
        if (_appointmentController.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final appointments = _appointmentController.appointments;
        final withPrescriptions =
            appointments.where((a) => a.prescription != null).toList();
        final withPayments =
            appointments.where((a) => a.payment != null).toList();

        return TabBarView(
          controller: _tabController,
          children: [
            _buildAppointmentsTab(appointments),
            _buildPrescriptionsTab(withPrescriptions),
            _buildPaymentsTab(withPayments),
          ],
        );
      }),
    );
  }

  Widget _buildAppointmentsTab(List<AppointmentModel> appointments) {
    if (appointments.isEmpty) {
      return _emptyState(
        icon: AppIcons.calendar,
        title: 'No appointments yet',
      );
    }

    final sorted = [...appointments]
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      itemBuilder: (context, index) => _appointmentCard(sorted[index]),
    );
  }

  Widget _buildPrescriptionsTab(List<AppointmentModel> appointments) {
    if (appointments.isEmpty) {
      return _emptyState(
        icon: AppIcons.medication,
        title: 'No prescriptions yet',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        final appt = appointments[index];
        final rx = appt.prescription!;
        return GestureDetector(
          onTap: () => Get.toNamed(
            AppRoutes.prescription,
            arguments: appt.id,
          ),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    AppIcons.medication,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rx.diagnosis,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.dark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        DateFormat('MMM d, yyyy').format(appt.scheduledAt),
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Obx(() => IconButton(
                  tooltip: 'Request renewal',
                  onPressed: _renewalController.isSubmitting.value
                      ? null
                      : () => _renewalController.requestRenewal(
                            prescriptionId: rx.id,
                          ),
                  icon: const Icon(
                    AppIcons.refresh,
                    color: AppColors.primary,
                    size: 22,
                  ),
                )),
                const Icon(
                  AppIcons.chevronRight,
                  color: AppColors.textHint,
                  size: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaymentsTab(List<AppointmentModel> appointments) {
    if (appointments.isEmpty) {
      return _emptyState(
        icon: AppIcons.receipt,
        title: 'No payments yet',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        final appt = appointments[index];
        final payment = appt.payment!;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8874A).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  AppIcons.receipt,
                  color: Color(0xFFE8874A),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '\$${payment.amount.toStringAsFixed(2)}',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    Text(
                      '${payment.status} · ${DateFormat('MMM d, yyyy').format(appt.scheduledAt)}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _appointmentCard(AppointmentModel appt) {
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.appointmentStatus, arguments: appt.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('EEEE, MMM d · hh:mm a').format(appt.scheduledAt),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    appt.status,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              AppIcons.chevronRight,
              color: AppColors.textHint,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState({required IconData icon, required String title}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: AppColors.textHint),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
