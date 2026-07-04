import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/auth_provider.dart';
import '../../state/payment_preferences_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  final _phoneController = TextEditingController();

  bool _isSaving = false;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final authProvider = context.read<AuthProvider>();
    final preferencesProvider = context.read<PaymentPreferencesProvider>();

    if (authProvider.currentUser == null) {
      await authProvider.loadCurrentUser();
    }

    if (!mounted) {
      return;
    }

    final userId = authProvider.currentUser?.id;
    if (userId == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    await preferencesProvider.loadPreferences(
      userId: userId,
      fallbackPhone: authProvider.currentUser?.phone,
    );

    if (!mounted) {
      return;
    }

    final phone = preferencesProvider.evcPlusPhone;
    if (phone != null && phone.isNotEmpty) {
      _phoneController.text = phoneLocalPart(phone);
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _handleSave() async {
    final normalized = normalizePhoneNumber(_phoneController.text.trim());
    if (normalized.length < 11) {
      setState(() {
        _errorMessage = 'Enter a valid EVC Plus number.';
      });
      return;
    }

    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) {
      setState(() {
        _errorMessage = 'You must be signed in to save a payment method.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final preferencesProvider = context.read<PaymentPreferencesProvider>();
    final success = await preferencesProvider.saveEvcPlusPhone(
      userId,
      normalized,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
      if (!success) {
        _errorMessage = preferencesProvider.errorMessage;
      }
    });

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment method saved.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _PaymentMethodsHeader(),
            Expanded(
              child: _isLoading
                  ? const AppLoadingSpinner(message: 'Loading payment methods...')
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Manage your default mobile money account for consultations.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 20),
                          const _EvcMethodCard(),
                          const SizedBox(height: 20),
                          Text(
                            'EVC Plus number',
                            style: AppTextStyles.label.copyWith(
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
                                  color: AppColors.primaryDark,
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'This number is used by default when you pay for consultations. You can change it before each payment.',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.primaryDark,
                                      height: 1.4,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 16),
                            AppErrorBox(message: _errorMessage!),
                          ],
                          const SizedBox(height: 24),
                          AppButton(
                            label: 'Save payment method',
                            icon: AppIconly.wallet,
                            isLoading: _isSaving,
                            onPressed: _isSaving ? null : _handleSave,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentMethodsHeader extends StatelessWidget {
  const _PaymentMethodsHeader();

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
            'Payment methods',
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

class _EvcMethodCard extends StatelessWidget {
  const _EvcMethodCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Default',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primaryLight,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
