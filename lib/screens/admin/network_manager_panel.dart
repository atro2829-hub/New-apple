// ============================================
// Apple.NET - Network Manager Panel
// Full-screen overlay panel for network_manager role
// Dark theme with orange accent (#F97316)
// 3 tabs: البطاقات, الطلبات, العمولات
// RTL layout, Arabic text
// ============================================

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/card_item.dart';
import '../../models/commission_entry.dart';
import '../../models/commission_setting.dart';
import '../../models/network_item.dart';
import '../../models/tier_item.dart';
import '../../services/auth_provider.dart';
import '../../services/database_service.dart';
import '../../services/firebase_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';

// ---------------------------------------------------------------------------
// Orange accent constants
// ---------------------------------------------------------------------------

const Color _kOrange = Color(0xFFF97316);
const Color _kOrangeBorder = Color(0x33F97316); // orange 20%
const Color _kDarkBg = Color(0xFF0F172A); // slate-900
const Color _kDarkSurface = Color(0xFF1E293B); // slate-800
const Color _kDarkCard = Color(0xFF334155); // slate-700
const Color _kDarkText = Color(0xFFF8FAFC); // slate-50
const Color _kDarkTextMuted = Color(0xFF94A3B8); // slate-400

// ---------------------------------------------------------------------------
// Entry Point
// ---------------------------------------------------------------------------

/// Opens the Network Manager Panel as a full-screen overlay.
Future<void> showNetworkManagerPanel(BuildContext context) {
  return Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, animation, __) {
        return FadeTransition(
          opacity: animation,
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: _NetworkManagerPanel(),
          ),
        );
      },
    ),
  );
}

// ---------------------------------------------------------------------------
// Main Panel Widget
// ---------------------------------------------------------------------------

class _NetworkManagerPanel extends StatefulWidget {
  const _NetworkManagerPanel();

  @override
  State<_NetworkManagerPanel> createState() => _NetworkManagerPanelState();
}

