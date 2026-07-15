import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/payment_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_text_field.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PaymentOtpScreen extends StatefulWidget {
  const PaymentOtpScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<PaymentOtpScreen> createState() => _PaymentOtpScreenState();
}

class _PaymentOtpScreenState extends State<PaymentOtpScreen> {
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _confirmPayment() async {
    final paymentProvider = context.read<PaymentProvider>();
    paymentProvider.setPaymentOtp(_otpController.text.trim());

    final success = await paymentProvider.confirmPayment();
    if (!success || !mounted) {
      return;
    }

    AppRouter.goPaymentReceipt(context, widget.appointmentId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Confirm payment'),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Enter OTP', style: AppTextStyles.heading3),
              SizedBox(height: 8.h),
              Text(
                'We sent a code to your phone. Enter it to confirm payment.',
                style: AppTextStyles.bodySmall,
              ),
              SizedBox(height: 28.h),
              AppTextField(
                controller: _otpController,
                label: 'OTP code',
                hint: 'Enter verification code',
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
              ),
              SizedBox(height: 20.h),
              Consumer<PaymentProvider>(
                builder: (context, paymentProvider, child) {
                  if (paymentProvider.errorMessage != null) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 16.h),
                      child: AppErrorBox(
                        message: paymentProvider.errorMessage!,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              Consumer<PaymentProvider>(
                builder: (context, paymentProvider, child) {
                  return AppButton(
                    label: 'Confirm payment',
                    isLoading: paymentProvider.isLoading,
                    onPressed:
                        paymentProvider.isLoading ? null : _confirmPayment,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
