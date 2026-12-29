import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

/// Clean searchable country dial code + phone number input using `settings/phone-countries`.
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

  Future<void> _openCountryPicker(
    BuildContext context,
    List<PhoneCountryOption> effectiveList,
    String activeCode,
  ) async {
    final chosen = await showModalBottomSheet<PhoneCountryOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CountryPickerSheet(
        countries: effectiveList,
        selectedCode: activeCode,
        isArabic: isArabic,
      ),
    );
    if (chosen != null) {
      onCodeChanged(chosen.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveList = countries.isNotEmpty
        ? countries
        : const [kDefaultPhoneCountry];
    final activeOption = effectiveList.firstWhere(
      (c) => c.code == selectedCode,
      orElse: () => effectiveList.first,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: isArabic ? 'اختيار رمز الدولة' : 'Select country code',
          child: InkWell(
            onTap: enabled
                ? () => _openCountryPicker(
                    context,
                    effectiveList,
                    activeOption.code,
                  )
                : null,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              constraints: const BoxConstraints(minWidth: 112, minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? AppColors.darkOutline
                      : AppColors.lightSurfaceBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (activeOption.flag.trim().isNotEmpty) ...[
                    Text(
                      activeOption.flag.trim(),
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      activeOption.code,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: isDark
                            ? AppColors.darkText
                            : AppColors.brandNavy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                ],
              ),
            ),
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
              labelText:
                  labelText ?? (isArabic ? 'رقم الهاتف' : 'Phone Number'),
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

class _CountryPickerSheet extends StatefulWidget {
  const _CountryPickerSheet({
    required this.countries,
    required this.selectedCode,
    required this.isArabic,
  });

  final List<PhoneCountryOption> countries;
  final String selectedCode;
  final bool isArabic;

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.countries
        : widget.countries.where((c) {
            return c.nameAr.toLowerCase().contains(q) ||
                c.nameEn.toLowerCase().contains(q) ||
                c.code.toLowerCase().contains(q) ||
                c.code.replaceFirst('+', '').contains(q);
          }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.of(context).viewInsets.bottom + 12,
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.isArabic
                  ? 'اختر الدولة ورمز الاتصال'
                  : 'Select Country & Dial Code',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: widget.isArabic
                    ? 'ابحث باسم الدولة أو الرمز (مثال: اليمن أو 967)'
                    : 'Search by country name or code',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: widget.isArabic ? 'مسح البحث' : 'Clear',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        widget.isArabic
                            ? 'لا توجد دولة مطابقة للبحث.'
                            : 'No matching country found.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final item = filtered[index];
                        final selected = item.code == widget.selectedCode;
                        return ListTile(
                          minVerticalPadding: 12,
                          leading: Text(
                            item.flag.trim().isNotEmpty
                                ? item.flag.trim()
                                : '🌍',
                            style: const TextStyle(fontSize: 22),
                          ),
                          title: Text(
                            item.localizedName(widget.isArabic),
                            style: TextStyle(
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  item.code,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (selected) ...[
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.brandBlue,
                                ),
                              ],
                            ],
                          ),
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segmented OTP digit boxes wired to a single focused TextField (supports paste & autofill).
class OtpPinBoxes extends StatefulWidget {
  const OtpPinBoxes({
    super.key,
    required this.controller,
    this.length = 6,
    this.onCompleted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onCompleted;
  final bool enabled;

  @override
  State<OtpPinBoxes> createState() => _OtpPinBoxesState();
}

class _OtpPinBoxesState extends State<OtpPinBoxes> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleTextChange);
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleTextChange);
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleTextChange() {
    if (!mounted) return;
    setState(() {});
    final text = widget.controller.text.trim();
    if (text.length == widget.length && widget.onCompleted != null) {
      widget.onCompleted!(text);
    }
  }

  void _handleFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.controller.text;
    final len = widget.length.clamp(4, 8);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeIndex = value.length.clamp(0, len - 1);

    return GestureDetector(
      onTap: widget.enabled ? () => _focusNode.requestFocus() : null,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: 0.0,
            child: SizedBox(
              height: 56,
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                autofocus: true,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: len,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(len, (index) {
                final char = index < value.length ? value[index] : '';
                final isActive = _focusNode.hasFocus && index == activeIndex;
                return Expanded(
                  child: Container(
                    height: 56,
                    margin: EdgeInsets.symmetric(
                      horizontal: index == 0 || index == len - 1 ? 2 : 4,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isActive
                            ? AppColors.brandBlue
                            : char.isNotEmpty
                            ? AppColors.brandBlue.withValues(alpha: 0.55)
                            : (isDark
                                  ? AppColors.darkOutline
                                  : AppColors.lightSurfaceBorder),
                        width: isActive ? 2.0 : 1.2,
                      ),
                    ),
                    child: Text(
                      char,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.darkText
                            : AppColors.brandNavy,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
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
            color: isDark
                ? AppColors.darkOutline
                : AppColors.lightSurfaceBorder,
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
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
                        color: isDark
                            ? AppColors.darkText
                            : AppColors.brandNavy,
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
