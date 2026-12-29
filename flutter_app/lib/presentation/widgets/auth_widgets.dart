import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/config_models.dart';
import '../../domain/models/core_models.dart';

/// Default Yemen country option used before `settings/phone-countries` loads or as fallback.
const PhoneCountryOption kDefaultPhoneCountry = PhoneCountryOption(
  code: '+967',
  nameAr: 'اليمن',
  nameEn: 'Yemen',
  flag: '🇾🇪',
);

/// Clean country dial code + phone number input using `settings/phone-countries`.
class PhoneWithCountryField extends StatelessWidget {
  const PhoneWithCountryField({
    super.key,
    required this.controller,
    required this.countries,
    required this.selectedCode,
    required this.onCodeChanged,
    required this.isArabic,
    this.labelText,
    this.enabled = true,
    this.validator,
    this.fieldKey,
  });

  final TextEditingController controller;
  final List<PhoneCountryOption> countries;
  final String selectedCode;
  final ValueChanged<String> onCodeChanged;
  final bool isArabic;
  final String? labelText;
  final bool enabled;
  final FormFieldValidator<String>? validator;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final effectiveList = countries.isNotEmpty ? countries : const [kDefaultPhoneCountry];
    final activeCode = effectiveList.any((c) => c.code == selectedCode)
        ? selectedCode
        : effectiveList.first.code;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 132,
          child: DropdownButtonFormField<String>(
            value: activeCode,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: isArabic ? 'رمز الدولة' : 'Code',
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            ),
            items: effectiveList
                .map(
                  (c) => DropdownMenuItem<String>(
                    value: c.code,
                    child: Text(
                      '${c.flag.isNotEmpty ? '${c.flag} ' : ''}${c.code}',
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                )
                .toList(),
            onChanged: enabled
                ? (v) {
                    if (v != null) onCodeChanged(v);
                  }
                : null,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            key: fieldKey,
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: labelText ?? (isArabic ? 'رقم الهاتف' : 'Phone Number'),
              hintText: '777000000',
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
            validator: validator,
          ),
        ),
      ],
    );
  }
}

/// Branded outlined Google button respecting server `button_text_ar` / `button_text_en`.
class GoogleContinueButton extends StatelessWidget {
  const GoogleContinueButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: isDark ? AppColors.darkOutline : AppColors.lightSurfaceBorder,
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        ),
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'G',
                      style: TextStyle(
                        color: Color(0xFF4285F4),
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? AppColors.darkText : AppColors.brandNavy,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Selector chips for OTP delivery channels (`whatsapp`, `sms`, `email`).
class OtpChannelChips extends StatelessWidget {
  const OtpChannelChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
    required this.isArabic,
  });

  final List<OtpChannelOption> options;
  final String? selected;
  final ValueChanged<String> onSelect;
  final bool isArabic;

  IconData _iconFor(String ch) {
    switch (ch.toLowerCase()) {
      case 'whatsapp':
        return Icons.chat_rounded;
      case 'sms':
        return Icons.sms_outlined;
      case 'email':
        return Icons.mail_outline_rounded;
      default:
        return Icons.verified_user_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final isSelected = opt.channel == selected;
        return ChoiceChip(
          avatar: Icon(_iconFor(opt.channel), size: 17),
          label: Text(opt.localizedLabel(isArabic)),
          selected: isSelected,
          onSelected: (_) => onSelect(opt.channel),
        );
      }).toList(),
    );
  }
}

/// Parses server `expires_at` (`YYYY-MM-DD HH:MM:SS` or ISO-8601) safely.
DateTime? parseServerExpiry(String? raw) {
  final text = (raw ?? '').trim();
  if (text.isEmpty) return null;
  return DateTime.tryParse(text.replaceFirst(' ', 'T'));
}

String formatCountdownMmSs(int totalSeconds) {
  final safe = totalSeconds < 0 ? 0 : totalSeconds;
  final m = (safe ~/ 60).toString().padLeft(2, '0');
  final s = (safe % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
