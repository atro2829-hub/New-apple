// ============================================
// Apple.NET - Home Page
// Main dashboard: balance, banners, quick stats,
// vending machines, quick services, all networks
// ============================================

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/home_banner.dart';
import '../../models/network_item.dart';
import '../../services/auth_provider.dart';
import '../../services/database_service.dart';
import '../../services/firebase_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/balance_card.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/green_button.dart';
import '../../widgets/skeleton_loader.dart';

class HomePage extends StatefulWidget {
  /// Optional callback to switch the main shell tab (e.g. to cards tab).
  final void Function(int tabIndex)? onSwitchTab;

  const HomePage({super.key, this.onSwitchTab});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Banner auto-scroll
  late PageController _bannerController;
  int _currentBannerPage = 0;
  Timer? _bannerTimer;

  // Real-time data streams
  late Stream<List<HomeBanner>> _bannersStream;
  late Stream<List<NetworkItem>> _networksStream;
  Stream<int>? _balanceStream;

  @override
  void initState() {
    super.initState();
    _bannerController = PageController();

    // Initialize streams
    _bannersStream = DatabaseService.watchList<HomeBanner>(
      'homeBanners',
      (map) => HomeBanner.fromMap(map),
    );

    _networksStream = DatabaseService.watchList<NetworkItem>(
      'networks',
      (map) => NetworkItem.fromMap(map),
    );

    _initUserStreams();
  }

  void _initUserStreams() {
    final auth = context.read<AuthProvider>();
    if (auth.isLoggedIn) {
      final uid = auth.uid;

      // Watch balance
      _balanceStream = FirebaseService.ref('users/$uid/balance').onValue.map(
        (event) => (event.snapshot.value as num?)?.toInt() ?? 0,
      );

      // Start banner auto-scroll after streams are set up
      _startBannerAutoScroll();
    }
  }

