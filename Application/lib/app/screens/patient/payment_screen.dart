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

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final paymentProvider = context.read<PaymentProvider>();
      paymentProvider.clearPaymentFlow();
      paymentProvider.setSelectedMethod(PaymentMethod.evcPlus.value);

      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser == null) {
        await authProvider.loadCurrentUser();
      }

      if (!mounted) {
        return;
      }

      final preferencesProvider = context.read<PaymentPreferencesProvider>();
      await preferencesProvider.loadPreferences(
        fallbackPhone: authProvider.currentUser?.phone,
      );

      if (!mounted) {
        return;
      }

      final savedPhone = preferencesProvider.evcPlusPhone;
      if (savedPhone != null && savedPhone.isNotEmpty) {
        _phoneController.text = phoneLocalPart(savedPhone);
      }

      setState(() {});

      context.read<AppointmentProvider>().loadAppointmentById(
            widget.appointmentId,
          );
      context.read<DoctorProvider>().loadProfile();
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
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
    final normalized = _normalizePhone(_phoneController.text.trim());

    if (normalized.length < 11) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid EVC Plus number')),
      );
      return;
    }

    paymentProvider.setPaymentPhone(normalized);

    final success = await paymentProvider.initiatePayment(
      appointmentId: widget.appointmentId,
    );

    if (!success || !mounted) {
      return;
    }

    AppRouter.goPaymentConfirm(context, widget.appointmentId);
  }

  double _readAmount(AppointmentProvider appointmentProvider) {
    final payment = appointmentProvider.currentAppointment?.payment;
    if (payment != null) {
      return payment.amount;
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
          builder: (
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
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BookingFlowHeader(
                          doctorName: doctorName,
                          subtitle: 'Payment',
                          activeStep: 5,
                          totalSteps: 6,
                        ),
                        const SizedBox(height: 20),
                        _EvcSummaryCard(
                          amount: amount,
                          doctorName: doctorName,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'EVC Plus number',
                          style: AppTextStyles.label.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                AppIconly.phone,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '+252',
                                style: AppTextStyles.label.copyWith(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.done,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  style: AppTextStyles.label.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.secondary,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: '618 555 0142',
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                AppIconly.info,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  "You'll receive a USSD prompt on your phone to confirm with your EVC Plus PIN.",
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.primaryDark,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (paymentProvider.errorMessage != null) ...[
                          const SizedBox(height: 16),
                          AppErrorBox(message: paymentProvider.errorMessage!),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: AppButton(
                    label: 'Send payment request',
                    icon: AppIconly.wallet,
                    isLoading: paymentProvider.isLoading,
                    onPressed:
                        paymentProvider.isLoading ? null : _handlePay,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextButton(
                    onPressed: paymentProvider.isLoading
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w700,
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
  const _EvcSummaryCard({
    required this.amount,
    required this.doctorName,
  });

  final double amount;
  final String doctorName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Image.asset(
                  'assets/images/EvcPlus.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EVC Plus',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.textOnSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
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
          const SizedBox(height: 20),
          Text(
            'Amount to pay',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.heroMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatMoneyFixed(amount),
            style: AppTextStyles.heading2.copyWith(
              color: AppColors.textOnSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Video consultation • $doctorName',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.heroMuted,
            ),
          ),
        ],
      ),
    );
  }
}
