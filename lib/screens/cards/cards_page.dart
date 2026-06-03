// ============================================
// Apple.NET - Cards Page
// Card vending machine: browse, filter, and
// purchase internet cards by network & tier
// ============================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/card_item.dart';
import '../../models/network_item.dart';
import '../../models/tier_item.dart';
import '../../services/app_service.dart';
import '../../services/auth_provider.dart';
import '../../services/database_service.dart';
import '../../services/firebase_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/green_button.dart';
import '../../widgets/skeleton_loader.dart';

class CardsPage extends StatefulWidget {
  const CardsPage({super.key});

  @override
  State<CardsPage> createState() => _CardsPageState();
}

class _CardsPageState extends State<CardsPage> {
  // Filters
  String? _selectedProvinceId;
  String? _selectedDistrict;
  String? _selectedNetworkId;

  // Search
  final _searchController = TextEditingController();
  String _searchQuery = '';

  // Purchase loading
  bool _isPurchasing = false;

  // Streams
  late Stream<List<NetworkItem>> _networksStream;
  late Stream<List<TierItem>> _tiersStream;
  Stream<List<CardItem>>? _cardsStream;

  @override
  void initState() {
    super.initState();
    _networksStream = DatabaseService.watchList<NetworkItem>(
      'networks',
      (map) => NetworkItem.fromMap(map),
    );
    _tiersStream = DatabaseService.watchList<TierItem>(
      'tiers',
      (map) => TierItem.fromMap(map),
    );

    // Initialize with user's location
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.isLoggedIn && auth.appUser != null) {
        setState(() {
          _selectedProvinceId = auth.appUser!.provinceId.isNotEmpty
              ? auth.appUser!.provinceId
              : null;
          _selectedDistrict = auth.appUser!.district.isNotEmpty
              ? auth.appUser!.district
              : null;
        });
      }
      _updateCardsStream();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _updateCardsStream() {
    // Watch all cards; we'll filter on the client side for flexibility
    _cardsStream = DatabaseService.watchList<CardItem>(
      'cards',
      (map) => CardItem.fromMap(map, documentId: map['id'] as String? ?? ''),
    );
  }

  // -----------------------------------------------------------------------
  // Tier color mapping
  // -----------------------------------------------------------------------

  Color _tierColor(String tier) {
    switch (tier) {
      case '200':
        return const Color(0xFF059669); // emerald-600
      case '300':
        return const Color(0xFF0284C7); // sky-600
      case '500':
        return const Color(0xFFD97706); // amber-600
      case '1000':
        return const Color(0xFFDC2626); // red-600
      case '2000':
        return const Color(0xFF9333EA); // purple-600
      default:
        return AppColors.primary;
    }
  }

  Color _tierBgColor(String tier) {
    switch (tier) {
      case '200':
        return const Color(0xFFD1FAE5); // emerald-100
      case '300':
        return const Color(0xFFE0F2FE); // sky-100
      case '500':
        return const Color(0xFFFEF3C7); // amber-100
      case '1000':
        return const Color(0xFFFEE2E2); // red-100
      case '2000':
        return const Color(0xFFF3E8FF); // purple-100
      default:
        return AppColors.lightGreen;
    }
  }

  String _tierEmoji(String tier) {
    final cardTier = CARD_TIERS.where((t) => t.tier == tier).firstOrNull;
    return cardTier?.icon ?? '💳';
  }

  // -----------------------------------------------------------------------
  // Build
  // -----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Not logged in state
    if (!auth.isLoggedIn) {
      return _buildAuthPrompt();
    }

