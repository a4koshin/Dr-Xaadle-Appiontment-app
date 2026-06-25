import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/payment_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';

class PaymentReceiptScreen extends StatefulWidget {
  const PaymentReceiptScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<PaymentReceiptScreen> createState() => _PaymentReceiptScreenState();
}

class _PaymentReceiptScreenState extends State<PaymentReceiptScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PaymentProvider>().loadReceipt(widget.appointmentId);
      context.read<AppointmentProvider>().loadAppointmentById(
            widget.appointmentId,
          );
      context.read<DoctorProvider>().loadProfile();
    });
  }

  String _doctorName(DoctorProvider doctorProvider) {
    final name = doctorProvider.doctorUser?.fullName.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    return 'Dr. Xaadle';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer3<PaymentProvider, AppointmentProvider, DoctorProvider>(
          builder: (
            context,
            paymentProvider,
            appointmentProvider,
            doctorProvider,
            child,
          ) {
            final isLoading = (paymentProvider.isLoading &&
                    paymentProvider.currentPayment == null) ||
                (appointmentProvider.isLoading &&
                    appointmentProvider.currentAppointment == null);

            if (isLoading) {
              return const AppLoadingSpinner(message: 'Confirming booking...');
            }

            final appointment = appointmentProvider.currentAppointment;
            if (appointment == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    appointmentProvider.errorMessage ??
                        paymentProvider.errorMessage ??
                        'Could not load booking details.',
                    style: AppTextStyles.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final doctorName = _doctorName(doctorProvider);

            return Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const _SuccessIcon(),
                          const SizedBox(height: 28),
                          Text(
                            "You're booked!",
                            textAlign: TextAlign.center,
                            style: AppTextStyles.heading2.copyWith(
                              color: AppColors.secondary,
                              fontSize: 28,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Your video consultation with $doctorName is confirmed. We\'ll remind you before it starts.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textMuted,
                              height: 1.5,
                              fontSize: 15,
                            ),
                          ),
                          if (paymentProvider.errorMessage != null) ...[
                            const SizedBox(height: 20),
                            AppErrorBox(
                              message: paymentProvider.errorMessage!,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: AppButton(
                    label: 'View my appointments',
                    onPressed: () {
                      AppRouter.goPatientVisitsTab(context);
                    },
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

class _SuccessIcon extends StatelessWidget {
  const _SuccessIcon();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withValues(alpha: 0.55),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 80,
          height: 80,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            color: AppColors.textOnPrimary,
            size: 44,
          ),
        ),
      ],
    );
  }
}
