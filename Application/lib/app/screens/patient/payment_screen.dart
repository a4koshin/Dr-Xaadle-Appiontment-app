import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/payment_method.dart';
import '../../state/payment_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_text_field.dart';
import '../../../router/app_router.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PaymentProvider>().clearPaymentFlow();
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handlePay() async {
    final paymentProvider = context.read<PaymentProvider>();

    if (_phoneController.text.trim().length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid phone number')),
      );
      return;
    }

    paymentProvider.setPaymentPhone(_phoneController.text.trim());

    final success = await paymentProvider.initiatePayment(
      appointmentId: widget.appointmentId,
    );

    if (!success || !mounted) {
      return;
    }

    AppRouter.goPaymentConfirm(context, widget.appointmentId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Payment'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Consumer<PaymentProvider>(
            builder: (context, paymentProvider, child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Choose payment method', style: AppTextStyles.heading4),
                  const SizedBox(height: 16),
                  _MethodOption(
                    label: 'EVC Plus',
                    isSelected:
                        paymentProvider.selectedMethod == PaymentMethod.evcPlus.value,
                    onTap: () {
                      paymentProvider.setSelectedMethod(
                        PaymentMethod.evcPlus.value,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _MethodOption(
                    label: 'E-Dahab',
                    isSelected:
                        paymentProvider.selectedMethod == PaymentMethod.eDahab.value,
                    onTap: () {
                      paymentProvider.setSelectedMethod(
                        PaymentMethod.eDahab.value,
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  AppTextField(
                    controller: _phoneController,
                    label: 'Phone number',
                    hint: 'Enter payment phone number',
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 20),
                  if (paymentProvider.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: AppErrorBox(
                        message: paymentProvider.errorMessage!,
                      ),
                    ),
                  const Spacer(),
                  AppButton(
                    label: 'Continue',
                    isLoading: paymentProvider.isLoading,
                    onPressed:
                        paymentProvider.isLoading ? null : _handlePay,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MethodOption extends StatelessWidget {
  const _MethodOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 12),
            Text(label, style: AppTextStyles.label),
          ],
        ),
      ),
    );
  }
}
