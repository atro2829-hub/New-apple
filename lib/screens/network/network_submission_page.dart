// ============================================
// Apple.NET - Network Submission Page
// Submit a new network request form
// ============================================

import 'dart:convert';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../services/auth_provider.dart';
import '../../services/database_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/green_button.dart';
import '../auth/auth_screen.dart';

class NetworkSubmissionPage extends StatefulWidget {
  const NetworkSubmissionPage({super.key});

  @override
  State<NetworkSubmissionPage> createState() => _NetworkSubmissionPageState();
}

class _NetworkSubmissionPageState extends State<NetworkSubmissionPage> {
  final _formKey = GlobalKey<FormState>();
  final _networkNameController = TextEditingController();
  final _exactLocationController = TextEditingController();
  final _coverageController = TextEditingController();
  final _speedController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedProvinceId;
  String? _selectedProvinceName;
  String? _selectedDistrict;
  String _selectedNetworkType = 'WiFi';
  String? _imageBase64;
  bool _isSubmitting = false;

  static const _networkTypes = ['WiFi', 'LTE', 'Fiber', 'Satellite'];

  static const _networkTypeLabels = {
    'WiFi': 'واي فاي',
    'LTE': 'LTE',
    'Fiber': 'ألياف ضوئية',
    'Satellite': 'قمر صناعي',
  };

  @override
  void dispose() {
    _networkNameController.dispose();
    _exactLocationController.dispose();
    _coverageController.dispose();
    _speedController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 70,
    );

    if (image == null) return;

