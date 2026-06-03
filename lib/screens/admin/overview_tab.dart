import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Statistics dashboard tab.
class OverviewTab extends StatefulWidget {
  final VoidCallback onBadgeUpdate;
  const OverviewTab({super.key, required this.onBadgeUpdate});

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  bool _loading = true;
  int totalUsers = 0;
  int totalCards = 0;
  int totalAvailable = 0;
  double totalRevenue = 0;
  double totalDeposits = 0;
  int pendingDeposits = 0;
  int approvedDeposits = 0;
  int rejectedDeposits = 0;
  int pendingSubmissions = 0;
  int totalNetworks = 0;
  double totalCommissions = 0;
  List<AppUser> topUsers = [];
  List<NetworkItem> networks = [];
  Map<String, double> revenueByNetwork = {};
  Map<String, int> cardsByTier = {};
  List<double> weeklyRevenue = [0, 0, 0, 0, 0, 0, 0];
  List<CreditHistory> recentActivity = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      // Load users
      final users = await DatabaseService.getList<AppUser>(
        'users',
        (map) => AppUser.fromMap(map),
      );

      // Load cards
      final cards = await DatabaseService.getList<CardItem>(
        'cards',
        (map) => CardItem.fromMap(map),
      );

      // Load deposit requests
      final deposits = await DatabaseService.getList<DepositRequest>(
        'depositRequests',
        (map) => DepositRequest.fromMap(map),
      );

      // Load networks
      final nets = await DatabaseService.getList<NetworkItem>(
        'networks',
        (map) => NetworkItem.fromMap(map),
      );

      // Load submissions
      final subs = await DatabaseService.getList<NetworkSubmission>(
        'networkSubmissions',
        (map) => NetworkSubmission.fromMap(map),
      );

      // Load commission entries
      final commissions = await DatabaseService.getList<CommissionEntry>(
        'commissionEntries',
        (map) => CommissionEntry.fromMap(map),
      );

      // Load recent credit history
      final history = await DatabaseService.getList<CreditHistory>(
        'creditHistory',
        (map) => CreditHistory.fromMap(map),
      );

      // Calculate stats
      double rev = 0;
      double dep = 0;
      int pDep = 0, aDep = 0, rDep = 0;
      int pSub = 0;

      for (final d in deposits) {
        dep += d.amount;
        if (d.status == DepositStatus.approved) {
          rev += d.amount;
          aDep++;
        } else if (d.status == DepositStatus.pending) {
          pDep++;
        } else {
          rDep++;
        }
      }

      for (final s in subs) {
        if (s.status == SubmissionStatus.pending) pSub++;
      }

      // Revenue by network
      final Map<String, double> netRev = {};
      for (final card in cards) {
        if (card.isUsed) {
          netRev[card.network] = (netRev[card.network] ?? 0) + card.price;
        }
      }

      // Cards by tier
      final Map<String, int> tierCards = {};
      for (final card in cards) {
        tierCards[card.tier] = (tierCards[card.tier] ?? 0) + 1;
      }

      // Top users by balance
      final sorted = List<AppUser>.from(users)
        ..sort((a, b) => b.balance.compareTo(a.balance));

      // Commissions total
      double commTotal = 0;
      for (final c in commissions) {
        if (!c.isPaid) commTotal += c.commissionAmount;
      }

      // Weekly revenue (simple approach - distribute deposits across 7 days)
      final now = DateTime.now();
      final List<double> weekRev = List.filled(7, 0.0);
      for (final d in deposits) {
        if (d.status == DepositStatus.approved) {
          final daysDiff = now.difference(d.createdAt).inDays;
          if (daysDiff >= 0 && daysDiff < 7) {
            weekRev[6 - daysDiff] += d.amount;
          }
        }
      }

