// ============================================
// Apple.NET - More Page (Settings Hub)
// Account, subscriptions, app settings,
// social links, and auth actions
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/app_settings.dart';
import '../../models/user_subscription.dart';
import '../../services/app_service.dart';
import '../../services/auth_provider.dart';
import '../../services/database_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/green_button.dart';
import '../../widgets/status_badge.dart';
import '../auth/auth_screen.dart';
import '../profile/profile_page.dart';

class MorePage extends StatefulWidget {
  const MorePage({super.key});

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  AppSettings? _settings;
  UserSubscription? _activeSubscription;
  bool _autoRenew = false;
  bool _isLoadingSettings = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadSubscription();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoadingSettings = true);
    try {
      final settings = await DatabaseService.get<AppSettings>(
        'settings',
        (map) => AppSettings.fromMap(map),
      );
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _isLoadingSettings = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingSettings = false);
    }
  }

  Future<void> _loadSubscription() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;

    try {
      final subs = await DatabaseService.getList<UserSubscription>(
        'subscriptions/${auth.uid}',
        (map) => UserSubscription.fromMap(map),
      );
      final active = subs.where((s) => s.isActive && !s.isExpired).firstOrNull;
      if (!mounted) return;
      setState(() {
        _activeSubscription = active;
        _autoRenew = active?.autoRenew ?? false;
      });
    } catch (_) {
      // Silently fail
    }
  }

  void _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Account Section ──
          _buildSectionTitle('الحساب'),
          _buildAccountCard(auth),
          const SizedBox(height: AppSpacing.xxl),

          // ── Subscriptions Section ──
          if (auth.isLoggedIn) ...[
            _buildSectionTitle('الاشتراكات'),
            _buildSubscriptionCard(),
            const SizedBox(height: AppSpacing.xxl),
          ],

          // ── App Section ──
          _buildSectionTitle('التطبيق'),
          _buildAppSettingsSection(),
          const SizedBox(height: AppSpacing.xxl),

          // ── Social Links ──
          if (!_isLoadingSettings && _hasSocialLinks()) ...[
            _buildSectionTitle('تواصل معنا'),
            _buildSocialLinks(),
            const SizedBox(height: AppSpacing.xxl),
          ],

          // ── Auth Button ──
          auth.isLoggedIn ? _buildLogoutButton() : _buildLoginButton(),

          const SizedBox(height: AppSpacing.xxxl),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Section Title
  // ---------------------------------------------------------------------------

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
          fontFamily: 'NotoSansArabic',
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Account Card
  // ---------------------------------------------------------------------------

  Widget _buildAccountCard(AuthProvider auth) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.lightGreen,
            backgroundImage: auth.isLoggedIn &&
                    auth.appUser?.photoURL.isNotEmpty == true
                ? NetworkImage(auth.appUser!.photoURL)
                : null,
            child: auth.isLoggedIn && auth.appUser?.photoURL.isEmpty != false
                ? Text(
                    auth.isLoggedIn && auth.displayName.isNotEmpty
                        ? auth.displayName.substring(0, 1)
                        : '?',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  )
                : null,
          ),
          const SizedBox(width: AppSpacing.md),

          // Name & Email
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  auth.isLoggedIn ? auth.displayName : 'زائر',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                if (auth.isLoggedIn)
                  Text(
                    auth.email,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
              ],
            ),
          ),

          // Edit profile button
          if (auth.isLoggedIn)
            IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProfilePage()),
                );
              },
              icon: const Icon(
                Icons.chevron_left,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Subscription Card
  // ---------------------------------------------------------------------------

  Widget _buildSubscriptionCard() {
    if (_activeSubscription == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.emoji_events, size: 20, color: AppColors.textMuted),
                SizedBox(width: AppSpacing.sm),
                Text(
                  'لا يوجد اشتراك فعّال',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final sub = _activeSubscription!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.primary, AppColors.secondaryGreen],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, size: 20, color: Colors.white),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  sub.planName.isNotEmpty ? sub.planName : 'اشتراك فعّال',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
              const StatusBadge(text: 'فعّال', status: BadgeStatus.success),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          Text(
            'متبقي ${sub.remainingDays} يوم',
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.9),
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Auto-renew toggle
          Row(
            children: [
              Text(
                'تجديد تلقائي',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.9),
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              Switch.adaptive(
                value: _autoRenew,
                onChanged: (val) {
                  setState(() => _autoRenew = val);
                  // Update in DB
                  if (sub.id.isNotEmpty) {
                    DatabaseService.update(
                      'subscriptions/${sub.uid}/${sub.id}',
                      {'autoRenew': val},
                    );
                  }
                },
                activeTrackColor: AppColors.primaryHover,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // App Settings Section
  // ---------------------------------------------------------------------------

  Widget _buildAppSettingsSection() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: Column(
        children: [
          _buildSettingsItem(
            icon: Icons.shield,
            title: 'سياسة الخصوصية',
            onTap: () => _showContentDialog(
              'سياسة الخصوصية',
              _settings?.get<String>('privacyPolicy') ?? 'سيتم إضافة سياسة الخصوصية قريباً',
            ),
          ),
          _buildDivider(),
          _buildSettingsItem(
            icon: Icons.description,
            title: 'شروط الاستخدام',
            onTap: () => _showContentDialog(
              'شروط الاستخدام',
              _settings?.get<String>('termsOfService') ?? 'سيتم إضافة شروط الاستخدام قريباً',
            ),
          ),
          _buildDivider(),
          _buildSettingsItem(
            icon: Icons.chat_bubble,
            title: 'تواصل معنا',
            onTap: () {
              final link = AppService.whatsappLink(
                ADMIN_WHATSAPP,
                message: 'مرحباً، أحتاج مساعدة',
              );
              _launchURL(link);
            },
          ),
          _buildDivider(),
          _buildSettingsItem(
            icon: Icons.info,
            title: 'عن التطبيق',
            onTap: () => _showAboutDialog(),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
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
            const Icon(
              Icons.chevron_left,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Divider(height: 1, color: AppColors.borderLight),
    );
  }

  // ---------------------------------------------------------------------------
  // Social Links
  // ---------------------------------------------------------------------------

  bool _hasSocialLinks() {
    return _settings?.whatsappLink.isNotEmpty == true ||
        _settings?.telegramLink.isNotEmpty == true;
  }

  Widget _buildSocialLinks() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: Column(
        children: [
          if (_settings?.whatsappLink.isNotEmpty == true)
            _buildSettingsItem(
              icon: Icons.chat_bubble,
              title: 'واتساب',
              onTap: () => _launchURL(_settings!.whatsappLink),
            ),
          if (_settings?.whatsappLink.isNotEmpty == true &&
              _settings?.telegramLink.isNotEmpty == true)
            _buildDivider(),
          if (_settings?.telegramLink.isNotEmpty == true)
            _buildSettingsItem(
              icon: Icons.send,
              title: 'تلغرام',
              onTap: () => _launchURL(_settings!.telegramLink),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Auth Buttons
  // ---------------------------------------------------------------------------

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: () async {
          final confirmed = await _showConfirmDialog(
            'تسجيل الخروج',
            'هل أنت متأكد من تسجيل الخروج؟',
          );
          if (confirmed != true) return;
          if (!mounted) return;

          final auth = context.read<AuthProvider>();
          await auth.signOut();
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const AuthScreen()),
          );
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.destructive,
          side: const BorderSide(color: AppColors.destructive),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xxl),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout, size: 18),
            SizedBox(width: AppSpacing.sm),
            Text(
              'تسجيل الخروج',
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

  Widget _buildLoginButton() {
    return GreenButton(
      text: 'تسجيل الدخول',
      icon: Icons.login,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Dialogs
  // ---------------------------------------------------------------------------

  void _showContentDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          content: SingleChildScrollView(
            child: Text(
              content,
              style: const TextStyle(
                fontSize: 14,
                fontFamily: 'NotoSansArabic',
                height: 1.7,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'إغلاق',
                style: TextStyle(fontFamily: 'NotoSansArabic'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'عن التطبيق',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Apple Net',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              SizedBox(height: AppSpacing.sm),
              Text(
                'منصة كروت الإنترنت اليمنية',
                style: TextStyle(
                  fontSize: 14,
                  fontFamily: 'NotoSansArabic',
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: AppSpacing.sm),
              Text(
                'الإصدار $APP_VERSION',
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: 'NotoSansArabic',
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'إغلاق',
                style: TextStyle(fontFamily: 'NotoSansArabic'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showConfirmDialog(String title, String message) {
    return showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          content: Text(
            message,
            style: const TextStyle(
              fontFamily: 'NotoSansArabic',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'NotoSansArabic'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
                'تأكيد',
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
  }
}
