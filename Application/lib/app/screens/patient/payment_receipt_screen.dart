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
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
                  padding: EdgeInsets.all(24.w),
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
                      padding: EdgeInsets.symmetric(horizontal: 24.w),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const _SuccessIcon(),
                          SizedBox(height: 28.h),
                          Text(
                            'Payment received',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.heading2.copyWith(
                              color: AppColors.secondary,
                              fontSize: 28.sp,
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Text(
                            'Your visit with $doctorName is booked and awaiting doctor approval. We\'ll notify you when it\'s approved.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textMuted,
                              height: 1.5,
                              fontSize: 15.sp,
                            ),
                          ),
                          if (paymentProvider.errorMessage != null) ...[
                            SizedBox(height: 20.h),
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
                  padding: EdgeInsets.fromLTRB(20.w, 0.h, 20.w, 16.h),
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
          width: 112.w,
          height: 112.h,
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withValues(alpha: 0.55),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 80.w,
          height: 80.h,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_rounded,
            color: AppColors.textOnPrimary,
            size: 44.sp,
          ),
        ),
      ],
    );
  }
}