      if (mounted) {
        setState(() {
          totalUsers = users.length;
          totalCards = cards.length;
          totalAvailable = cards.where((c) => !c.isUsed).length;
          totalRevenue = rev;
          totalDeposits = dep;
          pendingDeposits = pDep;
          approvedDeposits = aDep;
          rejectedDeposits = rDep;
          pendingSubmissions = pSub;
          totalNetworks = nets.length;
          totalCommissions = commTotal;
          topUsers = sorted.take(5).toList();
          networks = nets;
          revenueByNetwork = netRev;
          cardsByTier = tierCards;
          weeklyRevenue = weekRev;
          recentActivity = history.take(10).toList();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الإحصائيات...');

    return RefreshIndicator(
      color: AdminColors.accent,
      backgroundColor: AdminColors.bgCard,
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SizedBox(height: 8),
          _buildKPIRow(),
          const SizedBox(height: 16),
          _buildDepositStatus(),
          const SizedBox(height: 16),
          if (revenueByNetwork.isNotEmpty) ...[
            const AdminSectionTitle(title: 'الإيرادات حسب الشبكة', icon: Icons.bar_chart),
            _buildRevenueByNetworkChart(),
            const SizedBox(height: 16),
          ],
          if (cardsByTier.isNotEmpty) ...[
            const AdminSectionTitle(title: 'الكروت حسب الفئة', icon: Icons.pie_chart),
            _buildCardsByTierChart(),
            const SizedBox(height: 16),
          ],
          const AdminSectionTitle(title: 'إيرادات آخر 7 أيام', icon: Icons.show_chart),
          _buildWeeklyRevenueChart(),
          const SizedBox(height: 16),
          if (topUsers.isNotEmpty) ...[
            const AdminSectionTitle(title: 'أعلى 5 مستخدمين رصيد', icon: Icons.emoji_events),
            _buildTopUsers(),
            const SizedBox(height: 16),
          ],
          _buildQuickStats(),
          const SizedBox(height: 16),
          if (recentActivity.isNotEmpty) ...[
            const AdminSectionTitle(title: 'آخر النشاطات', icon: Icons.history),
            _buildActivityTimeline(),
          ],
        ],
      ),
    );
  }

