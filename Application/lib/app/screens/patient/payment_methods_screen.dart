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
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
                      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 24.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Manage your default mobile money account for consultations.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                          SizedBox(height: 20.h),
                          const _EvcMethodCard(),
                          SizedBox(height: 20.h),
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
                                  color: AppColors.primaryDark,
                                  size: 18.sp,
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: Text(
                                    'This number is used by default when you pay for consultations. You can change it before each payment.',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.primaryDark,
                                      height: 1.4,
                                      fontSize: 13.sp,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_errorMessage != null) ...[
                            SizedBox(height: 16.h),
                            AppErrorBox(message: _errorMessage!),
                          ],
                          SizedBox(height: 24.h),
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
      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12.r),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(12.r),
                child: SizedBox(
                  width: 40.w,
                  height: 40.h,
                  child: Icon(
                    AppIconly.arrowBack,
                    color: AppColors.secondary,
                    size: 20.sp,
                  ),
                ),
              ),
            ),
          ),
          Text(
            'Payment methods',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontSize: 17.sp,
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
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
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
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              'Default',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primaryLight,
                fontSize: 11.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