    return Column(
      children: [
        // Search bar
        _buildSearchBar(),

        // Filter chips
        _buildFilterChips(),

        // Cards content
        Expanded(
          child: _buildCardsContent(),
        ),
      ],
    );
  }

  // -----------------------------------------------------------------------
  // Auth prompt
  // -----------------------------------------------------------------------

  Widget _buildAuthPrompt() {
    return EmptyState(
      icon: Icons.login,
      title: 'سجّل دخولك أولاً',
      subtitle: 'يجب تسجيل الدخول لتصفح وشراء الكروت',
      actionText: 'تسجيل الدخول',
      onAction: () {
        Navigator.of(context).pushNamed('/auth');
      },
    );
  }

  // -----------------------------------------------------------------------
  // Search bar
  // -----------------------------------------------------------------------

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppRadius.xxl),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          textAlign: TextAlign.right,
          style: const TextStyle(
            fontSize: 14,
            fontFamily: 'NotoSansArabic',
          ),
          decoration: InputDecoration(
            hintText: 'ابحث عن شبكة أو كارت...',
            hintStyle: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              fontFamily: 'NotoSansArabic',
            ),
            prefixIcon: const Icon(
              Icons.search,
              size: 18,
              color: AppColors.textMuted,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.close,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
          ),
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Filter chips
  // -----------------------------------------------------------------------

  Widget _buildFilterChips() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        children: [
          // Province filter
          _buildFilterChip(
            label: _selectedProvinceId != null
                ? PROVINCES.where((p) => p.id == _selectedProvinceId).firstOrNull?.name ?? 'المحافظة'
                : 'المحافظة',
            icon: Icons.location_on,
            isSelected: _selectedProvinceId != null,
            onTap: () => _showProvincePicker(),
          ),
          const SizedBox(width: AppSpacing.sm),

          // District filter
          _buildFilterChip(
            label: _selectedDistrict ?? 'المديرية',
            icon: Icons.map,
            isSelected: _selectedDistrict != null,
            onTap: () => _showDistrictPicker(),
          ),
          const SizedBox(width: AppSpacing.sm),

          // Network filter (will be populated from stream)
          StreamBuilder<List<NetworkItem>>(
            stream: _networksStream,
            builder: (context, snapshot) {
              final networks = snapshot.data ?? [];
              return _buildFilterChip(
                label: _selectedNetworkId != null
                    ? networks.where((n) => n.id == _selectedNetworkId).firstOrNull?.name ?? 'الشبكة'
                    : 'الشبكة',
                icon: Icons.wifi,
                isSelected: _selectedNetworkId != null,
                onTap: () => _showNetworkPicker(networks),
              );
            },
          ),
          const SizedBox(width: AppSpacing.sm),

          // Clear all filters
          if (_selectedProvinceId != null ||
              _selectedDistrict != null ||
              _selectedNetworkId != null)
            _buildFilterChip(
              label: 'مسح',
              icon: Icons.close,
              isSelected: false,
              onTap: () {
                setState(() {
                  _selectedProvinceId = null;
                  _selectedDistrict = null;
                  _selectedNetworkId = null;
                });
              },
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontFamily: 'NotoSansArabic',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Cards content
  // -----------------------------------------------------------------------

  Widget _buildCardsContent() {
    return StreamBuilder<List<NetworkItem>>(
      stream: _networksStream,
      builder: (context, networkSnapshot) {
        return StreamBuilder<List<TierItem>>(
          stream: _tiersStream,
          builder: (context, tierSnapshot) {
            return StreamBuilder<List<CardItem>>(
              stream: _cardsStream,
              builder: (context, cardSnapshot) {
                // Loading state
                if (networkSnapshot.connectionState == ConnectionState.waiting ||
                    tierSnapshot.connectionState == ConnectionState.waiting) {
                  return _buildCardsSkeleton();
                }

                final networks = networkSnapshot.data ?? [];
                final tiers = tierSnapshot.data ?? [];
                final allCards = cardSnapshot.data ?? [];

                // Filter networks
                var filteredNetworks = networks;
                if (_selectedNetworkId != null) {
                  filteredNetworks = networks
                      .where((n) => n.id == _selectedNetworkId)
                      .toList();
                }
                if (_selectedProvinceId != null) {
                  filteredNetworks = filteredNetworks
                      .where((n) => n.provinceId == _selectedProvinceId)
                      .toList();
                }
                if (_selectedDistrict != null) {
                  filteredNetworks = filteredNetworks
                      .where((n) => n.district == _selectedDistrict)
                      .toList();
                }
                if (_searchQuery.isNotEmpty) {
                  filteredNetworks = filteredNetworks
                      .where((n) =>
                          n.name.toLowerCase().contains(_searchQuery.toLowerCase()))
                      .toList();
                }

                // Empty state
                if (filteredNetworks.isEmpty) {
                  return EmptyState(
                    icon: Icons.wifi_off,
                    title: 'لا توجد كروت',
                    subtitle: 'لا توجد شبكات متاحة للفلاتر المحددة',
                    actionText: 'مسح الفلاتر',
                    onAction: () {
                      setState(() {
                        _selectedProvinceId = null;
                        _selectedDistrict = null;
                        _selectedNetworkId = null;
                        _searchQuery = '';
                        _searchController.clear();
                      });
                    },
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.sm,
                    bottom: AppSpacing.xxxl,
                  ),
                  itemCount: filteredNetworks.length,
                  itemBuilder: (context, index) {
                    final network = filteredNetworks[index];
                    final networkTiers = tiers
                        .where((t) => t.networkId == network.id || t.networkId == null || t.networkId!.isEmpty)
                        .toList();

                    // Count available cards for this network
                    final availableCards = allCards
                        .where((c) => c.network == network.id && !c.isUsed)
                        .length;

                    return _buildNetworkSection(
                      network,
                      networkTiers,
                      availableCards,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildNetworkSection(
    NetworkItem network,
    List<TierItem> tiers,
    int availableCount,
  ) {
    final accentColor = _parseColor(network.color, AppColors.primary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Network header
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Text(
                network.emoji,
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      network.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    if (network.provinceName.isNotEmpty)
                      Text(
                        '${network.provinceName} - ${network.district}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                  ],
                ),
              ),
              // Available count badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  '$availableCount كارت',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
        ),

        // Tier cards
        if (tiers.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Text(
              'لا توجد فئات متاحة لهذه الشبكة',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: tiers.map((tier) {
                return _buildTierCard(tier, network, accentColor);
              }).toList(),
            ),
          ),

        const SizedBox(height: AppSpacing.lg),
        const Divider(height: 1, indent: 16, endIndent: 16),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  Widget _buildTierCard(TierItem tier, NetworkItem network, Color networkColor) {
    final tierAccent = _tierColor(tier.tier);
    final tierBg = _tierBgColor(tier.tier);
    final emoji = tier.icon.isNotEmpty ? tier.icon : _tierEmoji(tier.tier);

    return Container(
      width: (MediaQuery.of(context).size.width - AppSpacing.lg * 2 - AppSpacing.md) / 2,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tierBg,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: tierAccent.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tier emoji + tier label
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'فئة ${tier.tier}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: tierAccent,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Price
          Row(
            children: [
              Text(
                formatCurrency(tier.price.toInt()),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: tierAccent,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xs),

          // Data amount
          if (tier.data.isNotEmpty)
            Row(
              children: [
                Icon(Icons.storage, size: 12, color: tierAccent.withValues(alpha: 0.7)),
                const SizedBox(width: 4),
                Text(
                  tier.data,
                  style: TextStyle(
                    fontSize: 11,
                    color: tierAccent.withValues(alpha: 0.8),
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),

          // Duration
          if (tier.duration.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                children: [
                  Icon(Icons.access_time, size: 12, color: tierAccent.withValues(alpha: 0.7)),
                  const SizedBox(width: 4),
                  Text(
                    tier.duration,
                    style: TextStyle(
                      fontSize: 11,
                      color: tierAccent.withValues(alpha: 0.8),
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.md),

          // Buy button
          SizedBox(
            width: double.infinity,
            height: 38,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [tierAccent, tierAccent.withValues(alpha: 0.8)],
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                ),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: [
                  BoxShadow(
                    color: tierAccent.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _onBuyTapped(tier, network),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: const Center(
                    child: Text(
                      'شراء',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardsSkeleton() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          children: [
            const SkeletonLoader.circle(size: 36),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: SkeletonLoader.line(widthFactor: 0.4, height: 16)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(child: SkeletonLoader.card(height: 180)),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: SkeletonLoader.card(height: 180)),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            const SkeletonLoader.circle(size: 36),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: SkeletonLoader.line(widthFactor: 0.4, height: 16)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(child: SkeletonLoader.card(height: 180)),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: SkeletonLoader.card(height: 180)),
          ],
        ),
      ],
    );
  }

  // -----------------------------------------------------------------------
  // Purchase flow
  // -----------------------------------------------------------------------

  Future<void> _onBuyTapped(TierItem tier, NetworkItem network) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      _showAuthRequiredDialog();
      return;
    }

    // Check balance
    final balance = auth.appUser?.balance.toInt() ?? 0;
    if (balance < tier.price.toInt()) {
      _showInsufficientBalanceDialog(tier.price.toInt(), balance);
      return;
    }

    // Confirmation dialog
    final confirmed = await _showConfirmationDialog(tier, network);
    if (confirmed != true) return;

    // Find an available card for this tier & network
    setState(() => _isPurchasing = true);

    try {
      final cardSnapshot = await FirebaseService.ref('cards')
          .orderByChild('network')
          .equalTo(network.id)
          .get();

      if (!cardSnapshot.exists) {
        if (!mounted) return;
        _showErrorDialog('لا توجد كروت متاحة حالياً');
        return;
      }

      // Find first unused card matching the tier
      String? cardId;
      String? cardCode;

      for (final child in cardSnapshot.children) {
        final map = DatabaseService.castMap(child.value);
        final isUsed = map['used'] == true || map['isUsed'] == true;
        final cardTier = map['tier']?.toString() ?? '';
        if (!isUsed && cardTier == tier.tier) {
          cardId = child.key;
          cardCode = map['code']?.toString() ?? '';
          break;
        }
      }

      if (cardId == null || cardCode == null) {
        if (!mounted) return;
        _showErrorDialog('لا توجد كروت متاحة من هذه الفئة');
        return;
      }

      // Execute purchase
      await AppService.purchaseCard(
        cardId: cardId,
        networkId: network.id,
        networkName: network.name,
        price: tier.price.toInt(),
        cardCode: cardCode,
      );

      // Refresh user profile
      await auth.refreshProfile();

      if (!mounted) return;

      // Show success dialog with code
      _showSuccessDialog(cardCode, network, tier);
    } catch (e) {
      if (!mounted) return;
      _showErrorDialog(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
  }

  Future<bool?> _showConfirmationDialog(TierItem tier, NetworkItem network) {
    return showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          title: const Row(
            children: [
              Icon(Icons.shopping_cart, color: AppColors.primary, size: 24),
              SizedBox(width: AppSpacing.sm),
              Text(
                'تأكيد الشراء',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildConfirmRow('الشبكة', '${network.emoji} ${network.name}'),
              const SizedBox(height: AppSpacing.sm),
              _buildConfirmRow('الفئة', 'فئة ${tier.tier}'),
              const SizedBox(height: AppSpacing.sm),
              if (tier.data.isNotEmpty)
                _buildConfirmRow('البيانات', tier.data),
              if (tier.duration.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                _buildConfirmRow('المدة', tier.duration),
              ],
              const Divider(height: AppSpacing.xl),
              _buildConfirmRow(
                'السعر',
                formatCurrency(tier.price.toInt()),
                valueColor: AppColors.primary,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'NotoSansArabic'),
              ),
            ),
            GreenButton(
              text: 'تأكيد الشراء',
              width: 140,
              isLoading: _isPurchasing,
              onTap: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.textPrimary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ],
    );
  }

  void _showSuccessDialog(String cardCode, NetworkItem network, TierItem tier) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Success icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              const Text(
                'تم الشراء بنجاح!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),

              const SizedBox(height: AppSpacing.xs),

              Text(
                '${network.emoji} ${network.name} - فئة ${tier.tier}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),

              const SizedBox(height: AppSpacing.xl),

              // Card code display
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'كود الكارت',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SelectableText(
                      cardCode,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                        fontFamily: 'NotoSansArabic',
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Copy button
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: cardCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم نسخ الكود'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text(
                    'نسخ الكود',
                    style: TextStyle(fontFamily: 'NotoSansArabic'),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            GreenButton(
              text: 'تم',
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void _showInsufficientBalanceDialog(int price, int balance) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          title: const Row(
            children: [
              Icon(Icons.error_outline, color: AppColors.warning, size: 24),
              SizedBox(width: AppSpacing.sm),
              Text(
                'رصيد غير كافي',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'رصيدك الحالي: ${formatCurrency(balance)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'سعر الكارت: ${formatCurrency(price)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'يرجى شحن رصيدك أولاً',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontFamily: 'NotoSansArabic',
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
            GreenButton(
              text: 'شحن الرصيد',
              width: 130,
              onTap: () {
                Navigator.of(context).pop();
                // TODO: Navigate to deposit
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          title: const Row(
            children: [
              Icon(Icons.cancel, color: AppColors.destructive, size: 24),
              SizedBox(width: AppSpacing.sm),
              Text(
                'خطأ',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: const TextStyle(
              fontSize: 14,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          actions: [
            GreenButton(
              text: 'حسناً',
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void _showAuthRequiredDialog() {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          title: const Row(
            children: [
              Icon(Icons.login, color: AppColors.primary, size: 24),
              SizedBox(width: AppSpacing.sm),
              Text(
                'تسجيل الدخول مطلوب',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          content: const Text(
            'يجب تسجيل الدخول لشراء الكروت',
            style: TextStyle(
              fontSize: 14,
              fontFamily: 'NotoSansArabic',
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
            GreenButton(
              text: 'تسجيل الدخول',
              width: 140,
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamed('/auth');
              },
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Filter pickers
  // -----------------------------------------------------------------------

  void _showProvincePicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  const Text(
                    'اختر المحافظة',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: PROVINCES.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ListTile(
                      title: const Text(
                        'الكل',
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () {
                        setState(() {
                          _selectedProvinceId = null;
                          _selectedDistrict = null;
                        });
                        Navigator.of(context).pop();
                      },
                    );
                  }
                  final province = PROVINCES[index - 1];
                  return ListTile(
                    title: Text(
                      province.name,
                      style: const TextStyle(
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    trailing: _selectedProvinceId == province.id
                        ? const Icon(Icons.check, color: AppColors.primary, size: 18)
                        : null,
                    onTap: () {
                      setState(() {
                        _selectedProvinceId = province.id;
                        _selectedDistrict = null; // Reset district
                      });
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDistrictPicker() {
    if (_selectedProvinceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر المحافظة أولاً')),
      );
      return;
    }

    final districts = getDistricts(_selectedProvinceId!);
    if (districts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد مديريات لهذه المحافظة')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  const Text(
                    'اختر المديرية',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: districts.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ListTile(
                      title: const Text(
                        'الكل',
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () {
                        setState(() => _selectedDistrict = null);
                        Navigator.of(context).pop();
                      },
                    );
                  }
                  final district = districts[index - 1];
                  return ListTile(
                    title: Text(
                      district,
                      style: const TextStyle(fontFamily: 'NotoSansArabic'),
                    ),
                    trailing: _selectedDistrict == district
                        ? const Icon(Icons.check, color: AppColors.primary, size: 18)
                        : null,
                    onTap: () {
                      setState(() => _selectedDistrict = district);
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNetworkPicker(List<NetworkItem> networks) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  const Text(
                    'اختر الشبكة',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: networks.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ListTile(
                      leading: const Icon(Icons.grid_view, size: 20),
                      title: const Text(
                        'الكل',
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () {
                        setState(() => _selectedNetworkId = null);
                        Navigator.of(context).pop();
                      },
                    );
                  }
                  final network = networks[index - 1];
                  return ListTile(
                    leading: Text(network.emoji, style: const TextStyle(fontSize: 20)),
                    title: Text(
                      network.name,
                      style: const TextStyle(fontFamily: 'NotoSansArabic'),
                    ),
                    trailing: _selectedNetworkId == network.id
                        ? const Icon(Icons.check, color: AppColors.primary, size: 18)
                        : null,
                    onTap: () {
                      setState(() => _selectedNetworkId = network.id);
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Helpers
  // -----------------------------------------------------------------------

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