class _NetworkManagerPanelState extends State<_NetworkManagerPanel>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Data streams
  Stream<NetworkItem?>? _networkStream;
  Stream<List<CardItem>>? _cardsStream;
  Stream<List<CommissionEntry>>? _commissionsStream;
  Stream<CommissionSetting?>? _commissionSettingStream;
  Stream<List<TierItem>>? _tiersStream;

  // Orders stream – we fetch from 'orders' and filter by networkId
  Stream<List<Map<String, dynamic>>>? _ordersStream;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _initStreams();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _initStreams() {
    final auth = context.read<AuthProvider>();
    final networkId = auth.appUser?.managedNetwork ?? '';
    if (networkId.isEmpty) return;

    // Network details
    _networkStream = DatabaseService.watch<NetworkItem>(
      'networks/$networkId',
      (map) => NetworkItem.fromMap(map),
    );

    // Cards filtered by network (we watch all and filter client-side)
    _cardsStream = DatabaseService.watchList<CardItem>(
      'cards',
      (map) => CardItem.fromMap(map),
    ).map((cards) => cards.where((c) => c.network == networkId).toList());

    // Commission entries filtered by networkId
    _commissionsStream = DatabaseService.watchList<CommissionEntry>(
      'commissionEntries',
      (map) => CommissionEntry.fromMap(map),
    ).map((entries) =>
        entries.where((e) => e.networkId == networkId).toList());

    // Commission settings for this network
    _commissionSettingStream = DatabaseService.watchList<CommissionSetting>(
      'commissionSettings',
      (map) => CommissionSetting.fromMap(map),
    ).map((settings) {
      final match =
          settings.where((s) => s.networkId == networkId).toList();
      return match.isNotEmpty ? match.first : null;
    });

    // Tiers
    _tiersStream = DatabaseService.watchList<TierItem>(
      'tiers',
      (map) => TierItem.fromMap(map),
    );

    // Orders – watch the 'orders' node
    _ordersStream = FirebaseService.ref('orders').onValue.map((event) {
      final snapshot = event.snapshot;
      if (!snapshot.exists || snapshot.value == null) return <Map<String, dynamic>>[];

      final List<Map<String, dynamic>> items = [];
      if (snapshot.value is Map) {
        for (final entry in (snapshot.value as Map).entries) {
          try {
            final map = DatabaseService.castMap(entry.value);
            if (map['networkId'] == networkId) {
              items.add({...map, '_id': entry.key});
            }
          } catch (_) {}
        }
      }
      return items;
    });
  }

  // -----------------------------------------------------------------------
  // Build
  // -----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final networkId = auth.appUser?.managedNetwork ?? '';

    if (networkId.isEmpty) {
      return Scaffold(
        backgroundColor: _kDarkBg,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.security, size: 48, color: _kOrange),
                const SizedBox(height: 16),
                const Text(
                  'لا توجد شبكة مخصصة',
                  style: TextStyle(
                    color: _kDarkText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'تواصل مع الإدارة لتعيين شبكة لك',
                  style: TextStyle(
                    color: _kDarkTextMuted,
                    fontSize: 13,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'رجوع',
                    style: TextStyle(
                      color: _kOrange,
                      fontWeight: FontWeight.w700,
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

    return Scaffold(
      backgroundColor: _kDarkBg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(),

            // Network overview card
            _buildNetworkOverview(),

            // Tab bar
            _buildTabBar(),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _CardsTab(
                    cardsStream: _cardsStream!,
                    tiersStream: _tiersStream!,
                    networkId: networkId,
                  ),
                  _OrdersTab(
                    ordersStream: _ordersStream!,
                    cardsStream: _cardsStream!,
                    networkId: networkId,
                  ),
                  _CommissionsTab(
                    commissionsStream: _commissionsStream!,
                    commissionSettingStream: _commissionSettingStream!,
                    networkId: networkId,
                  ),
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
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        color: _kDarkSurface,
        border: Border(
          bottom: BorderSide(color: _kDarkCard, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Close button
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: _kDarkTextMuted, size: 22),
          ),

          const Spacer(),

          // Title
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.hub, color: _kOrange, size: 20),
              const SizedBox(width: 8),
              const Text(
                'لوحة إدارة الشبكة',
                style: TextStyle(
                  color: _kDarkText,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),

          const Spacer(),

          // Manager badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _kOrange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.full),
              border: Border.all(color: _kOrangeBorder),
            ),
            child: const Text(
              'مشرف',
              style: TextStyle(
                color: _kOrange,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Network Overview Card
  // -----------------------------------------------------------------------

  Widget _buildNetworkOverview() {
    if (_networkStream == null) return const SizedBox.shrink();

    return StreamBuilder<NetworkItem?>(
      stream: _networkStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildOverviewSkeleton();
        }

        final network = snapshot.data;
        if (network == null) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'لا يمكن تحميل بيانات الشبكة',
              style: TextStyle(
                color: _kDarkTextMuted,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          );
        }

        return Container(
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [_kOrange, Color(0xFFEA580C)],
            ),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: [
              BoxShadow(
                color: _kOrange.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row: emoji + name + location
              Row(
                children: [
                  // Emoji
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Center(
                      child: Text(
                        network.emoji,
                        style: const TextStyle(fontSize: 26),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),

                  // Name & location
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          network.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'NotoSansArabic',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.location_on,
                                size: 12, color: Colors.white70),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                network.provinceName.isNotEmpty
                                    ? '${network.provinceName} - ${network.district}'
                                    : network.location,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontFamily: 'NotoSansArabic',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.md),

              // Stats row
              Row(
                children: [
                  _buildOverviewStat(
                    icon: Icons.credit_card,
                    label: 'الكروت',
                    value: '...',
                    stream: _cardsStream!.map(
                        (cards) => '${cards.length}'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  _buildOverviewStat(
                    icon: Icons.check_circle,
                    label: 'متاحة',
                    value: '...',
                    stream: _cardsStream!.map((cards) =>
                        '${cards.where((c) => !c.isUsed).length}'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  _buildOverviewStat(
                    icon: Icons.account_balance_wallet,
                    label: 'السرعة',
                    value: network.speed.isNotEmpty ? network.speed : '--',
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverviewStat({
    required IconData icon,
    required String label,
    required String value,
    Stream<String>? stream,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: Colors.white70),
            const SizedBox(height: 4),
            if (stream != null)
              StreamBuilder<String>(
                stream: stream,
                builder: (_, snap) => Text(
                  snap.data ?? value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              )
            else
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 9,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewSkeleton() {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      height: 140,
      decoration: BoxDecoration(
        color: _kDarkSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: _kOrange, strokeWidth: 2),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Tab Bar
  // -----------------------------------------------------------------------

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      decoration: BoxDecoration(
        color: _kDarkSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: _kDarkCard, width: 1),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorColor: _kOrange,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: _kOrange,
        unselectedLabelColor: _kDarkTextMuted,
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          fontFamily: 'NotoSansArabic',
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          fontFamily: 'NotoSansArabic',
        ),
        tabs: const [
          Tab(text: 'البطاقات'),
          Tab(text: 'الطلبات'),
          Tab(text: 'العمولات'),
        ],
      ),
    );
  }
}

// ===========================================================================
// Tab 1: البطاقات (Cards)
// ===========================================================================

class _CardsTab extends StatefulWidget {
  final Stream<List<CardItem>> cardsStream;
  final Stream<List<TierItem>> tiersStream;
  final String networkId;

  const _CardsTab({
    required this.cardsStream,
    required this.tiersStream,
    required this.networkId,
  });

  @override
  State<_CardsTab> createState() => _CardsTabState();
}

class _CardsTabState extends State<_CardsTab> {
  _CardFilter _filter = _CardFilter.all;
  bool _isGenerating = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CardItem>>(
      stream: widget.cardsStream,
      builder: (context, cardSnapshot) {
        if (cardSnapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingList();
        }

        if (cardSnapshot.hasError) {
          return _buildErrorState(cardSnapshot.error.toString());
        }

        final allCards = cardSnapshot.data ?? [];
        final filteredCards = _applyFilter(allCards);
        final availableCount = allCards.where((c) => !c.isUsed).length;
        final usedCount = allCards.where((c) => c.isUsed).length;

        return Column(
          children: [
            // Summary row
            _buildCardsSummary(allCards.length, availableCount, usedCount),

            // Filter chips + generate button
            _buildFilterAndActions(allCards),

            // Cards list
            Expanded(
              child: filteredCards.isEmpty
                  ? EmptyState(
                      icon: Icons.credit_card,
                      title: 'لا توجد بطاقات',
                      subtitle: _filter == _CardFilter.available
                          ? 'كل البطاقات مستخدمة'
                          : 'لم يتم إنشاء بطاقات بعد',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.xxxl,
                      ),
                      itemCount: filteredCards.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, index) =>
                          _buildCardItem(filteredCards[index]),
                    ),
            ),
          ],
        );
      },
    );
  }

  // ---- Summary ----

  Widget _buildCardsSummary(int total, int available, int used) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: [
          _buildStatChip('الكل', '$total', _kDarkText),
          const SizedBox(width: AppSpacing.sm),
          _buildStatChip('متاحة', '$available', AppColors.success),
          const SizedBox(width: AppSpacing.sm),
          _buildStatChip('مستخدمة', '$used', _kOrange),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: _kDarkSurface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: _kDarkCard),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                fontFamily: 'NotoSansArabic',
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: _kDarkTextMuted,
                fontSize: 10,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Filter & Actions ----

  Widget _buildFilterAndActions(List<CardItem> allCards) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: [
          // Filter chips
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _CardFilter.values.map((f) {
                  final isActive = _filter == f;
                  return Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.sm),
                    child: GestureDetector(
                      onTap: () => setState(() => _filter = f),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs + 2,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? _kOrange.withValues(alpha: 0.2)
                              : _kDarkSurface,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          border: Border.all(
                            color: isActive ? _kOrange : _kDarkCard,
                          ),
                        ),
                        child: Text(
                          f.label,
                          style: TextStyle(
                            color: isActive ? _kOrange : _kDarkTextMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'NotoSansArabic',
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(width: AppSpacing.sm),

          // Generate button
          GestureDetector(
            onTap: () => _showGenerateDialog(context, allCards),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs + 2,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_kOrange, Color(0xFFEA580C)],
                ),
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 14, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'إنشاء',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Card Item ----

  Widget _buildCardItem(CardItem card) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: _kDarkSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _kDarkCard),
      ),
      child: Row(
        children: [
          // Status indicator
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: card.isUsed
                  ? AppColors.destructive.withValues(alpha: 0.15)
                  : AppColors.success.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              card.isUsed ? Icons.cancel : Icons.check_circle,
              size: 20,
              color: card.isUsed ? AppColors.destructive : AppColors.success,
            ),
          ),

          const SizedBox(width: AppSpacing.md),

          // Card details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      card.code.isNotEmpty
                          ? '${card.code.substring(0, card.code.length > 8 ? 8 : card.code.length)}...'
                          : 'بطاقة',
                      style: const TextStyle(
                        color: _kDarkText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    if (card.tier.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: _kOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          card.tier,
                          style: const TextStyle(
                            color: _kOrange,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'NotoSansArabic',
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  card.data.isNotEmpty
                      ? '${card.data} - ${card.duration}'
                      : 'سعر: ${card.price} ريال',
                  style: const TextStyle(
                    color: _kDarkTextMuted,
                    fontSize: 11,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ),

          // Price
          Text(
            '${card.price.toInt()}',
            style: TextStyle(
              color: card.isUsed ? _kDarkTextMuted : _kOrange,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const SizedBox(width: 2),
          Text(
            'ر.ي',
            style: TextStyle(
              color: card.isUsed ? _kDarkTextMuted : _kOrange,
              fontSize: 10,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  // ---- Generate Dialog ----

  void _showGenerateDialog(BuildContext context, List<CardItem> existingCards) {
    String selectedTier = '';
    int quantity = 10;

    // Get unique tiers from existing cards
    final tiers = existingCards
        .map((c) => c.tier)
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: _kDarkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    const Row(
                      children: [
                        Icon(Icons.add_circle,
                            color: _kOrange, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'إنشاء بطاقات جديدة',
                          style: TextStyle(
                            color: _kDarkText,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'NotoSansArabic',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    // Tier selector
                    const Text(
                      'الفئة',
                      style: TextStyle(
                        color: _kDarkTextMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (tiers.isEmpty)
                      const Text(
                        'لا توجد فئات حالياً',
                        style: TextStyle(
                          color: _kDarkTextMuted,
                          fontSize: 12,
                          fontFamily: 'NotoSansArabic',
                        ),
                      )
                    else
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: tiers.map((tier) {
                          final isActive = selectedTier == tier;
                          return GestureDetector(
                            onTap: () =>
                                setSheetState(() => selectedTier = tier),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.xs + 2,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? _kOrange.withValues(alpha: 0.2)
                                    : _kDarkCard,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                                border: Border.all(
                                  color: isActive ? _kOrange : _kDarkCard,
                                ),
                              ),
                              child: Text(
                                tier,
                                style: TextStyle(
                                  color: isActive ? _kOrange : _kDarkTextMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'NotoSansArabic',
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                    const SizedBox(height: AppSpacing.xl),

                    // Quantity
                    const Text(
                      'العدد',
                      style: TextStyle(
                        color: _kDarkTextMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        _buildQtyButton(Icons.remove, () {
                          setSheetState(() {
                            if (quantity > 1) quantity--;
                          });
                        }),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          '$quantity',
                          style: const TextStyle(
                            color: _kDarkText,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'NotoSansArabic',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        _buildQtyButton(Icons.add, () {
                          setSheetState(() {
                            if (quantity < 100) quantity++;
                          });
                        }),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.xxl),

                    // Generate button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_kOrange, Color(0xFFEA580C)],
                          ),
                          borderRadius:
                              BorderRadius.circular(AppRadius.xxl),
                          boxShadow: [
                            BoxShadow(
                              color: _kOrange.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius:
                                BorderRadius.circular(AppRadius.xxl),
                            onTap: _isGenerating
                                ? null
                                : () async {
                                    if (selectedTier.isEmpty && tiers.isNotEmpty) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('اختر فئة أولاً'),
                                          backgroundColor: _kDarkCard,
                                        ),
                                      );
                                      return;
                                    }
                                    setSheetState(
                                        () => _isGenerating = true);
                                    await _generateCards(
                                      tier: selectedTier,
                                      quantity: quantity,
                                    );
                                    if (context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  },
                            child: Center(
                              child: _isGenerating
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'إنشاء البطاقات',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        fontFamily: 'NotoSansArabic',
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQtyButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _kDarkCard,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Icon(icon, color: _kDarkText, size: 20),
      ),
    );
  }

  Future<void> _generateCards({
    required String tier,
    required int quantity,
  }) async {
    try {
      for (int i = 0; i < quantity; i++) {
        final code = _generateCardCode();
        await DatabaseService.push('cards', {
          'code': code,
          'price': _priceForTier(tier),
          'data': '',
          'duration': '',
          'isUsed': false,
          'usedBy': '',
          'tier': tier,
          'network': widget.networkId,
          'createdAt': ServerValue.timestamp,
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم إنشاء $quantity بطاقة بنجاح'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: $e'),
            backgroundColor: AppColors.destructive,
          ),
        );
      }
    }
  }

  String _generateCardCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final buffer = StringBuffer();
    for (int i = 0; i < 12; i++) {
      buffer.write(chars[DateTime.now().microsecond % chars.length]);
    }
    return buffer.toString();
  }

  double _priceForTier(String tier) {
    switch (tier.toLowerCase()) {
      case '200':
        return 200;
      case '500':
        return 500;
      case '1000':
        return 1000;
      case '2000':
        return 2000;
      default:
        return 0;
    }
  }

  List<CardItem> _applyFilter(List<CardItem> cards) {
    switch (_filter) {
      case _CardFilter.available:
        return cards.where((c) => !c.isUsed).toList();
      case _CardFilter.used:
        return cards.where((c) => c.isUsed).toList();
      case _CardFilter.all:
        return cards;
    }
  }

  Widget _buildLoadingList() {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, __) => Container(
        height: 72,
        decoration: BoxDecoration(
          color: _kDarkSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: _kOrange, strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                size: 48, color: AppColors.destructive),
            const SizedBox(height: 16),
            Text(
              'خطأ في التحميل',
              style: const TextStyle(
                color: _kDarkText,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                fontFamily: 'NotoSansArabic',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: const TextStyle(
                color: _kDarkTextMuted,
                fontSize: 13,
                fontFamily: 'NotoSansArabic',
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

enum _CardFilter { all, available, used }

extension _CardFilterLabel on _CardFilter {
  String get label {
    switch (this) {
      case _CardFilter.all:
        return 'الكل';
      case _CardFilter.available:
        return 'متاحة';
      case _CardFilter.used:
        return 'مستخدمة';
    }
  }
}

// ===========================================================================
// Tab 2: الطلبات (Orders)
// ===========================================================================

class _OrdersTab extends StatefulWidget {
  final Stream<List<Map<String, dynamic>>> ordersStream;
  final Stream<List<CardItem>> cardsStream;
  final String networkId;

  const _OrdersTab({
    required this.ordersStream,
    required this.cardsStream,
    required this.networkId,
  });

  @override
  State<_OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<_OrdersTab> {
  _OrderPeriod _period = _OrderPeriod.all;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: widget.ordersStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingList();
        }

        if (snapshot.hasError) {
          return _buildErrorState(snapshot.error.toString());
        }

        final allOrders = snapshot.data ?? [];
        final filteredOrders = _applyPeriodFilter(allOrders);

        // Compute stats
        final totalRevenue = allOrders.fold<double>(
          0,
          (sum, o) => sum + ((o['price'] as num?)?.toDouble() ?? 0),
        );

        final todayRevenue = allOrders
            .where((o) {
              final ts = o['createdAt'];
              if (ts is num) {
                final date =
                    DateTime.fromMillisecondsSinceEpoch(ts.toInt());
                final now = DateTime.now();
                return date.year == now.year &&
                    date.month == now.month &&
                    date.day == now.day;
              }
              return false;
            })
            .fold<double>(
              0,
              (sum, o) => sum + ((o['price'] as num?)?.toDouble() ?? 0),
            );

        return Column(
          children: [
            // Revenue summary
            _buildRevenueSummary(totalRevenue, todayRevenue, allOrders.length),

            // Period filter
            _buildPeriodFilter(),

            // Orders list
            Expanded(
              child: filteredOrders.isEmpty
                  ? const EmptyState(
                      icon: Icons.receipt_long,
                      title: 'لا توجد طلبات',
                      subtitle: 'لم يتم تسجيل أي مشتريات بعد',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.xxxl,
                      ),
                      itemCount: filteredOrders.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, index) =>
                          _buildOrderItem(filteredOrders[index]),
                    ),
            ),
          ],
        );
      },
    );
  }

  // ---- Revenue Summary ----

  Widget _buildRevenueSummary(
      double totalRevenue, double todayRevenue, int orderCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: _kDarkSurface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: _kDarkCard),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.trending_up,
                    color: _kOrange, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'إجمالي الإيرادات',
                  style: TextStyle(
                    color: _kDarkTextMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                const Spacer(),
                Text(
                  '${totalRevenue.toInt()} ر.ي',
                  style: const TextStyle(
                    color: _kOrange,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(color: _kDarkCard, height: 1),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                _buildRevenueStat('اليوم', '${todayRevenue.toInt()}', _kOrange),
                _buildRevenueStat(
                    'الطلبات', '$orderCount', AppColors.info),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: _kDarkTextMuted,
              fontSize: 11,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  // ---- Period Filter ----

  Widget _buildPeriodFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: _OrderPeriod.values.map((p) {
          final isActive = _period == p;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _period = p),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: isActive
                      ? _kOrange.withValues(alpha: 0.2)
                      : _kDarkSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: isActive ? _kOrange : _kDarkCard,
                  ),
                ),
                child: Text(
                  p.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isActive ? _kOrange : _kDarkTextMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ---- Order Item ----

  Widget _buildOrderItem(Map<String, dynamic> order) {
    final price = (order['price'] as num?)?.toDouble() ?? 0;
    final networkName = order['networkName'] as String? ?? '';
    final cardCode = order['cardCode'] as String? ?? '';
    final status = order['status'] as String? ?? 'completed';
    final createdAt = order['createdAt'];

    String dateStr = '--';
    if (createdAt is num) {
      final date =
          DateTime.fromMillisecondsSinceEpoch(createdAt.toInt());
      dateStr =
          '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: _kDarkSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _kDarkCard),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _kOrange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.receipt_long,
                size: 20, color: _kOrange),
          ),

          const SizedBox(width: AppSpacing.md),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  networkName.isNotEmpty ? networkName : 'طلب شراء',
                  style: const TextStyle(
                    color: _kDarkText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      dateStr,
                      style: const TextStyle(
                        color: _kDarkTextMuted,
                        fontSize: 11,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    if (cardCode.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        cardCode.length > 8
                            ? '#${cardCode.substring(0, 8)}'
                            : '#$cardCode',
                        style: const TextStyle(
                          color: _kDarkTextMuted,
                          fontSize: 11,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Price & status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${price.toInt()} ر.ي',
                style: const TextStyle(
                  color: _kOrange,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: 2),
              StatusBadge(
                text: status == 'completed' ? 'مكتمل' : status,
                status: status == 'completed'
                    ? BadgeStatus.success
                    : BadgeStatus.pending,
                fontSize: 9,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Helpers ----

  List<Map<String, dynamic>> _applyPeriodFilter(
      List<Map<String, dynamic>> orders) {
    if (_period == _OrderPeriod.all) return orders;

    final now = DateTime.now();

    return orders.where((o) {
      final ts = o['createdAt'];
      if (ts is! num) return false;
      final date = DateTime.fromMillisecondsSinceEpoch(ts.toInt());

      switch (_period) {
        case _OrderPeriod.today:
          return date.year == now.year &&
              date.month == now.month &&
              date.day == now.day;
        case _OrderPeriod.week:
          final weekAgo = now.subtract(const Duration(days: 7));
          return date.isAfter(weekAgo);
        case _OrderPeriod.month:
          return date.year == now.year && date.month == now.month;
        case _OrderPeriod.all:
          return true;
      }
    }).toList();
  }

  Widget _buildLoadingList() {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, __) => Container(
        height: 72,
        decoration: BoxDecoration(
          color: _kDarkSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: _kOrange, strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                size: 48, color: AppColors.destructive),
            const SizedBox(height: 16),
            const Text(
              'خطأ في التحميل',
              style: TextStyle(
                color: _kDarkText,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                fontFamily: 'NotoSansArabic',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: const TextStyle(
                color: _kDarkTextMuted,
                fontSize: 13,
                fontFamily: 'NotoSansArabic',
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

enum _OrderPeriod { today, week, month, all }

extension _OrderPeriodLabel on _OrderPeriod {
  String get label {
    switch (this) {
      case _OrderPeriod.today:
        return 'يومي';
      case _OrderPeriod.week:
        return 'أسبوعي';
      case _OrderPeriod.month:
        return 'شهري';
      case _OrderPeriod.all:
        return 'الكل';
    }
  }
}

// ===========================================================================
// Tab 3: العمولات (Commissions)
// ===========================================================================

class _CommissionsTab extends StatefulWidget {
  final Stream<List<CommissionEntry>> commissionsStream;
  final Stream<CommissionSetting?> commissionSettingStream;
  final String networkId;

  const _CommissionsTab({
    required this.commissionsStream,
    required this.commissionSettingStream,
    required this.networkId,
  });

  @override
  State<_CommissionsTab> createState() => _CommissionsTabState();
}

class _CommissionsTabState extends State<_CommissionsTab> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CommissionEntry>>(
      stream: widget.commissionsStream,
      builder: (context, commissionSnapshot) {
        if (commissionSnapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingList();
        }

        if (commissionSnapshot.hasError) {
          return _buildErrorState(commissionSnapshot.error.toString());
        }

        final entries = commissionSnapshot.data ?? [];
        final totalEarned =
            entries.fold<double>(0, (s, e) => s + e.commissionAmount);
        final totalPaid = entries
            .where((e) => e.isPaid)
            .fold<double>(0, (s, e) => s + e.commissionAmount);
        final totalPending = totalEarned - totalPaid;

        return Column(
          children: [
            // Commission summary + rate
            _buildCommissionSummary(totalEarned, totalPaid, totalPending),

            // Monthly summary
            if (entries.isNotEmpty) _buildMonthlySummary(entries),

            // Mark paid section
            if (entries.any((e) => !e.isPaid)) _buildMarkPaidSection(entries),

            // Commission entries list
            Expanded(
              child: entries.isEmpty
                  ? const EmptyState(
                      icon: Icons.monetization_on,
                      title: 'لا توجد عمولات',
                      subtitle: 'لم يتم تسجيل أي عمولات بعد',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.xxxl,
                      ),
                      itemCount: entries.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, index) =>
                          _buildCommissionEntry(entries[index]),
                    ),
            ),
          ],
        );
      },
    );
  }

  // ---- Commission Summary ----

  Widget _buildCommissionSummary(
      double totalEarned, double totalPaid, double totalPending) {
    return StreamBuilder<CommissionSetting?>(
      stream: widget.commissionSettingStream,
      builder: (context, settingSnapshot) {
        final rate = settingSnapshot.data?.defaultRate ?? 0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: _kDarkSurface,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: _kDarkCard),
            ),
            child: Column(
              children: [
                // Rate display
                Row(
                  children: [
                    const Icon(Icons.percent,
                        color: _kOrange, size: 18),
                    const SizedBox(width: 8),
                    const Text(
                      'نسبة العمولة',
                      style: TextStyle(
                        color: _kDarkTextMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: _kOrange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(color: _kOrangeBorder),
                      ),
                      child: Text(
                        '$rate%',
                        style: const TextStyle(
                          color: _kOrange,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.md),
                const Divider(color: _kDarkCard, height: 1),
                const SizedBox(height: AppSpacing.md),

                // Stats row
                Row(
                  children: [
                    _buildCommissionStat(
                        'إجمالي', '${totalEarned.toInt()}', _kOrange),
                    _buildCommissionStat(
                        'مدفوع', '${totalPaid.toInt()}', AppColors.success),
                    _buildCommissionStat(
                        'معلّق', '${totalPending.toInt()}', AppColors.warning),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCommissionStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: _kDarkTextMuted,
              fontSize: 11,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  // ---- Monthly Summary ----

  Widget _buildMonthlySummary(List<CommissionEntry> entries) {
    // Group by month
    final monthlyMap = <String, List<CommissionEntry>>{};
    for (final entry in entries) {
      final key = entry.month.isNotEmpty ? entry.month : _monthKey(entry.soldAt);
      monthlyMap.putIfAbsent(key, () => []).add(entry);
    }

    // Sort months descending
    final months = monthlyMap.keys.toList()..sort((a, b) => b.compareTo(a));

    // Show only last 3 months
    final displayMonths = months.take(3).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ملخص شهري',
            style: TextStyle(
              color: _kDarkTextMuted,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...displayMonths.map((month) {
            final monthEntries = monthlyMap[month]!;
            final monthTotal = monthEntries.fold<double>(
                0, (s, e) => s + e.commissionAmount);
            final monthPaid = monthEntries
                .where((e) => e.isPaid)
                .fold<double>(0, (s, e) => s + e.commissionAmount);
            final monthPending = monthTotal - monthPaid;

            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: _kDarkSurface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: _kDarkCard),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today,
                      size: 16, color: _kDarkTextMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      month,
                      style: const TextStyle(
                        color: _kDarkText,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ),
                  Text(
                    '${monthTotal.toInt()} ر.ي',
                    style: const TextStyle(
                      color: _kOrange,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusBadge(
                    text: monthPending > 0
                        ? '${monthPending.toInt()} معلّق'
                        : 'مدفوع',
                    status: monthPending > 0
                        ? BadgeStatus.pending
                        : BadgeStatus.success,
                    fontSize: 9,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ---- Mark Paid Section ----

  Widget _buildMarkPaidSection(List<CommissionEntry> entries) {
    final unpaidEntries = entries.where((e) => !e.isPaid).toList();
    final totalUnpaid =
        unpaidEntries.fold<double>(0, (s, e) => s + e.commissionAmount);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: AppColors.warning.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.access_time, size: 18, color: AppColors.warning),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'عمولات معلّقة',
                    style: TextStyle(
                      color: _kDarkText,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  Text(
                    '${unpaidEntries.length} عمولة - ${totalUnpaid.toInt()} ر.ي',
                    style: const TextStyle(
                      color: _kDarkTextMuted,
                      fontSize: 11,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _markAllAsPaid(unpaidEntries),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.3),
                  ),
                ),
                child: const Text(
                  'تحصيل الكل',
                  style: TextStyle(
                    color: AppColors.success,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markAllAsPaid(List<CommissionEntry> entries) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _kDarkSurface,
          title: const Text(
            'تأكيد التحصيل',
            style: TextStyle(
              color: _kDarkText,
              fontWeight: FontWeight.w800,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          content: Text(
            'هل تريد تحصيل ${entries.length} عمولة؟',
            style: const TextStyle(
              color: _kDarkTextMuted,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'إلغاء',
                style: TextStyle(
                  color: _kDarkTextMuted,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'تحصيل',
                style: TextStyle(
                  color: _kOrange,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    try {
      for (final entry in entries) {
        await DatabaseService.update('commissionEntries/${entry.id}', {
          'isPaid': true,
          'paidAt': ServerValue.timestamp,
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تحصيل العمولات بنجاح'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: $e'),
            backgroundColor: AppColors.destructive,
          ),
        );
      }
    }
  }

  // ---- Commission Entry Item ----

  Widget _buildCommissionEntry(CommissionEntry entry) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: _kDarkSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _kDarkCard),
      ),
      child: Row(
        children: [
          // Status icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: entry.isPaid
                  ? AppColors.success.withValues(alpha: 0.15)
                  : AppColors.warning.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              entry.isPaid ? Icons.check_circle : Icons.access_time,
              size: 20,
              color:
                  entry.isPaid ? AppColors.success : AppColors.warning,
            ),
          ),

          const SizedBox(width: AppSpacing.md),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      entry.cardTier.isNotEmpty ? entry.cardTier : 'عمولة',
                      style: const TextStyle(
                        color: _kDarkText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    if (entry.networkName.isNotEmpty)
                      Text(
                        entry.networkName,
                        style: const TextStyle(
                          color: _kDarkTextMuted,
                          fontSize: 11,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.commissionRate}% من ${entry.cardPrice.toInt()} ر.ي',
                  style: const TextStyle(
                    color: _kDarkTextMuted,
                    fontSize: 11,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ),

          // Amount & status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${entry.commissionAmount.toInt()} ر.ي',
                style: TextStyle(
                  color: entry.isPaid ? AppColors.success : _kOrange,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: 2),
              StatusBadge(
                text: entry.isPaid ? 'مدفوع' : 'معلّق',
                status: entry.isPaid
                    ? BadgeStatus.success
                    : BadgeStatus.pending,
                fontSize: 9,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Helpers ----

  String _monthKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  Widget _buildLoadingList() {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, __) => Container(
        height: 72,
        decoration: BoxDecoration(
          color: _kDarkSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: _kOrange, strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                size: 48, color: AppColors.destructive),
            const SizedBox(height: 16),
            const Text(
              'خطأ في التحميل',
              style: TextStyle(
                color: _kDarkText,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                fontFamily: 'NotoSansArabic',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: const TextStyle(
                color: _kDarkTextMuted,
                fontSize: 13,
                fontFamily: 'NotoSansArabic',
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
