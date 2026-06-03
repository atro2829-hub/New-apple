import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/deposit_request.dart';
import 'package:apple_net/models/network_submission.dart';

import 'overview_tab.dart';
import 'balances_tab.dart';
import 'users_tab.dart';
import 'networks_tab.dart';
import 'network_requests_tab.dart';
import 'cards_tab.dart';
import 'orders_tab.dart';
import 'tiers_tab.dart';
import 'starlink_tab.dart';
import 'banks_tab.dart';
import 'sims_tab.dart';
import 'ads_tab.dart';
import 'home_banners_tab.dart';
import 'gifts_tab.dart';
import 'commissions_tab.dart';
import 'subscriptions_tab.dart';
import 'notifications_tab.dart';
import 'content_tab.dart';
import 'sale_locations_tab.dart';
import 'settings_tab.dart';

/// Admin color constants for the dark admin theme.
class AdminColors {
  static const Color bgDark = Color(0xFF0a0a1a);
  static const Color bgCard = Color(0xFF1a1a2e);
  static const Color bgCardHover = Color(0xFF16213e);
  static const Color bgInput = Color(0xFF0f1a2e);
  static const Color accent = Color(0xFF1B7A3D);
  static const Color accentLight = Color(0xFF22A24D);
  static const Color accentGlow = Color(0x331B7A3D);
  static const Color textPrimary = Color(0xFFE8E8F0);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color border = Color(0xFF2a2a4a);
  static const Color borderLight = Color(0xFF1e1e3a);
  static const Color danger = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color success = Color(0xFF22C55E);
  static const Color info = Color(0xFF3B82F6);
}

class AdminTab {
  final String id;
  final String label;
  final IconData icon;
  final bool showBadge;

  const AdminTab({
    required this.id,
    required this.label,
    required this.icon,
    this.showBadge = false,
  });
}

