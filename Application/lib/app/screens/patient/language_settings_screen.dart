import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/locale_provider.dart';
import '../../../l10n/app_localizations.dart';

class LanguageSettingsScreen extends StatelessWidget {
  const LanguageSettingsScreen({super.key});

  void _selectLocale(BuildContext context, Locale locale) {
    context.read<LocaleProvider>().setLocale(locale);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).languageChangedMessage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentLocale = Localizations.localeOf(context);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: Text(l10n.languageSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _LanguageTile(
            label: l10n.english,
            isSelected: currentLocale.languageCode == 'en',
            onTap: () => _selectLocale(context, const Locale('en')),
          ),
          const SizedBox(height: 12),
          _LanguageTile(
            label: l10n.somali,
            isSelected: currentLocale.languageCode == 'so',
            onTap: () => _selectLocale(context, const Locale('so')),
          ),
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.label.copyWith(color: AppColors.secondary),
              ),
            ),
            Icon(
              isSelected ? AppIconly.radioOn : AppIconly.radioOff,
              size: 22,
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
          ],
        ),
      ),
    );
  }
}
