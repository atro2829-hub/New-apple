// ============================================
// Apple.NET - Profile Page
// Edit profile photo, name, phone, location,
// notification toggle, password change,
// and account deletion
// ============================================

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../services/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/green_button.dart';
import '../auth/auth_screen.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _selectedProvinceId;
  String? _selectedProvinceName;
  String? _selectedDistrict;
  bool _notificationsEnabled = true;
  bool _autoRenew = false;
  String? _photoBase64;
  bool _isSaving = false;
  bool _isChangingPassword = false;
  bool _isDeleting = false;
  bool _showPasswordSection = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _populateFields();
    });
  }

  void _populateFields() {
    final auth = context.read<AuthProvider>();
    final user = auth.appUser;
    if (user == null) return;

    _nameController.text = user.displayName;
    _phoneController.text = user.phone;
    _selectedProvinceId = user.provinceId.isNotEmpty ? user.provinceId : null;
    _selectedProvinceName = user.provinceName.isNotEmpty ? user.provinceName : null;
    _selectedDistrict = user.district.isNotEmpty ? user.district : null;
    _photoBase64 = user.photoURL.isNotEmpty ? user.photoURL : null;
    setState(() {});
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 70,
    );

    if (image == null) return;

    try {
      final base64Str = await compressImageToBase64(image.path);
      setState(() => _photoBase64 = base64Str);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فشل ضغط الصورة')),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await AuthService.updateUserProfile(
        displayName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        provinceId: _selectedProvinceId ?? '',
        provinceName: _selectedProvinceName ?? '',
        district: _selectedDistrict ?? '',
        photoURL: _photoBase64 ?? '',
      );

      // Refresh the auth provider
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      await auth.refreshProfile();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ التغييرات بنجاح')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل حفظ التغييرات: ${e.toString().replaceAll('Exception: ', '')}')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _changePassword() async {
    final currentPass = _currentPasswordController.text;
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (currentPass.isEmpty || newPass.isEmpty || confirmPass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل جميع الحقول')),
      );
      return;
    }

    if (newPass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('كلمة المرور يجب أن تكون 6 أحرف على الأقل')),
      );
      return;
    }

    if (newPass != confirmPass) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('كلمة المرور غير متطابقة')),
      );
      return;
    }

    setState(() => _isChangingPassword = true);

    try {
      // Re-authenticate first
      final auth = context.read<AuthProvider>();
      final email = auth.email;
      await AuthService.signIn(email, currentPass);
      await AuthService.changePassword(newPass);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تغيير كلمة المرور بنجاح')),
      );
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      setState(() => _showPasswordSection = false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل تغيير كلمة المرور: ${e.toString().replaceAll('Exception: ', '')}')),
      );
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'حذف الحساب',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          content: const Text(
            'هل أنت متأكد؟ سيتم حذف حسابك وجميع بياناتك نهائياً ولا يمكن التراجع عن هذا الإجراء.',
            style: TextStyle(fontFamily: 'NotoSansArabic'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء', style: TextStyle(fontFamily: 'NotoSansArabic')),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
                'حذف نهائي',
                style: TextStyle(
                  color: AppColors.destructive,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    setState(() => _isDeleting = true);

    try {
      await AuthService.deleteAccount();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل حذف الحساب: ${e.toString().replaceAll('Exception: ', '')}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundGray,
        appBar: AppBar(
          title: const Text('الملف الشخصي'),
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
                // Profile photo
                _buildPhotoSection(),
                const SizedBox(height: AppSpacing.xxl),

                // Display name
                CustomTextField(
                  label: 'الاسم',
                  hint: 'أدخل اسمك',
                  controller: _nameController,
                  prefixIcon: Icons.person,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'أدخل الاسم' : null,
                ),
                const SizedBox(height: AppSpacing.md),

                // Phone
                CustomTextField(
                  label: 'رقم الهاتف',
                  hint: '7XXXXXXXX',
                  controller: _phoneController,
                  prefixIcon: Icons.phone,
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'أدخل رقم الهاتف';
                    if (!validateYemenPhone(v.trim())) return 'رقم الهاتف غير صالح';
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                // Province dropdown
                _buildProvinceDropdown(),
                const SizedBox(height: AppSpacing.md),

                // District dropdown
                _buildDistrictDropdown(),
                const SizedBox(height: AppSpacing.xxl),

                // Notification toggle
                _buildToggleRow(
                  icon: Icons.notifications,
                  title: 'الإشعارات',
                  value: _notificationsEnabled,
                  onChanged: (v) => setState(() => _notificationsEnabled = v),
                ),
                const SizedBox(height: AppSpacing.md),

                // Auto-renew toggle
                _buildToggleRow(
                  icon: Icons.refresh,
                  title: 'تجديد الاشتراك تلقائياً',
                  value: _autoRenew,
                  onChanged: (v) => setState(() => _autoRenew = v),
                ),
                const SizedBox(height: AppSpacing.md),

                // Language setting
                _buildLanguageRow(),
                const SizedBox(height: AppSpacing.xxl),

                // Change password
                _buildPasswordSection(),
                const SizedBox(height: AppSpacing.xxl),

                // Delete account
                _buildDeleteAccountButton(),
                const SizedBox(height: AppSpacing.xxl),

                // Save button
                GreenButton(
                  text: 'حفظ التغييرات',
                  icon: Icons.save,
                  isLoading: _isSaving,
                  onTap: _saveProfile,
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
  // Photo Section
  // ---------------------------------------------------------------------------

  Widget _buildPhotoSection() {
    return Center(
      child: GestureDetector(
        onTap: _pickImage,
        child: Stack(
          children: [
            CircleAvatar(
              radius: 56,
              backgroundColor: AppColors.lightGreen,
              backgroundImage: _photoBase64 != null
                  ? MemoryImage(base64Decode(_photoBase64!))
                  : null,
              child: _photoBase64 == null
                  ? Text(
                      _nameController.text.isNotEmpty
                          ? _nameController.text.substring(0, 1)
                          : '?',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                        fontFamily: 'NotoSansArabic',
                      ),
                    )
                  : null,
            ),
            // Edit overlay
            Positioned(
              bottom: 0,
              left: 0,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Dropdowns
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
                  _selectedDistrict = null; // Reset district
                });
              },
            ),
          ),
        ),
      ],
    );
  }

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
  // Toggle Row
  // ---------------------------------------------------------------------------

  Widget _buildToggleRow({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primaryHover,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Language Row
  // ---------------------------------------------------------------------------

  Widget _buildLanguageRow() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          const Icon(Icons.public, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          const Expanded(
            child: Text(
              'اللغة',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Text(
              'العربية',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Password Section
  // ---------------------------------------------------------------------------

  Widget _buildPasswordSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _showPasswordSection = !_showPasswordSection),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock, size: 20, color: AppColors.textSecondary),
                const SizedBox(width: AppSpacing.md),
                const Expanded(
                  child: Text(
                    'تغيير كلمة المرور',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ),
                Icon(
                  _showPasswordSection
                      ? Icons.expand_less
                      : Icons.expand_more,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),

        if (_showPasswordSection) ...[
          const SizedBox(height: AppSpacing.md),
          CustomTextField(
            label: 'كلمة المرور الحالية',
            hint: 'أدخل كلمة المرور الحالية',
            controller: _currentPasswordController,
            prefixIcon: Icons.lock,
            obscureText: true,
          ),
          const SizedBox(height: AppSpacing.md),
          CustomTextField(
            label: 'كلمة المرور الجديدة',
            hint: 'أدخل كلمة المرور الجديدة',
            controller: _newPasswordController,
            prefixIcon: Icons.vpn_key,
            obscureText: true,
          ),
          const SizedBox(height: AppSpacing.md),
          CustomTextField(
            label: 'تأكيد كلمة المرور',
            hint: 'أعد إدخال كلمة المرور الجديدة',
            controller: _confirmPasswordController,
            prefixIcon: Icons.vpn_key,
            obscureText: true,
          ),
          const SizedBox(height: AppSpacing.md),
          GreenButton(
            text: 'تغيير كلمة المرور',
            icon: Icons.check_circle,
            isLoading: _isChangingPassword,
            onTap: _changePassword,
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Delete Account
  // ---------------------------------------------------------------------------

  Widget _buildDeleteAccountButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: _isDeleting ? null : _deleteAccount,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.destructive,
          side: const BorderSide(color: AppColors.destructive),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xxl),
          ),
        ),
        child: _isDeleting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.destructive,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.delete, size: 18),
                  SizedBox(width: AppSpacing.sm),
                  Text(
                    'حذف الحساب',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
