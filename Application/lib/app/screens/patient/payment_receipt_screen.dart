import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../../router/app_router.dart';
import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/payment_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';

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
      if (!mounted) {
        return;
      }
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
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Consumer3<PaymentProvider, AppointmentProvider, DoctorProvider>(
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
            return SafeArea(
              child: Center(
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
              ),
            );
          }

          final doctorName = _doctorName(doctorProvider);

          return Stack(
            children: [
              const _SuccessAtmosphere(),
              SafeArea(
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => AppRouter.goPatientHome(context),
                        icon: Icon(
                          AppIconly.arrowBack,
                          color: AppColors.secondary,
                          size: 22.sp,
                        ),
                      ),
                    ),
                    Expanded(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 550),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, (1 - value) * 12),
                              child: child,
                            ),
                          );
                        },
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 28.w),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const _SuccessMark(),
                                SizedBox(height: 28.h),
                                Text(
                                  'Payment confirmed',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.heading1.copyWith(
                                    color: AppColors.secondary,
                                    fontSize: 30.sp,
                                    height: 1.15,
                                  ),
                                ),
                                SizedBox(height: 12.h),
                                Text(
                                  'Your consultation with $doctorName is reserved. '
                                  'We\'ll notify you as soon as the doctor approves.',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodyLarge.copyWith(
                                    color: AppColors.textSecondary,
                                    height: 1.55,
                                  ),
                                ),
                                if (appointment.queueNumber != null) ...[
                                  SizedBox(height: 22.h),
                                  _QueueBadge(
                                    queueNumber: appointment.queueNumber!,
                                  ),
                                ],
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
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        20.w,
                        8.h,
                        20.w,
                        16.h + bottomInset,
                      ),
                      child: Column(
                        children: [
                          AppButton(
                            label: 'View appointment',
                            icon: AppIconly.calendar,
                            onPressed: () {
                              AppRouter.goAppointment(
                                context,
                                widget.appointmentId,
                              );
                            },
                          ),
                          SizedBox(height: 12.h),
                          AppButton(
                            label: 'View receipt',
                            icon: AppIconly.download,
                            variant: AppButtonVariant.outline,
                            onPressed: () {
                              AppRouter.goPaymentInvoice(
                                context,
                                widget.appointmentId,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SuccessAtmosphere extends StatelessWidget {
  const _SuccessAtmosphere();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primaryLight.withValues(alpha: 0.95),
              AppColors.scaffoldBackground,
              AppColors.scaffoldBackground,
            ],
            stops: const [0.0, 0.42, 1.0],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 108.w,
      height: 108.h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 108.w,
            height: 108.h,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.10),
            ),
          ),
          Container(
            width: 78.w,
            height: 78.h,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.18),
            ),
          ),
          Container(
            width: 56.w,
            height: 56.h,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              color: AppColors.textOnPrimary,
              size: 30.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueBadge extends StatelessWidget {
  const _QueueBadge({required this.queueNumber});

  final int queueNumber;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            'YOUR QUEUE NUMBER',
            style: AppTextStyles.overline.copyWith(
              color: AppColors.primaryDark,
              letterSpacing: 1.2,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            '$queueNumber',
            style: AppTextStyles.heading1.copyWith(
              color: AppColors.secondary,
              fontSize: 40.sp,
              height: 1,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Show this number when you arrive',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
