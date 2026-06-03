import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_provider.dart';
import '../theme/app_colors.dart';
import '../utils/constants.dart';
import '../widgets/app_logo.dart';
import 'auth/auth_screen.dart';
import 'cards/cards_page.dart';
import 'credit/credit_page.dart';
import 'home/home_page.dart';
import 'location_modal.dart';
import 'more/more_page.dart';
import 'network/network_submission_page.dart';
import 'profile/profile_page.dart';
import 'admin/network_manager_panel.dart';

import 'starlink/starlink_page.dart';

// ---------------------------------------------------------------------------
// Main Shell
// ---------------------------------------------------------------------------

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  final _pageController = PageController();

  // Location prompt key
  static const _locationPromptKey = 'location_prompted';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowLocationModal());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Show location modal on first login if user hasn't set location yet.
  Future<void> _maybeShowLocationModal() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;

    final user = auth.appUser;
    if (user == null) return;

    // Already has location
    if (user.provinceId.isNotEmpty && user.district.isNotEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final prompted = prefs.getBool(_locationPromptKey) ?? false;
    if (prompted) return;

    await prefs.setBool(_locationPromptKey, true);
    if (!mounted) return;
    LocationModal.show(context);
  }

  void _onTabTapped(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    setState(() => _currentIndex = index);
  }

  /// Switch to a specific tab by index (used by child pages).
  void _switchTab(int index) {
    _onTabTapped(index);
  }

  // -----------------------------------------------------------------------
  // Build
  // -----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundGray,
        drawer: _buildDrawer(auth),
        drawerEdgeDragWidth: 40,
        body: Column(
          children: [
            // Fixed header
            _buildHeader(auth),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _tabs.length,
                itemBuilder: (_, index) => _tabs[index].bodyBuilder(_switchTab),
                onPageChanged: (index) => setState(() => _currentIndex = index),
              ),
            ),
          ],
        ),

        // Bottom navigation
        bottomNavigationBar: _buildBottomNav(),

        // Admin FAB
        floatingActionButton: auth.isElevated ? _buildAdminFab(auth) : null,
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Header
  // -----------------------------------------------------------------------

  Widget _buildHeader(AuthProvider auth) {
    return Container(
      height: 56,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          // Menu button (right side for RTL = start)
          IconButton(
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu, color: AppColors.textPrimary, size: 24),
          ),

          const Spacer(),

          // Center logo
          const AppleNetLogo(size: 32, showText: true, textStyle: TextStyle(fontSize: 14)),

          const Spacer(),

          // Notification bell
          Stack(
            children: [
              IconButton(
                onPressed: () {
                  // TODO: Navigate to notifications
                },
                icon: const Icon(Icons.notifications_none, color: AppColors.textSecondary, size: 24),
              ),
              // Notification dot
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.destructive,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),

          // Login / Logout button
          if (auth.isLoggedIn)
            IconButton(
              onPressed: () async {
                await auth.signOut();
                if (!mounted) return;
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                );
              },
              icon: const Icon(Icons.logout, color: AppColors.textSecondary, size: 22),
              tooltip: 'تسجيل الخروج',
            )
          else
            IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                );
              },
              icon: const Icon(Icons.login, color: AppColors.primary, size: 22),
              tooltip: 'تسجيل الدخول',
            ),
        ],
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Side Drawer
  // -----------------------------------------------------------------------

  Widget _buildDrawer(AuthProvider auth) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(
        width: AppSizes.drawerWidth,
        child: Drawer(
          child: Column(
            children: [
              // User card
              _buildDrawerUserCard(auth),
              const Divider(height: 1),

              // Navigation items
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: _drawerItems.map((item) {
                    return ListTile(
                      leading: Icon(item.icon, color: AppColors.textSecondary, size: 22),
                      title: Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).pop(); // Close drawer
                        item.onTap(context, _onTabTapped);
                      },
                    );
                  }).toList(),
                ),
              ),

              // Version at bottom
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Apple Net v$APP_VERSION',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerUserCard(AuthProvider auth) {
    final isLoggedIn = auth.isLoggedIn;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.secondaryGreen, AppColors.primary],
        ),
      ),
      child: Column(
        children: [
          // Avatar
          CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white.withValues(alpha: 0.25),
            child: Text(
              isLoggedIn && auth.displayName.isNotEmpty
                  ? auth.displayName.substring(0, 1)
                  : '?',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Name
          Text(
            isLoggedIn ? auth.displayName : 'زائر',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const SizedBox(height: 2),

          // Email
          if (isLoggedIn)
            Text(
              auth.email,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.8),
                fontFamily: 'NotoSansArabic',
              ),
            ),

          // Role badge
          if (isLoggedIn && auth.isElevated) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: auth.isAdmin
                    ? AppColors.adminOrange.withValues(alpha: 0.9)
                    : Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                auth.isAdmin ? 'مدير' : 'مشرف شبكة',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Bottom Navigation
  // -----------------------------------------------------------------------

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_tabs.length, (i) {
              final tab = _tabs[i];
              final isActive = i == _currentIndex;
              return _buildTabItem(tab, i, isActive);
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem(_TabData tab, int index, bool isActive) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onTabTapped(index),
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Active indicator dot
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isActive ? 5 : 0,
              height: isActive ? 5 : 0,
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),

            // Icon
            Icon(
              tab.icon,
              size: 22,
              color: isActive ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(height: 2),

            // Label
            Text(
              tab.label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: isActive ? AppColors.primary : AppColors.textMuted,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Admin FAB
  // -----------------------------------------------------------------------

  Widget _buildAdminFab(AuthProvider auth) {
    final isAdmin = auth.isAdmin;
    return FloatingActionButton(
      onPressed: () {
        if (isAdmin) {
          // TODO: Navigate to admin panel
        } else {
          showNetworkManagerPanel(context);
        }
      },
      backgroundColor: isAdmin ? AppColors.primary : AppColors.adminOrange,
      child: Icon(
        isAdmin ? Icons.admin_panel_settings : Icons.hub,
        color: Colors.white,
        size: 28,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab data
// ---------------------------------------------------------------------------

class _TabData {
  final String label;
  final IconData icon;
  final Widget Function(void Function(int) switchTab) bodyBuilder;

  const _TabData({
    required this.label,
    required this.icon,
    required this.bodyBuilder,
  });
}

const List<_TabData> _tabs = [
  _TabData(
    label: 'الرئيسية',
    icon: Icons.home_outlined,
    bodyBuilder: _homePageBuilder,
  ),
  _TabData(
    label: 'الكروت',
    icon: Icons.wifi_outlined,
    bodyBuilder: _cardsPageBuilder,
  ),
  _TabData(
    label: 'Starlink',
    icon: Icons.satellite_alt_outlined,
    bodyBuilder: _starlinkPageBuilder,
  ),
  _TabData(
    label: 'رصيدي',
    icon: Icons.account_balance_wallet_outlined,
    bodyBuilder: _creditPageBuilder,
  ),
  _TabData(
    label: 'المزيد',
    icon: Icons.more_horiz,
    bodyBuilder: _morePageBuilder,
  ),
];

Widget _homePageBuilder(void Function(int) switchTab) {
  return HomePage(onSwitchTab: switchTab);
}

Widget _cardsPageBuilder(void Function(int) switchTab) {
  return const CardsPage();
}

Widget _starlinkPageBuilder(void Function(int) switchTab) {
  return const StarlinkPage();
}

Widget _creditPageBuilder(void Function(int) switchTab) {
  return const CreditPage();
}

Widget _morePageBuilder(void Function(int) switchTab) {
  return const MorePage();
}

// ---------------------------------------------------------------------------
// Drawer item data
// ---------------------------------------------------------------------------

class _DrawerItem {
  final String label;
  final IconData icon;
  final void Function(BuildContext context, void Function(int) switchTab) onTap;

  const _DrawerItem({required this.label, required this.icon, required this.onTap});
}

List<_DrawerItem> get _drawerItems => [
  _DrawerItem(
    label: 'الرئيسية',
    icon: Icons.home_outlined,
    onTap: (_, switchTab) => switchTab(0),
  ),
  _DrawerItem(
    label: 'شراء كروت',
    icon: Icons.wifi_outlined,
    onTap: (_, switchTab) => switchTab(1),
  ),
  _DrawerItem(
    label: 'تقديم شبكة',
    icon: Icons.send_outlined,
    onTap: (context, _) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const NetworkSubmissionPage()),
      );
    },
  ),
  _DrawerItem(
    label: 'Starlink',
    icon: Icons.satellite_alt_outlined,
    onTap: (_, switchTab) => switchTab(2),
  ),
  _DrawerItem(
    label: 'إيداع رصيد',
    icon: Icons.add_card,
    onTap: (_, switchTab) => switchTab(3),
  ),
  _DrawerItem(
    label: 'رصيدي',
    icon: Icons.account_balance_wallet_outlined,
    onTap: (_, switchTab) => switchTab(3),
  ),
  _DrawerItem(
    label: 'مشترياتي',
    icon: Icons.receipt_long_outlined,
    onTap: (_, switchTab) => switchTab(3),
  ),
  _DrawerItem(
    label: 'الملف الشخصي',
    icon: Icons.person_outline,
    onTap: (context, _) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ProfilePage()),
      );
    },
  ),
  _DrawerItem(
    label: 'المزيد',
    icon: Icons.more_horiz,
    onTap: (_, switchTab) => switchTab(4),
  ),
];
