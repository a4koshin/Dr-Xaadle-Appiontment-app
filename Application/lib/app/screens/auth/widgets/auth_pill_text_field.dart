import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import 'auth_field_shell.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AuthPillTextField extends FormField<String> {
  AuthPillTextField({
    super.key,
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    super.validator,
    List<TextInputFormatter>? inputFormatters,
    Iterable<String>? autofillHints,
  }) : super(
          initialValue: controller.text,
          builder: (field) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthFieldShell(
                  hasError: field.hasError,
                  padding: EdgeInsets.symmetric(
                    horizontal: icon != null ? 14 : 16,
                  ),
                  builder: (focusNode) {
                    return Row(
                      children: [
                        if (icon != null) ...[
                          Icon(
                            icon,
                            size: 17.sp,
                            color: focusNode.hasFocus
                                ? AppColors.primary
                                : AppColors.textMuted,
                          ),
                          SizedBox(width: 10.w),
                        ],
                        Expanded(
                          child: TextField(
                            focusNode: focusNode,
                            controller: controller,
                            obscureText: obscureText,
                            keyboardType: keyboardType,
                            textInputAction: textInputAction,
                            autofillHints: autofillHints,
                            inputFormatters: inputFormatters,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textPrimary,
                              fontSize: 15.sp,
                            ),
                            decoration: InputDecoration(
                              hintText: hint,
                              hintStyle: AppTextStyles.body.copyWith(
                                color: AppColors.textMuted,
                                fontSize: 15.sp,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 12.h),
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
                    padding: EdgeInsets.only(top: 6.h, left: 4.w),
                    child: Text(
                      field.errorText!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.error,
                        fontSize: 11.sp,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
}
