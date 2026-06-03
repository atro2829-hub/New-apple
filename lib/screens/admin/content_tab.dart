import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'admin_panel.dart';

/// App content management tab.
class ContentTab extends StatefulWidget {
  const ContentTab({super.key});

  @override
  State<ContentTab> createState() => _ContentTabState();
}

class _ContentTabState extends State<ContentTab> {
  bool _loading = true;
  bool _saving = false;

  final _privacyCtrl = TextEditingController();
  final _termsCtrl = TextEditingController();
  final _aboutCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  final _telegramCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _ownerPhoneCtrl = TextEditingController();
  final _ownerPhotoCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();
  final _contactEmailCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadContent();
  }

  @override
  void dispose() {
    _privacyCtrl.dispose();
    _termsCtrl.dispose();
    _aboutCtrl.dispose();
    _whatsappCtrl.dispose();
    _telegramCtrl.dispose();
    _ownerNameCtrl.dispose();
    _ownerPhoneCtrl.dispose();
    _ownerPhotoCtrl.dispose();
    _contactPhoneCtrl.dispose();
    _contactEmailCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadContent() async {
    setState(() => _loading = true);
    try {
      final snap = await DatabaseService.get<Map<String, dynamic>>(
        'settings/content',
        (map) => map,
      );
      if (snap != null) {
        _privacyCtrl.text = snap['privacyPolicy'] as String? ?? '';
        _termsCtrl.text = snap['termsOfUse'] as String? ?? '';
        _aboutCtrl.text = snap['aboutApp'] as String? ?? '';
        _whatsappCtrl.text = snap['whatsappLink'] as String? ?? '';
        _telegramCtrl.text = snap['telegramLink'] as String? ?? '';
        _ownerNameCtrl.text = snap['ownerName'] as String? ?? '';
        _ownerPhoneCtrl.text = snap['ownerPhone'] as String? ?? '';
        _ownerPhotoCtrl.text = snap['ownerPhoto'] as String? ?? '';
        _contactPhoneCtrl.text = snap['contactPhone'] as String? ?? '';
        _contactEmailCtrl.text = snap['contactEmail'] as String? ?? '';
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveContent() async {
    setState(() => _saving = true);
    try {
      await DatabaseService.set('settings/content', {
        'privacyPolicy': _privacyCtrl.text,
        'termsOfUse': _termsCtrl.text,
        'aboutApp': _aboutCtrl.text,
        'whatsappLink': _whatsappCtrl.text,
        'telegramLink': _telegramCtrl.text,
        'ownerName': _ownerNameCtrl.text,
        'ownerPhone': _ownerPhoneCtrl.text,
        'ownerPhoto': _ownerPhotoCtrl.text,
        'contactPhone': _contactPhoneCtrl.text,
        'contactEmail': _contactEmailCtrl.text,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ المحتوى بنجاح'), backgroundColor: AdminColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
        );
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل المحتوى...');

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const SizedBox(height: 8),
        // Privacy Policy
        _buildSection(
          icon: Icons.privacy_tip,
          title: 'سياسة الخصوصية',
          child: AdminTextField(
            controller: _privacyCtrl,
            maxLines: 8,
            hint: 'أدخل نص سياسة الخصوصية...',
          ),
        ),
        // Terms of Use
        _buildSection(
          icon: Icons.gavel,
          title: 'شروط الاستخدام',
          child: AdminTextField(
            controller: _termsCtrl,
            maxLines: 8,
            hint: 'أدخل نص شروط الاستخدام...',
          ),
        ),
        // About App
        _buildSection(
          icon: Icons.info,
          title: 'عن التطبيق',
          child: AdminTextField(
            controller: _aboutCtrl,
            maxLines: 6,
            hint: 'أدخل وصف عن التطبيق...',
          ),
        ),
        // Social Links
        _buildSection(
          icon: Icons.share,
          title: 'روابط التواصل',
          child: Column(
            children: [
              AdminTextField(
                label: 'واتساب',
                controller: _whatsappCtrl,
                hint: 'https://wa.me/...',
                prefixIcon: const Icon(Icons.chat, color: AdminColors.success, size: 18),
              ),
              const SizedBox(height: 10),
              AdminTextField(
                label: 'تيليجرام',
                controller: _telegramCtrl,
                hint: 'https://t.me/...',
                prefixIcon: const Icon(Icons.send, color: AdminColors.info, size: 18),
              ),
            ],
          ),
        ),
        // Owner Info
        _buildSection(
          icon: Icons.person,
          title: 'معلومات المالك',
          child: Column(
            children: [
              AdminTextField(label: 'اسم المالك', controller: _ownerNameCtrl),
              const SizedBox(height: 10),
              AdminTextField(label: 'هاتف المالك', controller: _ownerPhoneCtrl, keyboardType: TextInputType.phone),
              const SizedBox(height: 10),
              AdminTextField(label: 'صورة المالك (رابط)', controller: _ownerPhotoCtrl),
            ],
          ),
        ),
        // Contact Info
        _buildSection(
          icon: Icons.contact_phone,
          title: 'معلومات الاتصال',
          child: Column(
            children: [
              AdminTextField(label: 'هاتف الدعم', controller: _contactPhoneCtrl, keyboardType: TextInputType.phone),
              const SizedBox(height: 10),
              AdminTextField(label: 'بريد الدعم', controller: _contactEmailCtrl, keyboardType: TextInputType.emailAddress),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AdminButton(
            label: _saving ? 'جاري الحفظ...' : 'حفظ المحتوى',
            icon: Icons.save,
            loading: _saving,
            onPressed: _saving ? null : _saveContent,
          ),
        ),
      ],
    );
  }

  Widget _buildSection({required IconData icon, required String title, required Widget child}) {
    return AdminCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AdminColors.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AdminColors.accent, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: AdminColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