    try {
      final base64Str = await compressImageToBase64(image.path);
      setState(() => _imageBase64 = base64Str);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فشل ضغط الصورة')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedProvinceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر المحافظة')),
      );
      return;
    }

    if (_selectedDistrict == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر المديرية')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final auth = context.read<AuthProvider>();
      final user = auth.appUser!;

      await DatabaseService.push('networkSubmissions', {
        'userId': auth.uid,
        'userName': user.displayName,
        'userEmail': user.email,
        'userPhone': user.phone,
        'networkName': _networkNameController.text.trim(),
        'provinceId': _selectedProvinceId!,
        'provinceName': _selectedProvinceName ?? '',
        'district': _selectedDistrict!,
        'exactLocation': _exactLocationController.text.trim(),
        'networkType': _selectedNetworkType,
        'coverage': _coverageController.text.trim(),
        'speed': _speedController.text.trim(),
        'description': _descriptionController.text.trim(),
        'imageBase64': _imageBase64 ?? '',
        'status': 'pending',
        'createdAt': ServerValue.timestamp,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال الطلب بنجاح')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل إرسال الطلب: ${e.toString().replaceAll('Exception: ', '')}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColors.backgroundGray,
          appBar: AppBar(title: const Text('تقديم شبكة')),
          body: EmptyState(
            icon: Icons.lock,
            title: 'تسجيل الدخول مطلوب',
            subtitle: 'يجب تسجيل الدخول لتقديم شبكة جديدة',
            actionText: 'تسجيل الدخول',
            onAction: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AuthScreen()),
              );
            },
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundGray,
        appBar: AppBar(
          title: const Text('تقديم شبكة'),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header info
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: AppColors.lightGreen),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info, size: 20, color: AppColors.primary),
                      SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'أدخل بيانات الشبكة وسيتم مراجعتها من قبل الإدارة',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.primary,
                            fontFamily: 'NotoSansArabic',
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),

                // Network name (English only)
                CustomTextField(
                  label: 'اسم الشبكة',
                  hint: 'مثال: Apple Net',
                  controller: _networkNameController,
                  prefixIcon: Icons.wifi,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'أدخل اسم الشبكة';
                    // English letters, numbers, spaces, and hyphens only
                    if (!RegExp(r'^[a-zA-Z0-9\s\-]+$').hasMatch(v.trim())) {
                      return 'اسم الشبكة يجب أن يكون بالإنجليزية فقط';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                // Province dropdown
                _buildProvinceDropdown(),
                const SizedBox(height: AppSpacing.md),

                // District dropdown
                _buildDistrictDropdown(),
                const SizedBox(height: AppSpacing.md),

                // Exact location
                CustomTextField(
                  label: 'الموقع الدقيق',
                  hint: 'أدخل وصف الموقع الدقيق',
                  controller: _exactLocationController,
                  prefixIcon: Icons.location_on,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'أدخل الموقع' : null,
                ),
                const SizedBox(height: AppSpacing.md),

                // Network type dropdown
                _buildNetworkTypeDropdown(),
                const SizedBox(height: AppSpacing.md),

                // Coverage area
                CustomTextField(
                  label: 'نطاق التغطية',
                  hint: 'مثال: 500 متر',
                  controller: _coverageController,
                  prefixIcon: Icons.radio,
                ),
                const SizedBox(height: AppSpacing.md),

                // Speed
                CustomTextField(
                  label: 'السرعة',
                  hint: 'مثال: 10 Mbps',
                  controller: _speedController,
                  prefixIcon: Icons.speed,
                ),
                const SizedBox(height: AppSpacing.md),

                // Description
                CustomTextField(
                  label: 'الوصف',
                  hint: 'أضف وصفاً للشبكة...',
                  controller: _descriptionController,
                  prefixIcon: Icons.description,
                  maxLines: 4,
                ),
                const SizedBox(height: AppSpacing.md),

                // Image upload
                _buildImageUpload(),
                const SizedBox(height: AppSpacing.xxl),

                // Submit button
                GreenButton(
                  text: 'إرسال الطلب',
                  icon: Icons.send,
                  isLoading: _isSubmitting,
                  onTap: _submit,
                ),

                const SizedBox(height: AppSpacing.xxxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Province Dropdown
  // ---------------------------------------------------------------------------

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
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedProvinceId,
              isExpanded: true,
              hint: const Text(
                'اختر المحافظة',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textMuted,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              icon: const Icon(Icons.expand_more, size: 18),
              items: PROVINCES.map((p) => DropdownMenuItem(
                value: p.id,
                child: Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              )).toList(),
              onChanged: (value) {
                final province = PROVINCES.where((p) => p.id == value).firstOrNull;
                setState(() {
                  _selectedProvinceId = value;
                  _selectedProvinceName = province?.name;
                  _selectedDistrict = null;
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // District Dropdown
  // ---------------------------------------------------------------------------

  Widget _buildDistrictDropdown() {
    final districts = _selectedProvinceId != null
        ? getDistricts(_selectedProvinceId!)
        : <String>[];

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
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            color: _selectedProvinceId != null
                ? AppColors.surfaceVariant
                : AppColors.borderLight,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: districts.contains(_selectedDistrict) ? _selectedDistrict : null,
              isExpanded: true,
              hint: Text(
                _selectedProvinceId != null ? 'اختر المديرية' : 'اختر المحافظة أولاً',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textMuted,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              icon: const Icon(Icons.expand_more, size: 18),
              items: districts.map((d) => DropdownMenuItem(
                value: d,
                child: Text(
                  d,
                  style: const TextStyle(
                    fontSize: 14,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              )).toList(),
              onChanged: _selectedProvinceId != null
                  ? (value) => setState(() => _selectedDistrict = value)
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Network Type Dropdown
  // ---------------------------------------------------------------------------

  Widget _buildNetworkTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'نوع الشبكة',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedNetworkType,
              isExpanded: true,
              icon: const Icon(Icons.expand_more, size: 18),
              items: _networkTypes.map((type) => DropdownMenuItem(
                value: type,
                child: Text(
                  _networkTypeLabels[type] ?? type,
                  style: const TextStyle(
                    fontSize: 14,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              )).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedNetworkType = value);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Image Upload
  // ---------------------------------------------------------------------------

  Widget _buildImageUpload() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'صورة الشبكة (اختياري)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            width: double.infinity,
            height: _imageBase64 != null ? 180 : 120,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: _imageBase64 != null ? AppColors.primary : AppColors.borderLight,
                width: _imageBase64 != null ? 2 : 1,
              ),
            ),
            child: _imageBase64 != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: Image.memory(
                          base64Decode(_imageBase64!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _buildUploadPlaceholder(),
                        ),
                      ),
                      // Remove button
                      Positioned(
                        top: 8,
                        left: 8,
                        child: GestureDetector(
                          onTap: () => setState(() => _imageBase64 = null),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.destructive,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : _buildUploadPlaceholder(),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate, size: 32, color: AppColors.textMuted),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'اضغط لاختيار صورة',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textMuted,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ],
    );
  }
}