  Widget _buildKPIRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          _kpiCard('المستخدمين', '$totalUsers', Icons.people, AdminColors.info),
          const SizedBox(width: 10),
          _kpiCard('الكروت', '$totalCards', Icons.credit_card, AdminColors.accent),
          const SizedBox(width: 10),
          _kpiCard('الإيرادات', totalRevenue.toStringAsFixed(0), Icons.attach_money, AdminColors.success),
          const SizedBox(width: 10),
          _kpiCard('الودائع', totalDeposits.toStringAsFixed(0), Icons.account_balance, AdminColors.warning),
        ],
      ),
    );
  }

  Widget _kpiCard(String title, String value, IconData icon, Color color) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  color: AdminColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepositStatus() {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'حالة الودائع',
            style: TextStyle(
              color: AdminColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statusChip('معلقة', pendingDeposits, AdminColors.warning),
              const SizedBox(width: 12),
              _statusChip('مقبولة', approvedDeposits, AdminColors.success),
              const SizedBox(width: 12),
              _statusChip('مرفوضة', rejectedDeposits, AdminColors.danger),
              const SizedBox(width: 12),
              _statusChip('طلبات شبكات', pendingSubmissions, AdminColors.info),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansArabic',
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueByNetworkChart() {
    final entries = revenueByNetwork.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return AdminCard(
      child: SizedBox(
        height: (entries.length * 40.0 + 20).clamp(120, 300),
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) => Text(
                    value.toInt().toString(),
                    style: const TextStyle(color: AdminColors.textMuted, fontSize: 10),
                  ),
                ),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final idx = value.toInt();
                    if (idx < 0 || idx >= entries.length) return const SizedBox();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        entries[idx].key.length > 8
                            ? '${entries[idx].key.substring(0, 8)}...'
                            : entries[idx].key,
                        style: const TextStyle(
                          color: AdminColors.textSecondary,
                          fontSize: 9,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: false),
            barGroups: entries.asMap().entries.map((e) {
              return BarChartGroupData(
                x: e.key,
                barRods: [
                  BarChartRodData(
                    toY: e.value.value,
                    color: AdminColors.accent,
                    width: 20,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildCardsByTierChart() {
    final entries = cardsByTier.entries.toList();
    final colors = [
      AdminColors.accent,
      AdminColors.info,
      AdminColors.warning,
      AdminColors.danger,
      const Color(0xFFD8B4FE),
    ];

    return AdminCard(
      child: SizedBox(
        height: 200,
        child: Row(
          children: [
            Expanded(
              child: PieChart(
                PieChartData(
                  sections: entries.asMap().entries.map((e) {
                    return PieChartSectionData(
                      value: e.value.value.toDouble(),
                      title: '${e.value.key}\n${e.value.value}',
                      color: colors[e.key % colors.length],
                      radius: 60,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'NotoSansArabic',
                      ),
                    );
                  }).toList(),
                  sectionsSpace: 2,
                  centerSpaceRadius: 30,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyRevenueChart() {
    return AdminCard(
      child: SizedBox(
        height: 200,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (value) => FlLine(color: AdminColors.border, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) => Text(
                    value.toInt().toString(),
                    style: const TextStyle(color: AdminColors.textMuted, fontSize: 10),
                  ),
                ),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final days = ['سبت', 'أحد', 'اثن', 'ثلا', 'أرب', 'خمس', 'جمع'];
                    final idx = value.toInt();
                    if (idx < 0 || idx >= days.length) return const SizedBox();
                    return Text(
                      days[idx],
                      style: const TextStyle(
                        color: AdminColors.textSecondary,
                        fontSize: 10,
                        fontFamily: 'NotoSansArabic',
                      ),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: weeklyRevenue.asMap().entries.map((e) {
                  return FlSpot(e.key.toDouble(), e.value);
                }).toList(),
                isCurved: true,
                color: AdminColors.accent,
                barWidth: 3,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  color: AdminColors.accent.withValues(alpha: 0.1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopUsers() {
    return AdminCard(
      child: Column(
        children: topUsers.asMap().entries.map((entry) {
          final user = entry.value;
          final rank = entry.key + 1;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: rank == 1
                        ? AdminColors.warning
                        : rank == 2
                            ? AdminColors.textSecondary
                            : AdminColors.info.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '$rank',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AdminColors.accent.withValues(alpha: 0.2),
                  child: Text(
                    user.displayName.isNotEmpty ? user.displayName[0] : '?',
                    style: const TextStyle(color: AdminColors.accent, fontSize: 14),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName.isNotEmpty ? user.displayName : user.email,
                        style: const TextStyle(
                          color: AdminColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  user.balance.toStringAsFixed(0),
                  style: const TextStyle(
                    color: AdminColors.accentLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQuickStats() {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'إحصائيات سريعة',
            style: TextStyle(
              color: AdminColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const SizedBox(height: 12),
          _quickStatRow(Icons.wifi, 'الشبكات', '$totalNetworks'),
          _quickStatRow(Icons.credit_card, 'كروت متاحة', '$totalAvailable'),
          _quickStatRow(Icons.satellite_alt, 'عمولات غير مدفوعة', totalCommissions.toStringAsFixed(0)),
          _quickStatRow(Icons.people, 'إجمالي المستخدمين', '$totalUsers'),
        ],
      ),
    );
  }

  Widget _quickStatRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: AdminColors.accent, size: 18),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              color: AdminColors.textSecondary,
              fontSize: 13,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: AdminColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityTimeline() {
    return AdminCard(
      child: Column(
        children: recentActivity.map((item) {
          final typeColor = _creditTypeColor(item.type);
          final typeLabel = _creditTypeLabel(item.type);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: typeColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.description.isNotEmpty ? item.description : typeLabel,
                    style: const TextStyle(
                      color: AdminColors.textSecondary,
                      fontSize: 12,
                      fontFamily: 'NotoSansArabic',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${item.amount.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: item.amount >= 0 ? AdminColors.success : AdminColors.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _creditTypeColor(CreditType type) {
    switch (type) {
      case CreditType.deposit:
        return AdminColors.success;
      case CreditType.purchase:
        return AdminColors.warning;
      case CreditType.gift:
        return AdminColors.info;
      case CreditType.redeem:
      case CreditType.redeemShared:
        return const Color(0xFFD8B4FE);
      case CreditType.commission:
        return AdminColors.accent;
      case CreditType.refund:
        return AdminColors.danger;
      case CreditType.subscription:
        return AdminColors.warning;
      case CreditType.starlinkOrder:
        return const Color(0xFF60A5FA);
    }
  }

  String _creditTypeLabel(CreditType type) {
    switch (type) {
      case CreditType.deposit:
        return 'إيداع';
      case CreditType.purchase:
        return 'شراء';
      case CreditType.gift:
        return 'هدية';
      case CreditType.redeem:
        return 'استرداد';
      case CreditType.redeemShared:
        return 'استرداد مشترك';
      case CreditType.commission:
        return 'عمولة';
      case CreditType.refund:
        return 'استرجاع';
      case CreditType.subscription:
        return 'اشتراك';
      case CreditType.starlinkOrder:
        return 'طلب Starlink';
    }
  }
}