/// Full-screen admin panel overlay.
class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const List<AdminTab> _tabs = [
    AdminTab(id: 'overview', label: 'الإحصائيات', icon: Icons.analytics, showBadge: true),
    AdminTab(id: 'balances', label: 'أرصدة', icon: Icons.account_balance_wallet),
    AdminTab(id: 'users', label: 'المستخدمين', icon: Icons.people),
    AdminTab(id: 'networks', label: 'الشبكات', icon: Icons.wifi),
    AdminTab(id: 'networkRequests', label: 'طلبات الشبكات', icon: Icons.outgoing_mail, showBadge: true),
    AdminTab(id: 'cards', label: 'الكروت', icon: Icons.credit_card),
    AdminTab(id: 'orders', label: 'الطلبات', icon: Icons.receipt_long, showBadge: true),
    AdminTab(id: 'tiers', label: 'الفئات', icon: Icons.layers),
    AdminTab(id: 'starlink', label: 'Starlink', icon: Icons.satellite_alt),
    AdminTab(id: 'banks', label: 'البنوك', icon: Icons.account_balance),
    AdminTab(id: 'sims', label: 'شرائح SIM', icon: Icons.sim_card),
    AdminTab(id: 'ads', label: 'الإعلانات', icon: Icons.campaign),
    AdminTab(id: 'homeBanners', label: 'بانرات الرئيسية', icon: Icons.view_carousel),
    AdminTab(id: 'gifts', label: 'أكواد الهدايا', icon: Icons.card_giftcard),
    AdminTab(id: 'commissions', label: 'العمولات', icon: Icons.percent),
    AdminTab(id: 'subscriptions', label: 'الاشتراكات', icon: Icons.subscriptions),
    AdminTab(id: 'notifications', label: 'الإشعارات', icon: Icons.notifications),
    AdminTab(id: 'content', label: 'محتوى التطبيق', icon: Icons.article),
    AdminTab(id: 'saleLocations', label: 'أماكن البيع', icon: Icons.store),
    AdminTab(id: 'settings', label: 'الإعدادات', icon: Icons.settings),
  ];

  // Badge counts for notification tabs
  int _pendingNetworkRequests = 0;
  int _pendingOrders = 0;
  int _overviewBadge = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _loadBadgeCounts();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadBadgeCounts() async {
    try {
      // Count pending network submissions
      final submissions = await DatabaseService.getList<NetworkSubmission>(
        'networkSubmissions',
        (map) => NetworkSubmission.fromMap(map),
      );
      final pendingSubs = submissions
          .where((s) => s.status == SubmissionStatus.pending)
          .length;

      // Count pending deposit requests
      final orders = await DatabaseService.getList<DepositRequest>(
        'depositRequests',
        (map) => DepositRequest.fromMap(map),
      );
      final pendingOrders =
          orders.where((o) => o.status == DepositStatus.pending).length;

      if (mounted) {
        setState(() {
          _pendingNetworkRequests = pendingSubs;
          _pendingOrders = pendingOrders;
          _overviewBadge = pendingSubs + pendingOrders;
        });
      }
    } catch (_) {
      // silently fail on badge counts
    }
  }

  int _getBadgeCount(String tabId) {
    switch (tabId) {
      case 'overview':
        return _overviewBadge;
      case 'networkRequests':
        return _pendingNetworkRequests;
      case 'orders':
        return _pendingOrders;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: AdminColors.bgDark,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildTabBar(),
              Expanded(
                child: Container(
                  color: AdminColors.bgDark,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      OverviewTab(onBadgeUpdate: _loadBadgeCounts),
                      const BalancesTab(),
                      const UsersTab(),
                      const NetworksTab(),
                      NetworkRequestsTab(onBadgeUpdate: _loadBadgeCounts),
                      const CardsTab(),
                      OrdersTab(onBadgeUpdate: _loadBadgeCounts),
                      const TiersTab(),
                      const StarlinkTab(),
                      const BanksTab(),
                      const SimsTab(),
                      const AdsTab(),
                      const HomeBannersTab(),
                      const GiftsTab(),
                      const CommissionsTab(),
                      const SubscriptionsTab(),
                      const NotificationsTab(),
                      const ContentTab(),
                      const SaleLocationsTab(),
                      const SettingsTab(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AdminColors.accent, Color(0xFF0f3460)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.admin_panel_settings,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'لوحة الإدارة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                Text(
                  'إدارة شاملة للتطبيق',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).pop(),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.close, color: Colors.white, size: 24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      height: 52,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorColor: AdminColors.accent,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: AdminColors.accentLight,
        unselectedLabelColor: AdminColors.textMuted,
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFamily: 'NotoSansArabic',
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          fontFamily: 'NotoSansArabic',
        ),
        dividerColor: AdminColors.border,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tabs: _tabs.map((tab) {
          final badgeCount = _getBadgeCount(tab.id);
          return Tab(
            height: 52,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(tab.icon, size: 18),
                    if (badgeCount > 0)
                      Positioned(
                        right: -6,
                        top: -4,
                        child: _PulseBadge(count: badgeCount),
                      ),
                  ],
                ),
                const SizedBox(width: 4),
                Text(tab.label),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Animated pulsing notification badge widget.
class _PulseBadge extends StatefulWidget {
  final int count;
  const _PulseBadge({required this.count});

  @override
  State<_PulseBadge> createState() => _PulseBadgeState();
}

class _PulseBadgeState extends State<_PulseBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 1.0 + _controller.value * 0.2;
        return Transform.scale(
          scale: scale,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: AdminColors.danger,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: AdminColors.danger.withValues(alpha: 0.4 * _controller.value),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
            constraints: const BoxConstraints(minWidth: 16),
            child: Text(
              '${widget.count}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Helper widget for admin section titles.
class AdminSectionTitle extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Widget? trailing;

  const AdminSectionTitle({
    super.key,
    required this.title,
    this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AdminColors.accent, size: 20),
            const SizedBox(width: 8),
          ],
          Text(
            title,
            style: const TextStyle(
              color: AdminColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Dark admin card widget.
class AdminCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? borderColor;

  const AdminCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor ?? AdminColors.border,
          width: 1,
        ),
      ),
      child: onTap != null
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: onTap,
                child: child,
              ),
            )
          : child,
    );
  }
}

/// Dark admin input field.
class AdminTextField extends StatelessWidget {
  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool obscureText;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;

  const AdminTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.keyboardType,
    this.maxLines = 1,
    this.obscureText = false,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              label!,
              style: const TextStyle(
                color: AdminColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          obscureText: obscureText,
          validator: validator,
          onChanged: onChanged,
          style: const TextStyle(
            color: AdminColors.textPrimary,
            fontSize: 14,
            fontFamily: 'NotoSansArabic',
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AdminColors.textMuted, fontSize: 13),
            filled: true,
            fillColor: AdminColors.bgInput,
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AdminColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AdminColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AdminColors.accent, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AdminColors.danger),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}

/// Admin primary button.
class AdminButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final bool loading;
  final bool outline;

  const AdminButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.color,
    this.loading = false,
    this.outline = false,
  });

  @override
  Widget build(BuildContext context) {
    final btnColor = color ?? AdminColors.accent;

    if (outline) {
      return OutlinedButton.icon(
        onPressed: loading ? null : onPressed,
        icon: loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.accent),
              )
            : (icon != null ? Icon(icon, size: 18) : const SizedBox.shrink()),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: btnColor,
          side: BorderSide(color: btnColor),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      );
    }

    return ElevatedButton.icon(
      onPressed: loading ? null : onPressed,
      icon: loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : (icon != null ? Icon(icon, size: 18) : const SizedBox.shrink()),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: btnColor,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          fontFamily: 'NotoSansArabic',
        ),
      ),
    );
  }
}

/// Status badge for admin views.
class AdminStatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const AdminStatusBadge({
    super.key,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          fontFamily: 'NotoSansArabic',
        ),
      ),
    );
  }
}

/// Empty state widget for admin tabs.
class AdminEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? subtitle;

  const AdminEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: AdminColors.textMuted),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                color: AdminColors.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                fontFamily: 'NotoSansArabic',
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: const TextStyle(
                  color: AdminColors.textMuted,
                  fontSize: 13,
                  fontFamily: 'NotoSansArabic',
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loading indicator widget for admin.
class AdminLoading extends StatelessWidget {
  final String? message;

  const AdminLoading({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AdminColors.accent),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: const TextStyle(
                color: AdminColors.textSecondary,
                fontSize: 13,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ],
        ],
      ),
    );
  }
}