  void _startBannerAutoScroll() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_bannerController.hasClients) {
        final nextPage = _currentBannerPage + 1;
        _bannerController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  // -----------------------------------------------------------------------
  // Greeting
  // -----------------------------------------------------------------------

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'صباح الخير،';
    if (hour < 18) return 'مساء الخير،';
    return 'مساء الخير،';
  }

  // -----------------------------------------------------------------------
  // Build
  // -----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Balance card
          _buildBalanceSection(auth),

          const SizedBox(height: AppSpacing.lg),

          // Banner carousel
          _buildBannerCarousel(),

          const SizedBox(height: AppSpacing.xl),

          // Quick stats row
          _buildQuickStats(auth),

          const SizedBox(height: AppSpacing.xl),

          // Vending machines section
          _buildVendingMachines(),

          const SizedBox(height: AppSpacing.xl),

          // Quick services grid
          _buildQuickServices(),

          const SizedBox(height: AppSpacing.xl),

          // All networks horizontal list
          _buildAllNetworks(),

          const SizedBox(height: AppSpacing.lg),

          // Download banner
          _buildDownloadBanner(),
        ],
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Balance section
  // -----------------------------------------------------------------------

  Widget _buildBalanceSection(AuthProvider auth) {
    if (!auth.isLoggedIn) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: GlassCard(
          child: Column(
            children: [
              const Text(
                'مرحباً بك في Apple Net',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'سجّل دخولك للاستمتاع بجميع الخدمات',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              GreenButton(
                text: 'تسجيل الدخول',
                icon: Icons.login,
                onTap: () {
                  Navigator.of(context).pushNamed('/auth');
                },
              ),
            ],
          ),
        ),
      );
    }

    return StreamBuilder<int>(
      stream: _balanceStream,
      builder: (context, snapshot) {
        final balance = snapshot.data ?? auth.appUser?.balance.toInt() ?? 0;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: BalanceCard(
            userName: auth.displayName.isNotEmpty ? auth.displayName : 'مستخدم',
            balance: balance,
            greeting: _getGreeting(),
          ),
        );
      },
    );
  }

  // -----------------------------------------------------------------------
  // Banner carousel
  // -----------------------------------------------------------------------

  Widget _buildBannerCarousel() {
    return StreamBuilder<List<HomeBanner>>(
      stream: _bannersStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildBannerSkeleton();
        }

        final banners = (snapshot.data ?? [])
            .where((b) => b.isActive)
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));

        if (banners.isEmpty) return const SizedBox.shrink();

        return Column(
          children: [
            // Banner PageView
            SizedBox(
              height: 160,
              child: PageView.builder(
                controller: _bannerController,
                itemCount: banners.length,
                onPageChanged: (index) {
                  setState(() => _currentBannerPage = index);
                },
                itemBuilder: (context, index) {
                  final banner = banners[index];
                  return _buildBannerItem(banner);
                },
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            // Dot indicators
            if (banners.length > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(banners.length, (index) {
                  final isActive = index == _currentBannerPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isActive ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isActive ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  );
                }),
              ),
          ],
        );
      },
    );
  }

  Widget _buildBannerItem(HomeBanner banner) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    AppColors.primary,
                    AppColors.secondaryGreen,
                  ],
                ),
              ),
            ),

            // Banner image if available
            if (banner.imageUrl.isNotEmpty)
              CachedNetworkImage(
                imageUrl: banner.imageUrl,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),

            // Text overlay
            if (banner.title.isNotEmpty)
              Positioned(
                bottom: 16,
                right: 16,
                left: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      banner.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'NotoSansArabic',
                        shadows: [
                          Shadow(blurRadius: 4, color: Colors.black45),
                        ],
                      ),
                    ),
                    if (banner.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        banner.description,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontFamily: 'NotoSansArabic',
                          shadows: [
                            Shadow(blurRadius: 4, color: Colors.black45),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerSkeleton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: SkeletonLoader.rectangle(
        height: 160,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Quick stats row
  // -----------------------------------------------------------------------

  Widget _buildQuickStats(AuthProvider auth) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          _buildStatCard(
            icon: Icons.account_balance_wallet,
            label: 'رصيدي',
            value: auth.isLoggedIn ? '${auth.appUser?.balance.toInt() ?? 0}' : '--',
            color: AppColors.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildStatCard(
            icon: Icons.shopping_bag,
            label: 'مشترياتي',
            value: auth.isLoggedIn ? '0' : '--',
            color: AppColors.info,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildStatCard(
            icon: Icons.wifi,
            label: 'كروت متاحة',
            value: '0',
            color: AppColors.secondaryGreen,
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: color,
                fontFamily: 'NotoSansArabic',
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Vending machines (networks near user)
  // -----------------------------------------------------------------------

  Widget _buildVendingMachines() {
    return StreamBuilder<List<NetworkItem>>(
      stream: _networksStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildVendingMachinesSkeleton();
        }

        final auth = context.read<AuthProvider>();
        final networks = snapshot.data ?? [];

        // Filter by user province/district if available
        List<NetworkItem> filtered = networks;
        if (auth.isLoggedIn && auth.appUser != null) {
          final userProvince = auth.appUser!.provinceId;
          final userDistrict = auth.appUser!.district;

          if (userProvince.isNotEmpty) {
            filtered = networks.where((n) {
              if (n.provinceId == userProvince) return true;
              return false;
            }).toList();

            // Further filter by district if set
            if (userDistrict.isNotEmpty && filtered.isNotEmpty) {
              final districtFiltered = filtered.where(
                (n) => n.district == userDistrict,
              ).toList();
              if (districtFiltered.isNotEmpty) {
                filtered = districtFiltered;
              }
            }
          }
        }

        // If no filtered results, show all
        if (filtered.isEmpty && networks.isNotEmpty) {
          filtered = networks;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  const Text(
                    'ماكينات الكروت',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => widget.onSwitchTab?.call(1),
                    child: const Text(
                      'عرض الكل',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Network cards list
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Text(
                  'لا توجد شبكات متاحة حالياً',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              )
            else
              SizedBox(
                height: 140,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
                  itemBuilder: (context, index) {
                    return _buildNetworkVendingCard(filtered[index]);
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildNetworkVendingCard(NetworkItem network) {
    final accentColor = _parseColor(network.color, AppColors.primary);
    final bgColor = _parseColor(network.bgColor, AppColors.lightGreen);

    return GestureDetector(
      onTap: () => widget.onSwitchTab?.call(1),
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Emoji & name
            Row(
              children: [
                Text(
                  network.emoji,
                  style: const TextStyle(fontSize: 28),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    network.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                      fontFamily: 'NotoSansArabic',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            const Spacer(),

            // Location
            if (network.provinceName.isNotEmpty)
              Row(
                children: [
                  Icon(Icons.location_on, size: 12, color: accentColor.withValues(alpha: 0.7)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      network.provinceName,
                      style: TextStyle(
                        fontSize: 10,
                        color: accentColor.withValues(alpha: 0.7),
                        fontFamily: 'NotoSansArabic',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

            const SizedBox(height: AppSpacing.xs),

            // Available cards indicator
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.credit_card, size: 10, color: accentColor),
                  const SizedBox(width: 4),
                  Text(
                    'كروت متاحة',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVendingMachinesSkeleton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: SkeletonLoader.line(widthFactor: 0.3, height: 16),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (_, __) => const SkeletonLoader.rectangle(
              width: 150,
              height: 140,
              borderRadius: null,
            ),
          ),
        ),
      ],
    );
  }

  // -----------------------------------------------------------------------
  // Quick services grid
  // -----------------------------------------------------------------------

  Widget _buildQuickServices() {
    final services = [
      _QuickService(
        icon: Icons.add_circle,
        label: 'إيداع رصيد',
        color: AppColors.primary,
        bgColor: AppColors.lightGreen,
        onTap: () {
          // TODO: Navigate to deposit
        },
      ),
      _QuickService(
        icon: Icons.receipt_long,
        label: 'مشترياتي',
        color: AppColors.info,
        bgColor: const Color(0xFFEFF6FF),
        onTap: () {
          // TODO: Navigate to purchases
        },
      ),
      _QuickService(
        icon: Icons.account_balance,
        label: 'البنوك',
        color: AppColors.warning,
        bgColor: const Color(0xFFFFF8E1),
        onTap: () {
          // TODO: Navigate to banks
        },
      ),
      _QuickService(
        icon: Icons.satellite_alt,
        label: 'Starlink',
        color: const Color(0xFF7C3AED),
        bgColor: const Color(0xFFF3E8FF),
        onTap: () {
          widget.onSwitchTab?.call(2);
        },
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            'خدمات سريعة',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: 2.2,
            children: services.map((s) => _buildServiceCard(s)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceCard(_QuickService service) {
    return GestureDetector(
      onTap: service.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: service.bgColor,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: service.color.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: service.color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(service.icon, size: 20, color: service.color),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                service.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: service.color,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // All networks horizontal list
  // -----------------------------------------------------------------------

  Widget _buildAllNetworks() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            children: [
              const Text(
                'جميع الشبكات',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => widget.onSwitchTab?.call(1),
                child: const Text(
                  'عرض الكل',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 90,
          child: StreamBuilder<List<NetworkItem>>(
            stream: _networksStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  itemCount: 4,
                  separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
                  itemBuilder: (_, __) => const SkeletonLoader.circle(size: 60),
                );
              }

              final networks = snapshot.data ?? [];
              if (networks.isEmpty) {
                return const Center(
                  child: Text(
                    'لا توجد شبكات',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                );
              }

              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                itemCount: networks.length,
                separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, index) {
                  final network = networks[index];
                  return _buildAllNetworkChip(network);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAllNetworkChip(NetworkItem network) {
    final accentColor = _parseColor(network.color, AppColors.primary);

    return GestureDetector(
      onTap: () => widget.onSwitchTab?.call(1),
      child: Container(
        width: 80,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(network.emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              network.name,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: accentColor,
                fontFamily: 'NotoSansArabic',
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Download banner
  // -----------------------------------------------------------------------

  Widget _buildDownloadBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: GlassCard(
        backgroundColor: AppColors.lightGreen,
        borderColor: AppColors.primary.withValues(alpha: 0.15),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.download,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'حمّل التطبيق',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'نسخة أحدث مع ميزات جديدة',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_left,
              color: AppColors.primary.withValues(alpha: 0.5),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Helpers
  // -----------------------------------------------------------------------

  /// Parse a hex color string, with a fallback.
  Color _parseColor(String hex, Color fallback) {
    try {
      final cleaned = hex.replaceAll('#', '');
      if (cleaned.length == 6) {
        return Color(int.parse('FF$cleaned', radix: 16));
      }
      if (cleaned.length == 8) {
        return Color(int.parse(cleaned, radix: 16));
      }
    } catch (_) {}
    return fallback;
  }
}

// ---------------------------------------------------------------------------
// Data class for quick services
// ---------------------------------------------------------------------------

class _QuickService {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _QuickService({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });
}
