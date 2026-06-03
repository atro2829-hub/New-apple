import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/app_logo.dart';

// ---------------------------------------------------------------------------
// Auth mode enum
// ---------------------------------------------------------------------------

enum AuthMode { login, register, forgotPassword }

// ---------------------------------------------------------------------------
// Auth Screen
// ---------------------------------------------------------------------------

class AuthScreen extends StatefulWidget {
  final AuthMode initialMode;

  const AuthScreen({super.key, this.initialMode = AuthMode.login});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late AuthMode _mode;

  // Form & controllers
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _phoneController = TextEditingController();

  // Province / district
  Province? _selectedProvince;
  String? _selectedDistrict;

  // Obscure password
  bool _obscurePassword = true;

  // Animation
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    _phoneController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _switchMode(AuthMode newMode) {
    if (_mode == newMode) return;
    _animController.reverse().then((_) {
      setState(() => _mode = newMode);
      _formKey.currentState?.reset();
      _animController.forward();
    });
  }

  // ---------------------------------------------------------------------------
  // Submit
  // ---------------------------------------------------------------------------

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();

    switch (_mode) {
      case AuthMode.login:
        await authProvider.signIn(
          _emailController.text.trim(),
          _passwordController.text,
        );
        break;

      case AuthMode.register:
        await authProvider.register(
          _emailController.text.trim(),
          _passwordController.text,
          _displayNameController.text.trim(),
          phone: _phoneController.text.trim().isNotEmpty
              ? _phoneController.text.trim()
              : null,
          provinceId: _selectedProvince?.id,
          provinceName: _selectedProvince?.name,
          district: _selectedDistrict,
        );
        break;

      case AuthMode.forgotPassword:
        await authProvider.resetPassword(_emailController.text.trim());
        break;
    }

