import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../controllers/paymentController.dart';
import '../../data/models/paymentModel.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';
import '../../app/theme/appIcons.dart';

class ReceiptPage extends StatefulWidget {
  const ReceiptPage({super.key});

  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  final PaymentController _paymentController = Get.find<PaymentController>();
  final String? appointmentId = Get.arguments as String?;

  @override
  void initState() {
    super.initState();
    if (appointmentId != null) {
      _paymentController.fetchReceipt(appointmentId!);
    }
  }

  void _shareReceipt(PaymentModel receipt) {
    final method =
        receipt.method == 'EVC_PLUS' ? 'Hormuud EVC+' : 'Somtel E-Dahab';
    final date = receipt.paidAt != null
        ? DateFormat('MMM d, yyyy – hh:mm a').format(receipt.paidAt!)
        : 'N/A';
    final txId = receipt.transactionId ?? 'N/A';
    final text = '''Dr. Xaadle – Consultation Receipt

Reference:      ${receipt.reference.substring(0, 12).toUpperCase()}
Payment Method: $method
Phone:          ${receipt.phone}
Date:           $date
Transaction ID: $txId
Status:         ${receipt.status}
Total Paid:     \$${receipt.amount.toStringAsFixed(2)}

Thank you for choosing Dr. Xaadle.''';
    Share.share(text, subject: 'Dr. Xaadle Receipt');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Get.offAllNamed(AppRoutes.patientHome),
          child: const Icon(
            AppIcons.back,
            color: AppColors.dark,
            size: 20,
          ),
        ),
        title: Text(
          'Receipt',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: Obx(() {
        if (_paymentController.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final receipt = _paymentController.receipt.value;
        if (receipt == null) {
          return Center(
            child: Text(
              'Receipt not found.',
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Success icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  AppIcons.success,
                  color: AppColors.success,
                  size: 44,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Payment Successful!',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Your appointment is pending doctor approval.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 28),

              // Receipt card
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    // Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.dark,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Dr. Xaadle',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Consultation Receipt',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppColors.white.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Receipt details
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          _buildReceiptRow(
                            'Reference',
                            receipt.reference.substring(0, 12).toUpperCase(),
                          ),
                          _buildDivider(),
                          _buildReceiptRow(
                            'Payment Method',
                            receipt.method == 'EVC_PLUS'
                                ? 'Hormuud EVC+'
                                : 'Somtel E-Dahab',
                          ),
                          _buildDivider(),
                          _buildReceiptRow('Phone', receipt.phone),
                          _buildDivider(),
                          if (receipt.paidAt != null) ...[
                            _buildReceiptRow(
                              'Date',
                              DateFormat('MMM d, yyyy').format(receipt.paidAt!),
                            ),
                            _buildDivider(),
                            _buildReceiptRow(
                              'Time',
                              DateFormat('hh:mm a').format(receipt.paidAt!),
                            ),
                            _buildDivider(),
                          ],
                          if (receipt.transactionId != null) ...[
                            _buildReceiptRow(
                              'Transaction ID',
                              receipt.transactionId!,
                            ),
                            _buildDivider(),
                          ],
                          _buildReceiptRow(
                            'Status',
                            receipt.status,
                            valueColor: receipt.isSuccess
                                ? AppColors.success
                                : AppColors.error,
                          ),
                          _buildDivider(),

                          // Total
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Total Paid',
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.dark,
                                  ),
                                ),
                                Text(
                                  '\$${receipt.amount.toStringAsFixed(2)}',
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Share button
              OutlinedButton.icon(
                onPressed: () => _shareReceipt(receipt),
                icon: const Icon(AppIcons.share, size: 18),
                label: Text(
                  'Share Receipt',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: const BorderSide(color: AppColors.primary),
                ),
              ),

              const SizedBox(height: 12),

              // Go home button
              ElevatedButton(
                onPressed: () => Get.offAllNamed(AppRoutes.patientHome),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Back to Home',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // View appointments
              OutlinedButton(
                onPressed: () => Get.offAllNamed(AppRoutes.appointments),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.dark,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: Text(
                  'View My Appointments',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildReceiptRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(color: AppColors.border, height: 1);
  }
}
