import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Commission management tab.
class CommissionsTab extends StatefulWidget {
  const CommissionsTab({super.key});

  @override
  State<CommissionsTab> createState() => _CommissionsTabState();
}

class _CommissionsTabState extends State<CommissionsTab> {
  List<CommissionEntry> _entries = [];
  List<CommissionSetting> _settings = [];
  List<NetworkItem> _networks = [];
  bool _loading = true;
  String _filterNetwork = 'all';
  String _filterMonth = 'all';
  String _filterPaid = 'all'; // all, paid, unpaid

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final entries = await DatabaseService.getList<CommissionEntry>(
        'commissionEntries',
        (map) => CommissionEntry.fromMap(map),
      );
      final settings = await DatabaseService.getList<CommissionSetting>(
        'commissionSettings',
        (map) => CommissionSetting.fromMap(map),
      );
      final networks = await DatabaseService.getList<NetworkItem>(
        'networks',
        (map) => NetworkItem.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _entries = entries;
          _settings = settings;
          _networks = networks;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<CommissionEntry> get _filteredEntries {
    return _entries.where((e) {
      if (_filterNetwork != 'all' && e.networkId != _filterNetwork) return false;
      if (_filterMonth != 'all' && e.month != _filterMonth) return false;
      if (_filterPaid == 'paid' && !e.isPaid) return false;
      if (_filterPaid == 'unpaid' && e.isPaid) return false;
      return true;
    }).toList();
  }

  Set<String> get _months {
    return _entries.map((e) => e.month).where((m) => m.isNotEmpty).toSet();
  }

  Future<void> _markAsPaid(CommissionEntry entry) async {
    try {
      await DatabaseService.update('commissionEntries/${entry.id}', {
        'isPaid': true,
      });
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تعليم كمدفوع'), backgroundColor: AdminColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
        );
      }
    }
  }

  Future<void> _markAllAsPaid() async {
    final unpaid = _filteredEntries.where((e) => !e.isPaid).toList();
    if (unpaid.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('تعليم الكل كمدفوع', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Text('تعليم ${unpaid.length} عمولة كمدفوعة؟', style: const TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.accent),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      for (final entry in unpaid) {
        await DatabaseService.update('commissionEntries/${entry.id}', {'isPaid': true});
      }
      _loadData();
    }
  }

  Future<void> _showCommissionSettings() async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('إعدادات العمولات', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: SizedBox(
          width: double.maxFinite,
          child: _settings.isEmpty
              ? const AdminEmptyState(icon: Icons.percent, message: 'لا توجد إعدادات')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _settings.length,
                  itemBuilder: (context, index) {
                    final s = _settings[index];
                    return AdminCard(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.networkName, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                          Text('المدير: ${s.managerName}', style: const TextStyle(color: AdminColors.textSecondary, fontSize: 12, fontFamily: 'NotoSansArabic')),
                          Text('النسبة الافتراضية: ${s.defaultRate}%', style: const TextStyle(color: AdminColors.accentLight, fontSize: 13, fontWeight: FontWeight.w700)),
                          if (s.provinceRates.isNotEmpty)
                            Text('نسب المحافظات: ${s.provinceRates.entries.map((e) => '${e.key}: ${e.value}%').join(', ')}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'NotoSansArabic')),
                          if (s.tierRates.isNotEmpty)
                            Text('نسب الفئات: ${s.tierRates.entries.map((e) => '${e.key}: ${e.value}%').join(', ')}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'NotoSansArabic')),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: AdminButton(
                              label: 'تعديل النسبة',
                              icon: Icons.edit,
                              onPressed: () => _editCommissionRate(s),
                              outline: true,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق', style: TextStyle(color: AdminColors.textMuted))),
        ],
      ),
    );
  }

  Future<void> _editCommissionRate(CommissionSetting setting) async {
    final rateCtrl = TextEditingController(text: setting.defaultRate.toString());
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text('تعديل نسبة ${setting.networkName}', style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: AdminTextField(
          label: 'النسبة الافتراضية %',
          controller: rateCtrl,
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
          ElevatedButton(
            onPressed: () async {
              final rate = double.tryParse(rateCtrl.text) ?? 0;
              try {
                await DatabaseService.update('commissionSettings/${setting.id}', {
                  'defaultRate': rate,
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
                _loadData();
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.accent),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    rateCtrl.dispose();
    if (confirmed == true) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل العمولات...');

    final filtered = _filteredEntries;
    final totalUnpaid = _entries.where((e) => !e.isPaid).fold<double>(0, (sum, e) => sum + e.commissionAmount);
    final totalPaid = _entries.where((e) => e.isPaid).fold<double>(0, (sum, e) => sum + e.commissionAmount);

    return Column(
      children: [
        // Summary cards
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              _summaryChip('غير مدفوعة', totalUnpaid.toStringAsFixed(0), AdminColors.warning),
              const SizedBox(width: 8),
              _summaryChip('مدفوعة', totalPaid.toStringAsFixed(0), AdminColors.success),
              const Spacer(),
              AdminButton(label: 'الإعدادات', icon: Icons.settings, outline: true, onPressed: _showCommissionSettings),
            ],
          ),
        ),
        // Filters
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: _filterDropdown('الشبكة', _filterNetwork, {
                  'all': 'الكل',
                  ...Map.fromEntries(_networks.map((n) => MapEntry(n.id, n.name))),
                }, (v) => setState(() => _filterNetwork = v!)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _filterDropdown('الشهر', _filterMonth, {
                  'all': 'الكل',
                  ...Map.fromEntries(_months.map((m) => MapEntry(m, m))),
                }, (v) => setState(() => _filterMonth = v!)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _filterDropdown('الحالة', _filterPaid, {
                  'all': 'الكل',
                  'unpaid': 'غير مدفوعة',
                  'paid': 'مدفوعة',
                }, (v) => setState(() => _filterPaid = v!)),
              ),
            ],
          ),
        ),
        if (filtered.any((e) => !e.isPaid))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AdminButton(label: 'تعليم الكل كمدفوع', icon: Icons.check_circle, onPressed: _markAllAsPaid),
            ),
          ),
        const SizedBox(height: 4),
        Expanded(
          child: filtered.isEmpty
              ? const AdminEmptyState(icon: Icons.percent, message: 'لا توجد عمولات')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    return AdminCard(
                      borderColor: entry.isPaid ? AdminColors.success.withValues(alpha: 0.2) : AdminColors.warning.withValues(alpha: 0.2),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: (entry.isPaid ? AdminColors.success : AdminColors.warning).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              entry.isPaid ? Icons.check_circle : Icons.pending,
                              color: entry.isPaid ? AdminColors.success : AdminColors.warning,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(entry.networkName, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                                Text('${entry.managerName} | ${entry.cardTier}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'NotoSansArabic')),
                                Text('الشهر: ${entry.month}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 10, fontFamily: 'NotoSansArabic')),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(entry.commissionAmount.toStringAsFixed(0), style: TextStyle(color: entry.isPaid ? AdminColors.success : AdminColors.warning, fontSize: 15, fontWeight: FontWeight.w800)),
                              Text('${entry.commissionRate}%', style: const TextStyle(color: AdminColors.textMuted, fontSize: 10)),
                              if (!entry.isPaid)
                                TextButton(
                                  onPressed: () => _markAsPaid(entry),
                                  child: const Text('مدفوع', style: TextStyle(color: AdminColors.accent, fontSize: 10, fontFamily: 'NotoSansArabic')),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _summaryChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w800)),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600, fontFamily: 'NotoSansArabic')),
        ],
      ),
    );
  }

  Widget _filterDropdown(String hint, String value, Map<String, String> items, ValueChanged<String?> onChanged) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AdminColors.bgInput,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(hint, style: const TextStyle(color: AdminColors.textMuted, fontSize: 10)),
          dropdownColor: AdminColors.bgCard,
          style: const TextStyle(color: AdminColors.textPrimary, fontSize: 10),
          items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
