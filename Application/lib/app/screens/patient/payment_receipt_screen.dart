import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/payment_status.dart';
import '../../state/payment_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';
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
    });
  }

  String _methodLabel(String method) {
    if (method == 'E_DAHAB') {
      return 'E-Dahab';
    }
    return 'EVC Plus';
  }

  String _statusLabel(PaymentStatus status) {
    if (status == PaymentStatus.success) return 'Success';
    if (status == PaymentStatus.failed) return 'Failed';
    if (status == PaymentStatus.refunded) return 'Refunded';
    return 'Pending';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Payment receipt'),
      ),
      body: Consumer<PaymentProvider>(
        builder: (context, paymentProvider, child) {
          if (paymentProvider.isLoading && paymentProvider.currentPayment == null) {
            return const AppLoadingSpinner(message: 'Loading receipt...');
          }

          final payment = paymentProvider.currentPayment;
          if (payment == null) {
            return Center(
              child: Text(
                paymentProvider.errorMessage ?? 'Receipt not found.',
                style: AppTextStyles.bodySmall,
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (paymentProvider.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: AppErrorBox(message: paymentProvider.errorMessage!),
                ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Amount', style: AppTextStyles.caption),
                    const SizedBox(height: 4),
                    Text(
                      '\$${payment.amount.toStringAsFixed(2)}',
                      style: AppTextStyles.heading2.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _ReceiptRow(
                      label: 'Status',
                      value: _statusLabel(payment.status),
                    ),
                    const SizedBox(height: 12),
                    _ReceiptRow(
                      label: 'Method',
                      value: _methodLabel(payment.method.value),
                    ),
                    const SizedBox(height: 12),
                    _ReceiptRow(label: 'Phone', value: payment.phone),
                    const SizedBox(height: 12),
                    _ReceiptRow(label: 'Reference', value: payment.reference),
                    if (payment.transactionId != null) ...[
                      const SizedBox(height: 12),
                      _ReceiptRow(
                        label: 'Transaction ID',
                        value: payment.transactionId!,
                      ),
                    ],
                    if (payment.paidAt != null) ...[
                      const SizedBox(height: 12),
                      _ReceiptRow(
                        label: 'Paid at',
                        value: formatAppointmentDateTime(payment.paidAt!),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Back to appointment',
                onPressed: () {
                  AppRouter.goAppointment(context, widget.appointmentId);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(label, style: AppTextStyles.bodySmall),
        ),
        Expanded(
          child: Text(value, style: AppTextStyles.label),
        ),
      ],
    );
  }
}
