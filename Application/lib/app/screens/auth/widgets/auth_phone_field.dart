import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../patient/patient_formatters.dart';
import 'auth_field_shell.dart';

class AuthPhoneField extends FormField<String> {
  AuthPhoneField({
    super.key,
    required TextEditingController controller,
    ValueChanged<String>? onSubmitted,
    String hintText = 'Phone number',
    String invalidMessage = 'Enter a valid phone number',
  }) : super(
          initialValue: controller.text,
          validator: (value) {
            final normalized = normalizePhoneNumber(value?.trim() ?? '');
            if (normalized.length < 11) {
              return invalidMessage;
            }
            return null;
          },
          builder: (field) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthFieldShell(
                  hasError: field.hasError,
                  builder: (focusNode) {
                    return Row(
                      children: [
                        Icon(
                          AppIconly.phone,
                          size: 17,
                          color: focusNode.hasFocus
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '+252',
                          style: AppTextStyles.label.copyWith(
                            color: focusNode.hasFocus
                                ? AppColors.primaryDark
                                : AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            focusNode: focusNode,
                            controller: controller,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.telephoneNumber],
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                            ),
                            decoration: InputDecoration(
                              hintText: hintText,
                              hintStyle: AppTextStyles.body.copyWith(
                                color: AppColors.textMuted,
                                fontSize: 15,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              isDense: true,
                            ),
                            onChanged: field.didChange,
                            onSubmitted: onSubmitted,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                if (field.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4),
                    child: Text(
                      field.errorText!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.error,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
}