    // Show feedback
    if (!mounted) return;
    if (authProvider.error != null) {
      _showSnackBar(authProvider.error!, isError: true);
    } else if (_mode == AuthMode.forgotPassword) {
      _showSnackBar('تم إرسال رابط إعادة التعيين إلى بريدك الإلكتروني');
      _switchMode(AuthMode.login);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.destructive : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo
                      const Center(
                        child: AppleNetLogo(size: 72),
                      ),
                      const SizedBox(height: 32),

                      // Mode title
                      _buildModeTitle(),
                      const SizedBox(height: 24),

                      // Form fields
                      _buildFields(),
                      const SizedBox(height: 20),

                      // Error message
                      if (authProvider.error != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.destructive.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            authProvider.error!,
                            style: const TextStyle(
                              color: AppColors.destructive,
                              fontSize: 13,
                              fontFamily: 'NotoSansArabic',
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                      // Submit button
                      _buildSubmitButton(authProvider.isLoading),
                      const SizedBox(height: 16),

                      // Mode switch links
                      _buildModeSwitchLinks(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Mode title
  // ---------------------------------------------------------------------------

  Widget _buildModeTitle() {
    String title;
    String subtitle;
    switch (_mode) {
      case AuthMode.login:
        title = 'تسجيل الدخول';
        subtitle = 'أدخل بياناتك للوصول إلى حسابك';
        break;
      case AuthMode.register:
        title = 'إنشاء حساب';
        subtitle = 'أنشئ حسابك الجديد في Apple Net';
        break;
      case AuthMode.forgotPassword:
        title = 'نسيت كلمة المرور؟';
        subtitle = 'أدخل بريدك الإلكتروني لإعادة التعيين';
        break;
    }
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontFamily: 'NotoSansArabic',
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Fields
  // ---------------------------------------------------------------------------

  Widget _buildFields() {
    return Column(
      children: [
        // Email (all modes)
        _buildTextFormField(
          controller: _emailController,
          label: 'البريد الإلكتروني',
          hint: 'example@email.com',
          prefixIcon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'البريد الإلكتروني مطلوب';
            if (!validateEmail(v.trim())) return 'صيغة البريد غير صحيحة';
            return null;
          },
        ),
        const SizedBox(height: 12),

        // Password (login + register)
        if (_mode == AuthMode.login || _mode == AuthMode.register) ...[
          _buildTextFormField(
            controller: _passwordController,
            label: 'كلمة المرور',
            hint: '••••••••',
            prefixIcon: Icons.lock_outline,
            obscureText: _obscurePassword,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: AppColors.textMuted,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'كلمة المرور مطلوبة';
              if (v.length < 6) return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
              return null;
            },
          ),
          const SizedBox(height: 12),
        ],

        // Register-specific fields
        if (_mode == AuthMode.register) ...[
          // Display name
          _buildTextFormField(
            controller: _displayNameController,
            label: 'الاسم الكامل',
            hint: 'محمد أحمد',
            prefixIcon: Icons.person_outline,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'الاسم مطلوب';
              if (v.trim().length < 3) return 'الاسم يجب أن يكون 3 أحرف على الأقل';
              return null;
            },
          ),
          const SizedBox(height: 12),

          // Phone (optional)
          _buildTextFormField(
            controller: _phoneController,
            label: 'رقم الهاتف (اختياري)',
            hint: '7XXXXXXXX',
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: (v) {
              if (v != null && v.trim().isNotEmpty) {
                if (!validateYemenPhone(v.trim())) {
                  return 'رقم الهاتف غير صالح (يجب أن يكون رقم يمني)';
                }
              }
              return null;
            },
          ),
          const SizedBox(height: 12),

          // Province selector
          _buildProvinceDropdown(),
          const SizedBox(height: 12),

          // District selector
          if (_selectedProvince != null) ...[
            _buildDistrictDropdown(),
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Text form field helper
  // ---------------------------------------------------------------------------

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData prefixIcon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(prefixIcon, color: AppColors.textMuted, size: 20),
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Province dropdown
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
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<Province>(
              value: _selectedProvince,
              isExpanded: true,
              hint: const Text(
                'اختر المحافظة',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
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
                      fontSize: 13,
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

  // ---------------------------------------------------------------------------
  // District dropdown
  // ---------------------------------------------------------------------------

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
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedDistrict,
              isExpanded: true,
              hint: const Text(
                'اختر المديرية',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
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
                      fontSize: 13,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                );
              }).toList(),
              onChanged: (district) {
                setState(() => _selectedDistrict = district);
              },
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Submit button
  // ---------------------------------------------------------------------------

  Widget _buildSubmitButton(bool isLoading) {
    String label;
    switch (_mode) {
      case AuthMode.login:
        label = 'تسجيل الدخول';
        break;
      case AuthMode.register:
        label = 'إنشاء حساب';
        break;
      case AuthMode.forgotPassword:
        label = 'إرسال رابط التعيين';
        break;
    }

    return Container(
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.secondaryGreen, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.greenShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isLoading ? null : _submit,
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Mode switch links
  // ---------------------------------------------------------------------------

  Widget _buildModeSwitchLinks() {
    return Column(
      children: [
        if (_mode == AuthMode.login) ...[
          // Forgot password
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _switchMode(AuthMode.forgotPassword),
              child: const Text(
                'نسيت كلمة المرور؟',
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          // Register link
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'ليس لديك حساب؟',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              TextButton(
                onPressed: () => _switchMode(AuthMode.register),
                child: const Text(
                  'إنشاء حساب',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
        ],

        if (_mode == AuthMode.register) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'لديك حساب بالفعل؟',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              TextButton(
                onPressed: () => _switchMode(AuthMode.login),
                child: const Text(
                  'تسجيل الدخول',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
        ],

        if (_mode == AuthMode.forgotPassword) ...[
          TextButton(
            onPressed: () => _switchMode(AuthMode.login),
            child: const Text(
              'العودة لتسجيل الدخول',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
        ],
      ],
    );
  }
}
