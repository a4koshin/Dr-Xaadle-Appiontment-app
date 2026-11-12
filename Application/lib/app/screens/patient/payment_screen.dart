import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/payment_method.dart';
import '../../state/appointment_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/payment_preferences_provider.dart';
import '../../state/payment_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'patient_formatters.dart';
import 'widgets/booking_flow_header.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.appointmentId});

  final String appointmentId;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen>
    with WidgetsBindingObserver {
  final _phoneController = TextEditingController();
  PaymentProvider? _paymentProvider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _paymentProvider ??= context.read<PaymentProvider>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final paymentProvider = context.read<PaymentProvider>();
      _paymentProvider = paymentProvider;
      paymentProvider.clearPaymentFlow();
      paymentProvider.setSelectedMethod(PaymentMethod.evcPlus.value);

      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser == null) {
        await authProvider.loadCurrentUser();
      }

      if (!mounted) {
        return;
      }

      final userId = authProvider.currentUser?.id;
      if (userId != null) {
        final preferencesProvider = context.read<PaymentPreferencesProvider>();
        await preferencesProvider.loadPreferences(
          userId: userId,
          fallbackPhone: authProvider.currentUser?.phone,
        );

        if (!mounted) {
          return;
        }

        final savedPhone = preferencesProvider.evcPlusPhone;
        if (savedPhone != null && savedPhone.isNotEmpty) {
          _phoneController.text = phoneLocalPart(savedPhone);
        }
      }

      setState(() {});

      _reloadAppointment();
      context.read<DoctorProvider>().loadProfile();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Leaving this screen must not auto-start another charge.
    _paymentProvider?.abandonWaitingWithoutRetry();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _reloadAppointment();
    }
  }

  void _reloadAppointment() {
    context.read<AppointmentProvider>().loadAppointmentById(
      widget.appointmentId,
    );
  }

  String _normalizePhone(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('252')) {
      return digits;
    }
    if (digits.startsWith('0')) {
      return '252${digits.substring(1)}';
    }
    return '252$digits';
  }

  Future<void> _handlePay() async {
    final paymentProvider = context.read<PaymentProvider>();
    if (!paymentProvider.canStartNewPayment) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A payment is already in progress. Approve USSD on your phone.',
          ),
        ),
      );
      return;
    }

    final normalized = _normalizePhone(_phoneController.text.trim());

    if (normalized.length < 11) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid EVC Plus number')),
      );
      return;
    }

    paymentProvider.setPaymentPhone(normalized);

    final success = await paymentProvider.payWithEvcUssd(
      appointmentId: widget.appointmentId,
    );

    if (!success || !mounted) {
      return;
    }

    AppRouter.goPaymentReceipt(context, widget.appointmentId);
  }

  double _readAmount(AppointmentProvider appointmentProvider) {
    final appointment = appointmentProvider.currentAppointment;
    final payment = appointment?.payment;
    if (payment != null) {
      return payment.amount;
    }
    if (appointment?.consultationFee != null) {
      return appointment!.consultationFee!;
    }

    final doctor = context.read<DoctorProvider>().doctorUser?.doctorProfile;
    return doctor?.consultationFee ?? 0;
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
          builder:
              (
                context,
                paymentProvider,
                appointmentProvider,
                doctorProvider,
                child,
              ) {
                final appointment = appointmentProvider.currentAppointment;
                final amount = _readAmount(appointmentProvider);
                final doctorName = _doctorName(doctorProvider);

                if (appointmentProvider.isLoading && appointment == null) {
                  return const AppLoadingSpinner(message: 'Loading payment...');
                }

                return Column(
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
                              subtitle: 'Payment',
                              activeStep: 5,
                              totalSteps: 6,
                            ),
                            SizedBox(height: 20.h),
                            _EvcSummaryCard(
                              amount: amount,
                              doctorName: doctorName,
                            ),
                            SizedBox(height: 24.h),
                            Text(
                              'EVC Plus number',
                              style: AppTextStyles.label.copyWith(
                                color: AppColors.secondary,
                              ),
                            ),
                            SizedBox(height: 10.h),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    AppIconly.phone,
                                    size: 18.sp,
                                    color: AppColors.textMuted,
                                  ),
                                  SizedBox(width: 10.w),
                                  Text(
                                    '+252',
                                    style: AppTextStyles.label.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: TextField(
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      textInputAction: TextInputAction.done,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      style: AppTextStyles.label.copyWith(
                                        color: AppColors.secondary,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: '618 555 0142',
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          vertical: 14.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 16.h),
                            Container(
                              padding: EdgeInsets.all(14.w),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    AppIconly.info,
                                    color: AppColors.primary,
                                    size: 18.sp,
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: Text(
                                      'You will get a Hormuud USSD prompt on this number. Enter your EVC Plus PIN on your phone — never in this app.',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.primaryDark,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (paymentProvider.isAwaitingUssd) ...[
                              SizedBox(height: 16.h),
                              Container(
                                padding: EdgeInsets.all(14.w),
                                decoration: BoxDecoration(
                                  color: AppColors.warningLight,
                                  borderRadius: BorderRadius.circular(12.r),
                                  border: Border.all(color: AppColors.warning),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Waiting for USSD approval',
                                      style: AppTextStyles.label.copyWith(
                                        color: AppColors.secondary,
                                      ),
                                    ),
                                    SizedBox(height: 6.h),
                                    Text(
                                      paymentProvider.statusMessage ??
                                          'Approve the Hormuud prompt and enter your EVC Plus PIN on your phone.',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textMuted,
                                        height: 1.4,
                                      ),
                                    ),
                                    SizedBox(height: 12.h),
                                    const LinearProgressIndicator(),
                                  ],
                                ),
                              ),
                            ],
                            if (paymentProvider.errorMessage != null) ...[
                              SizedBox(height: 16.h),
                              AppErrorBox(
                                message: paymentProvider.errorMessage!,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(20.w, 0.h, 20.w, 8.h),
                      child: AppButton(
                        label: paymentProvider.isAwaitingUssd
                            ? 'Waiting for phone approval…'
                            : 'Send payment request',
                        icon: AppIconly.wallet,
                        isLoading: paymentProvider.isLoading,
                        onPressed:
                            paymentProvider.canStartNewPayment &&
                                !paymentProvider.isLoading
                            ? _handlePay
                            : null,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: TextButton(
                        onPressed: () {
                          paymentProvider.abandonWaitingWithoutRetry();
                          Navigator.of(context).pop();
                        },
                        child: Text(
                          paymentProvider.isAwaitingUssd
                              ? 'Leave without retrying'
                              : 'Cancel',
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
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

class _EvcSummaryCard extends StatelessWidget {
  const _EvcSummaryCard({required this.amount, required this.doctorName});

  final double amount;
  final String doctorName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44.w,
                height: 44.h,
                padding: EdgeInsets.all(6.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Image.asset(
                  'assets/images/EvcPlus.png',
                  fit: BoxFit.contain,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EVC Plus',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.textOnSecondary,
                        fontSize: 16.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Hormuud • Mobile money',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.heroMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20.h),
          Text(
            'Amount to pay',
            style: AppTextStyles.caption.copyWith(color: AppColors.heroMuted),
          ),
          SizedBox(height: 4.h),
          Text(
            formatMoneyFixed(amount),
            style: AppTextStyles.heading2.copyWith(
              color: AppColors.textOnSecondary,
              fontSize: 32.sp,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Video consultation • $doctorName',
            style: AppTextStyles.caption.copyWith(color: AppColors.heroMuted),
          ),
        ],
      ),
    );
  }
}
