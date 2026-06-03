import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_provider.dart';
import '../theme/app_colors.dart';
import '../utils/constants.dart';

// ---------------------------------------------------------------------------
// Location Selection Modal
// ---------------------------------------------------------------------------

class LocationModal extends StatefulWidget {
  const LocationModal({super.key});

  /// Shows the location modal as a bottom sheet.
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => const LocationModal(),
    );
  }

  @override
  State<LocationModal> createState() => _LocationModalState();
}

class _LocationModalState extends State<LocationModal> {
  Province? _selectedProvince;
  String? _selectedDistrict;
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Green gradient header
            _buildHeader(),
            // Body
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Province dropdown
                  _buildProvinceDropdown(),
                  const SizedBox(height: 16),

                  // District dropdown
                  _buildDistrictDropdown(),
                  const SizedBox(height: 24),

                  // Save button
                  _buildSaveButton(),
                  const SizedBox(height: 8),

                  // Skip button
                  _buildSkipButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Header
  // -----------------------------------------------------------------------

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.secondaryGreen, AppColors.primary],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Icon(
            Icons.map_outlined,
            size: 36,
            color: Colors.white,
          ),
          const SizedBox(height: 8),
          const Text(
            'حدد موقعك',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'اختر المحافظة والمديرية لتجربة أفضل',
            style: TextStyle(
              fontSize: 13,
              color: Colors.white70,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Province dropdown
  // -----------------------------------------------------------------------

  Widget _buildProvinceDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'المحافظة',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<Province>(
              value: _selectedProvince,
              isExpanded: true,
              hint: const Text(
                'اختر المحافظة',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 14,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textMuted),
              items: PROVINCES.map((p) {
                return DropdownMenuItem<Province>(
                  value: p,
                  child: Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                );
              }).toList(),
              onChanged: (province) {
                setState(() {
                  _selectedProvince = province;
                  _selectedDistrict = null;
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  // -----------------------------------------------------------------------
  // District dropdown
  // -----------------------------------------------------------------------

  Widget _buildDistrictDropdown() {
    final districts = _selectedProvince?.districts ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'المديرية',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: _selectedProvince == null
                ? AppColors.surfaceVariant.withValues(alpha: 0.5)
                : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedDistrict,
              isExpanded: true,
              hint: Text(
                _selectedProvince == null ? 'اختر المحافظة أولاً' : 'اختر المديرية',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 14,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textMuted),
              items: districts.map((d) {
                return DropdownMenuItem<String>(
                  value: d,
                  child: Text(
                    d,
                    style: const TextStyle(
                      fontSize: 14,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                );
              }).toList(),
              onChanged: _selectedProvince == null
                  ? null
                  : (district) {
                      setState(() => _selectedDistrict = district);
                    },
            ),
          ),
        ),
      ],
    );
  }

  // -----------------------------------------------------------------------
  // Save button
  // -----------------------------------------------------------------------

  Widget _buildSaveButton() {
    final canSave = _selectedProvince != null && _selectedDistrict != null;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        gradient: canSave
            ? const LinearGradient(
                colors: [AppColors.secondaryGreen, AppColors.primary],
              )
            : null,
        color: canSave ? null : AppColors.textMuted.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        boxShadow: canSave
            ? [
                BoxShadow(
                  color: AppColors.greenShadow,
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: canSave && !_isSaving ? _save : null,
          child: Center(
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'حفظ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Skip button
  // -----------------------------------------------------------------------

  Widget _buildSkipButton() {
    return TextButton(
      onPressed: () => Navigator.of(context).pop(),
      child: const Text(
        'تخطي',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
          fontFamily: 'NotoSansArabic',
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Save action
  // -----------------------------------------------------------------------

  Future<void> _save() async {
    if (_selectedProvince == null || _selectedDistrict == null) return;

    setState(() => _isSaving = true);

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.updateLocation(
      provinceId: _selectedProvince!.id,
      provinceName: _selectedProvince!.name,
      district: _selectedDistrict!,
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
    } else {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('فشل حفظ الموقع، حاول مرة أخرى'),
          backgroundColor: AppColors.destructive,
        ),
      );
    }
  }
}
