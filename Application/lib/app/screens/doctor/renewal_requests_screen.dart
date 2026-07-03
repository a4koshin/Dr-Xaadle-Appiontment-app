import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/renewal_request_model.dart';
import '../../state/renewal_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../patient/patient_formatters.dart';
import 'widgets/respond_renewal_dialog.dart';

class RenewalRequestsScreen extends StatefulWidget {
  const RenewalRequestsScreen({super.key});

  @override
  State<RenewalRequestsScreen> createState() => _RenewalRequestsScreenState();
}

class _RenewalRequestsScreenState extends State<RenewalRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RenewalProvider>().loadPendingRequests();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Renewal requests')),
      body: RefreshIndicator(
        onRefresh: () => context.read<RenewalProvider>().loadPendingRequests(),
        child: Consumer<RenewalProvider>(
          builder: (context, renewalProvider, child) {
            if (renewalProvider.isLoading &&
                renewalProvider.pendingRequests.isEmpty) {
              return const AppLoadingSpinner(message: 'Loading requests...');
            }

            final requests = renewalProvider.pendingRequests;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                if (renewalProvider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AppErrorBox(message: renewalProvider.errorMessage!),
                  ),
                if (requests.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 80),
                    child: Center(
                      child: Text(
                        'No pending renewal requests.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  )
                else
                  ...requests.map(
                    (request) => _RenewalRequestCard(request: request),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RenewalRequestCard extends StatelessWidget {
  const _RenewalRequestCard({required this.request});

  final RenewalRequestModel request;

  @override
  Widget build(BuildContext context) {
    final patientName = request.patient?.fullName ?? 'Patient';
    final medications = request.sourcePrescription.medications
        .map((m) => '${m.name} ${m.dosage}')
        .join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(patientName, style: AppTextStyles.label),
              ),
              if (request.createdAt != null)
                Text(
                  formatShortDate(request.createdAt!),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _InfoRow(label: 'Medication', value: medications),
          if (request.patientNote != null &&
              request.patientNote!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _InfoRow(label: 'Notes', value: request.patientNote!),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Reject',
                  variant: AppButtonVariant.outline,
                  onPressed: () => RespondRenewalDialog.run(
                    context,
                    request.id,
                    approve: false,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  label: 'Approve',
                  onPressed: () => RespondRenewalDialog.run(
                    context,
                    request.id,
                    approve: true,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(value, style: AppTextStyles.bodySmall),
      ],
    );
  }
}
