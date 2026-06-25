import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import 'auth_header_link.dart';

/// Split auth layout: dark header on top, white rounded sheet below.
class AuthSplitScaffold extends StatelessWidget {
  const AuthSplitScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.alternateActionLabel,
    this.onAlternateAction,
  });

  final String title;
  final String subtitle;
  final String? alternateActionLabel;
  final VoidCallback? onAlternateAction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.secondary,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(
                            AppIconly.arrowBack,
                            color: AppColors.textOnSecondary,
                            size: 20,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        const Spacer(),
                        if (alternateActionLabel != null &&
                            onAlternateAction != null)
                          AuthHeaderLink(
                            label: alternateActionLabel!,
                            onPressed: onAlternateAction!,
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles.heading2.copyWith(
                              color: AppColors.textOnSecondary,
                              fontSize: 28,
                              height: 1.15,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            subtitle,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.heroMuted,
                              fontSize: 14,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
