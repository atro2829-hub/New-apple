// ============================================
// Apple.NET - Purchased Cards Page
// Shows all cards purchased by the current user
// with copy, search, and filter by network
// ============================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/card_item.dart';
import '../../services/auth_provider.dart';
import '../../services/database_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/green_button.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/status_badge.dart';
import '../auth/auth_screen.dart';

class PurchasedPage extends StatefulWidget {
  const PurchasedPage({super.key});

  @override
  State<PurchasedPage> createState() => _PurchasedPageState();
}

class _PurchasedPageState extends State<PurchasedPage> {
  List<CardItem> _allCards = [];
  List<CardItem> _filteredCards = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  String? _selectedNetwork;
  Stream<List<CardItem>>? _cardsStream;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.isLoggedIn) {
        _startListening(auth.uid);
      }
    });
  }

  void _startListening(String uid) {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    _cardsStream = DatabaseService.watchList<CardItem>(
      'cards',
      (map) => CardItem.fromMap(map),
    );

    _cardsStream!.listen(
      (cards) {
        if (!mounted) return;
        // Filter cards that belong to current user (used or purchased)
        final myCards = cards.where((c) => c.usedBy == uid).toList();
        // Sort by creation date descending
        myCards.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        setState(() {
          _allCards = myCards;
          _applyFilters();
          _isLoading = false;
        });
      },
      onError: (e) {
        if (!mounted) return;
        setState(() {
          _error = 'فشل تحميل المشتريات';
          _isLoading = false;
        });
      },
    );
  }

  void _applyFilters() {
    var result = _allCards;

    // Filter by network
    if (_selectedNetwork != null) {
      result = result.where((c) => c.network == _selectedNetwork).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((c) {
        return c.code.toLowerCase().contains(q) ||
            c.network.toLowerCase().contains(q) ||
            c.tier.toLowerCase().contains(q);
      }).toList();
    }

    _filteredCards = result;
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ الكود'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn) {
      return _buildAuthPrompt();
    }

    if (_isLoading) {
      return _buildSkeleton();
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_error!, style: const TextStyle(color: AppColors.destructive, fontFamily: 'NotoSansArabic')),
            const SizedBox(height: AppSpacing.lg),
            GreenButton(
              text: 'إعادة المحاولة',
              onTap: () => _startListening(auth.uid),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _startListening(auth.uid),
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Search & Filter
          SliverToBoxAdapter(child: _buildSearchFilter()),

          // Cards list
          if (_filteredCards.isEmpty)
            SliverFillRemaining(
              child: EmptyState(
                icon: Icons.receipt_long,
                title: 'لا توجد مشتريات',
                subtitle: 'لم تقم بشراء أي كروت بعد',
                actionText: 'تصفح الكروت',
                onAction: () {
                  // Navigate to cards tab
                },
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildCardItem(_filteredCards[index]),
                  childCount: _filteredCards.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Search & Filter
  // ---------------------------------------------------------------------------

  Widget _buildSearchFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm,
      ),
      child: Column(
        children: [
          // Search bar
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: TextField(
              onChanged: (v) {
                setState(() {
                  _searchQuery = v;
                  _applyFilters();
                });
              },
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                fontFamily: 'NotoSansArabic',
              ),
              decoration: InputDecoration(
                hintText: 'بحث بالكود أو الشبكة...',
                hintStyle: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  fontFamily: 'NotoSansArabic',
                ),
                prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Network filter chips
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              children: [
                _buildFilterChip('الكل', null),
                ...NETWORKS.map((n) => _buildFilterChip(n.name, n.id)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String? networkId) {
    final isSelected = _selectedNetwork == networkId;
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.sm),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansArabic',
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
        selected: isSelected,
        onSelected: (_) {
          setState(() {
            _selectedNetwork = isSelected ? null : networkId;
            _applyFilters();
          });
        },
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.surfaceVariant,
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Card Item
  // ---------------------------------------------------------------------------

  Widget _buildCardItem(CardItem card) {
    final network = NETWORKS.where((n) => n.id == card.network).firstOrNull;
    final networkName = network?.name ?? card.network;
    final networkEmoji = network?.emoji ?? '📶';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: network name + tier badge
            Row(
              children: [
                Text(
                  networkEmoji,
                  style: const TextStyle(fontSize: 20),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    networkName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ),
                StatusBadge(
                  text: card.tier.isNotEmpty ? 'فئة ${card.tier}' : 'كارت',
                  status: BadgeStatus.info,
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),

            // Code display with copy button
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      card.code,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                        fontFamily: 'monospace',
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _copyCode(card.code),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const Icon(
                        Icons.copy,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Details row
            Row(
              children: [
                _buildDetailChip(Icons.wifi, card.data.isNotEmpty ? card.data : '—'),
                const SizedBox(width: AppSpacing.sm),
                _buildDetailChip(Icons.access_time, card.duration.isNotEmpty ? card.duration : '—'),
                const SizedBox(width: AppSpacing.sm),
                _buildDetailChip(Icons.monetization_on, formatCurrency(card.price.toInt())),
              ],
            ),

            // Purchase date
            if (card.usedAt != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 13, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    'تم الشراء: ${_formatDate(card.usedAt!)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightGreen.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    try {
      return formatDate(date.millisecondsSinceEpoch);
    } catch (_) {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  // ---------------------------------------------------------------------------
  // Auth prompt
  // ---------------------------------------------------------------------------

  Widget _buildAuthPrompt() {
    return EmptyState(
      icon: Icons.lock,
      title: 'تسجيل الدخول مطلوب',
      subtitle: 'يجب تسجيل الدخول لعرض مشترياتك',
      actionText: 'تسجيل الدخول',
      onAction: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Loading skeleton
  // ---------------------------------------------------------------------------

  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      itemCount: 4,
      itemBuilder: (_, _) => const Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.md),
        child: SkeletonLoader.card(height: 180),
      ),
    );
  }
}
