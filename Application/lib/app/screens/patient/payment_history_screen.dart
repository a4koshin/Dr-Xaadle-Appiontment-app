import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/payment_status.dart';
import '../../models/payment_model.dart';
import '../../state/payment_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _downloadingAppointmentId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PaymentProvider>().loadMyPayments();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _visitLabel(PaymentModel payment) {
    final symptoms = payment.appointmentSymptoms?.trim();
    if (symptoms == null || symptoms.isEmpty) {
      return 'Consultation';
    }
    return symptoms;
  }

  List<PaymentModel> _filter(List<PaymentModel> payments) {
    if (_query.isEmpty) {
      return payments;
    }
    final query = _query.toLowerCase();
    return payments.where((payment) {
      final label = _visitLabel(payment).toLowerCase();
      final amount = payment.amount.toStringAsFixed(2);
      final method = payment.method.value.toLowerCase();
      final monthLabel = payment.appointmentScheduledAt != null
          ? formatMonthYearLabel(payment.appointmentScheduledAt!).toLowerCase()
          : '';
      return label.contains(query) ||
          amount.contains(query) ||
          method.contains(query) ||
          monthLabel.contains(query);
    }).toList();
  }

  Map<String, List<PaymentModel>> _groupByMonth(List<PaymentModel> payments) {
    final groups = <String, List<PaymentModel>>{};
    for (final payment in payments) {
      final date = payment.appointmentScheduledAt ??
          payment.paidAt ??
          payment.createdAt ??
          DateTime.now();
      final key = formatMonthYearLabel(date);
      groups.putIfAbsent(key, () => []).add(payment);
    }
    return groups;
  }

  double _monthTotal(List<PaymentModel> payments) {
    return payments
        .where((p) => p.status == PaymentStatus.success)
        .fold<double>(0, (sum, p) => sum + p.amount);
  }

  Future<void> _downloadReceipt(PaymentModel payment) async {
    final provider = context.read<PaymentProvider>();
    setState(() => _downloadingAppointmentId = payment.appointmentId);

    final success = await provider.downloadReceiptPdf(payment.appointmentId);

    if (!mounted) {
      return;
    }
    setState(() => _downloadingAppointmentId = null);

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Could not download receipt.',
          ),
        ),
      );
      return;
    }

    final bytes = provider.receiptPdfBytes;
    if (bytes == null) {
      return;
    }

    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'receipt-${payment.appointmentId}.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _PaymentHistoryHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Search by amount, visit, or method',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onChanged: (value) {
                  setState(() => _query = value.trim());
                },
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () =>
                    context.read<PaymentProvider>().loadMyPayments(),
                child: Consumer<PaymentProvider>(
                  builder: (context, paymentProvider, child) {
                    if (paymentProvider.isLoadingPayments &&
                        paymentProvider.payments.isEmpty) {
                      return const AppLoadingSpinner(
                        message: 'Loading payments...',
                      );
                    }

                    final filtered = _filter(paymentProvider.payments);

                    if (filtered.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        children: [
                          if (paymentProvider.errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: AppErrorBox(
                                message: paymentProvider.errorMessage!,
                              ),
                            ),
                          const SizedBox(height: 80),
                          Center(
                            child: Text(
                              paymentProvider.payments.isEmpty
                                  ? 'No payments yet.'
                                  : 'No payments match your search.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    final groups = _groupByMonth(filtered);

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      children: [
                        if (paymentProvider.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: AppErrorBox(
                              message: paymentProvider.errorMessage!,
                            ),
                          ),
                        ...groups.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: _MonthSection(
                              monthLabel: entry.key,
                              total: _monthTotal(entry.value),
                              payments: entry.value,
                              visitLabel: _visitLabel,
                              downloadingAppointmentId:
                                  _downloadingAppointmentId,
                              onDownload: _downloadReceipt,
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentHistoryHeader extends StatelessWidget {
  const _PaymentHistoryHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(12),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    AppIconly.arrowBack,
                    color: AppColors.secondary,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          Text(
            'Payments',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSection extends StatelessWidget {
  const _MonthSection({
    required this.monthLabel,
    required this.total,
    required this.payments,
    required this.visitLabel,
    required this.downloadingAppointmentId,
    required this.onDownload,
  });

  final String monthLabel;
  final double total;
  final List<PaymentModel> payments;
  final String Function(PaymentModel) visitLabel;
  final String? downloadingAppointmentId;
  final void Function(PaymentModel) onDownload;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                monthLabel,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.secondary,
                  fontSize: 15,
                ),
              ),
            ),
            Text(
              'Spent ${formatMoneyFixed(total)}',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...payments.map((payment) {
          return _PaymentTile(
            payment: payment,
            visitLabel: visitLabel(payment),
            isDownloading: downloadingAppointmentId == payment.appointmentId,
            onDownload: () => onDownload(payment),
          );
        }),
      ],
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.payment,
    required this.visitLabel,
    required this.isDownloading,
    required this.onDownload,
  });

  final PaymentModel payment;
  final String visitLabel;
  final bool isDownloading;
  final VoidCallback onDownload;

  Color get _statusColor {
    switch (payment.status) {
      case PaymentStatus.success:
        return AppColors.success;
      case PaymentStatus.failed:
        return AppColors.error;
      case PaymentStatus.refunded:
        return AppColors.textMuted;
      case PaymentStatus.pending:
        return AppColors.warning;
    }
  }

  String get _statusLabel {
    switch (payment.status) {
      case PaymentStatus.success:
        return 'Paid';
      case PaymentStatus.failed:
        return 'Failed';
      case PaymentStatus.refunded:
        return 'Refunded';
      case PaymentStatus.pending:
        return 'Pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = payment.appointmentScheduledAt;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visitLabel,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.secondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      date != null ? formatShortDate(date) : '—',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMoneyFixed(payment.amount),
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _statusLabel,
                      style: AppTextStyles.caption.copyWith(
                        color: _statusColor,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (payment.status == PaymentStatus.success) ...[
            const SizedBox(height: 10),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: isDownloading ? null : onDownload,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isDownloading)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(
                          AppIconly.download,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      const SizedBox(width: 6),
                      Text(
                        'Download Receipt',
                        style: AppTextStyles.label.copyWith(
                          color: AppColors.primary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
