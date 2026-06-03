// ============================================
// Apple.NET - Custom Text Field
// Rounded corners (16px), gray background
// Optional prefix icon & suffix widget
// Error state with red border
// RTL-aware text direction, label above field
// ============================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class CustomTextField extends StatelessWidget {
  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final IconData? prefixIcon;
  final Widget? suffix;
  final String? errorText;
  final bool obscureText;
  final bool enabled;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final EdgeInsetsGeometry contentPadding;

  const CustomTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.focusNode,
    this.prefixIcon,
    this.suffix,
    this.errorText,
    this.obscureText = false,
    this.enabled = true,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onTap,
    this.validator,
    this.onFieldSubmitted,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label above the field
        if (label != null) ...[
          Text(
            label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFamily: 'NotoSansArabic',
              color: enabled ? AppColors.textPrimary : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Text field
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          obscureText: obscureText,
          enabled: enabled,
          maxLines: maxLines,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          onTap: onTap,
          validator: validator,
          onFieldSubmitted: onFieldSubmitted,
          textDirection: _resolveTextDirection(context),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            fontFamily: 'NotoSansArabic',
            color: enabled ? AppColors.textPrimary : AppColors.textMuted,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              fontFamily: 'NotoSansArabic',
            ),
            filled: true,
            fillColor: enabled ? AppColors.surfaceVariant : AppColors.borderLight,
            contentPadding: contentPadding,
            prefixIcon: prefixIcon != null
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.md,
                      end: AppSpacing.sm,
                    ),
                    child: Icon(
                      prefixIcon,
                      size: 20,
                      color: hasError
                          ? AppColors.destructive
                          : AppColors.textSecondary,
                    ),
                  )
                : null,
            prefixIconConstraints: prefixIcon != null
                ? const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  )
                : null,
            suffixIcon: suffix != null
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: AppSpacing.md,
                    ),
                    child: suffix,
                  )
                : null,
            suffixIconConstraints: suffix != null
                ? const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  )
                : null,
            // Borders
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              borderSide: hasError
                  ? const BorderSide(color: AppColors.destructive, width: 1)
                  : BorderSide.none,
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              borderSide: BorderSide(
                color: hasError ? AppColors.destructive : AppColors.primary,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              borderSide: const BorderSide(color: AppColors.destructive, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              borderSide: const BorderSide(
                color: AppColors.destructive,
                width: 1.5,
              ),
            ),
            errorText: errorText,
            errorStyle: const TextStyle(
              fontSize: 11,
              fontFamily: 'NotoSansArabic',
              color: AppColors.destructive,
            ),
          ),
        ),
      ],
    );
  }

  /// Determines the text direction based on the app locale.
  /// Returns RTL for Arabic text, otherwise inherits from context.
  TextDirection? _resolveTextDirection(BuildContext context) {
    final locale = Localizations.localeOf(context);
    if (locale.languageCode == 'ar') {
      return TextDirection.rtl;
    }
    return null; // let Flutter auto-detect
  }
}
