import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/payment_method.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/payment_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';

/// Small in-app payment invoice / receipt for a paid appointment.
class PaymentInvoiceScreen extends StatefulWidget {
  const PaymentInvoiceScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<PaymentInvoiceScreen> createState() => _PaymentInvoiceScreenState();
}

class _PaymentInvoiceScreenState extends State<PaymentInvoiceScreen> {
  bool _downloading = false;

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

  String _methodLabel(PaymentMethod? method) {
    if (method == null) {
      return 'EVC Plus';
    }
    return switch (method) {
      PaymentMethod.evcPlus => 'EVC Plus',
      PaymentMethod.eDahab => 'eDahab',
    };
  }

  String _shortReference(String? reference) {
    if (reference == null || reference.isEmpty) {
      return '—';
    }
    if (reference.length <= 14) {
      return reference;
    }
    return '${reference.substring(0, 6)}…${reference.substring(reference.length - 4)}';
  }

  Future<void> _downloadPdf() async {
    final provider = context.read<PaymentProvider>();
    setState(() => _downloading = true);
    final ok = await provider.downloadReceiptPdf(widget.appointmentId);
    if (!mounted) {
      return;
    }
    setState(() => _downloading = false);

    if (!ok || provider.receiptPdfBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Could not download receipt.'),
        ),
      );
      return;
    }

    await Printing.layoutPdf(
      onLayout: (_) async => provider.receiptPdfBytes!,
      name: 'invoice-${widget.appointmentId}.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.fieldFill,
      appBar: AppBar(
        backgroundColor: AppColors.fieldFill,
        elevation: 0,
        title: Text(
          'Receipt',
          style: AppTextStyles.heading4.copyWith(
            color: AppColors.secondary,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(AppIconly.arrowBack, color: AppColors.secondary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Consumer3<PaymentProvider, AppointmentProvider, DoctorProvider>(
        builder: (
          context,
          paymentProvider,
          appointmentProvider,
          doctorProvider,
          child,
        ) {
          final loading = (paymentProvider.isLoading &&
                  paymentProvider.currentPayment == null) ||
              (appointmentProvider.isLoading &&
                  appointmentProvider.currentAppointment == null);

          if (loading) {
            return const AppLoadingSpinner(message: 'Loading receipt...');
          }

          final payment = paymentProvider.currentPayment ??
              appointmentProvider.currentAppointment?.payment;
          final appointment = appointmentProvider.currentAppointment;
          final doctorName = _doctorName(doctorProvider);

          if (payment == null && appointment == null) {
            return Center(
              child: Text(
                paymentProvider.errorMessage ??
                    appointmentProvider.errorMessage ??
                    'Receipt not found.',
                style: AppTextStyles.bodySmall,
                textAlign: TextAlign.center,
              ),
            );
          }

          final amount = payment?.amount ?? appointment?.payment?.amount ?? 0;
          final method = payment?.method ?? appointment?.payment?.method;
          final reference = payment?.reference;
          final paidAt = payment?.paidAt ?? payment?.createdAt;
          final visitAt = appointment?.scheduledAt ??
              payment?.appointmentScheduledAt;

          return Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(28.w, 8.h, 28.w, 24.h),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 340.w),
                      child: _ReceiptCard(
                        brand: AppConfig.appName,
                        doctorName: doctorName,
                        amount: amount,
                        methodLabel: _methodLabel(method),
                        reference: _shortReference(reference),
                        paidAt: paidAt,
                        visitAt: visitAt,
                        queueNumber: appointment?.queueNumber,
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
                child: AppButton(
                  label: 'Download PDF',
                  icon: AppIconly.download,
                  variant: AppButtonVariant.outline,
                  isLoading: _downloading || paymentProvider.isDownloadingReceipt,
                  onPressed: _downloading || paymentProvider.isDownloadingReceipt
                      ? null
                      : _downloadPdf,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({
    required this.brand,
    required this.doctorName,
    required this.amount,
    required this.methodLabel,
    required this.reference,
    this.paidAt,
    this.visitAt,
    this.queueNumber,
  });

  final String brand;
  final String doctorName;
  final double amount;
  final String methodLabel;
  final String reference;
  final DateTime? paidAt;
  final DateTime? visitAt;
  final int? queueNumber;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 18.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            brand.toUpperCase(),
            style: AppTextStyles.overline.copyWith(
              color: AppColors.primaryDark,
              letterSpacing: 1.4,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            'Payment receipt',
            style: AppTextStyles.label.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          SizedBox(height: 18.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AppColors.successLight,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              'PAID',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.8,
              ),
            ),
          ),
          SizedBox(height: 14.h),
          Text(
            formatMoneyFixed(amount),
            style: AppTextStyles.heading1.copyWith(
              color: AppColors.secondary,
              fontSize: 36.sp,
              height: 1.05,
            ),
          ),
          if (queueNumber != null) ...[
            SizedBox(height: 16.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 12.h),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                children: [
                  Text(
                    'QUEUE NUMBER',
                    style: AppTextStyles.overline.copyWith(
                      color: AppColors.primaryDark,
                      letterSpacing: 1.1,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    '$queueNumber',
                    style: AppTextStyles.heading1.copyWith(
                      color: AppColors.secondary,
                      fontSize: 32.sp,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 18.h),
          Divider(height: 1.h, color: AppColors.divider),
          SizedBox(height: 6.h),
          _ReceiptRow(label: 'Doctor', value: doctorName),
          if (visitAt != null)
            _ReceiptRow(
              label: 'Visit',
              value: formatAppointmentDateTime(visitAt!),
            ),
          _ReceiptRow(label: 'Method', value: methodLabel),
          _ReceiptRow(label: 'Reference', value: reference),
          if (paidAt != null)
            _ReceiptRow(
              label: 'Paid on',
              value: formatShortDate(paidAt!),
            ),
        ],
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
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 9.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.label.copyWith(
                color: AppColors.secondary,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
