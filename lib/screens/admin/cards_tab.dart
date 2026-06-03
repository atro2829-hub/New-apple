import 'dart:math';
import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Card management tab.
class CardsTab extends StatefulWidget {
  const CardsTab({super.key});

  @override
  State<CardsTab> createState() => _CardsTabState();
}

class _CardsTabState extends State<CardsTab> {
  List<CardItem> _cards = [];
  List<NetworkItem> _networks = [];
  List<TierItem> _tiers = [];
  bool _loading = true;
  String _filterNetwork = 'all';
  String _filterTier = 'all';
  String _filterStatus = 'all'; // all, available, used

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final cards = await DatabaseService.getList<CardItem>(
        'cards',
        (map) => CardItem.fromMap(map),
      );
      final networks = await DatabaseService.getList<NetworkItem>(
        'networks',
        (map) => NetworkItem.fromMap(map),
      );
      final tiers = await DatabaseService.getList<TierItem>(
        'tiers',
        (map) => TierItem.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _cards = cards;
          _networks = networks;
          _tiers = tiers;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<CardItem> get _filteredCards {
    return _cards.where((c) {
      if (_filterNetwork != 'all' && c.network != _filterNetwork) return false;
      if (_filterTier != 'all' && c.tier != _filterTier) return false;
      if (_filterStatus == 'available' && c.isUsed) return false;
      if (_filterStatus == 'used' && !c.isUsed) return false;
      return true;
    }).toList();
  }

  Future<void> _showGenerateDialog() async {
    String? selectedNetwork;
    String? selectedTier;
    final qtyCtrl = TextEditingController(text: '10');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInnerState) => AlertDialog(
          backgroundColor: AdminColors.bgCard,
          title: const Text('توليد كروت', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Network selector
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AdminColors.bgInput,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedNetwork,
                      isExpanded: true,
                      hint: const Text('اختر الشبكة *', style: TextStyle(color: AdminColors.textMuted)),
                      dropdownColor: AdminColors.bgCard,
                      items: _networks.map((n) => DropdownMenuItem(
                        value: n.id,
                        child: Text('${n.emoji} ${n.name}', style: const TextStyle(color: AdminColors.textPrimary)),
                      )).toList(),
                      onChanged: (v) => setInnerState(() => selectedNetwork = v),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Tier selector
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AdminColors.bgInput,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedTier,
                      isExpanded: true,
                      hint: const Text('اختر الفئة *', style: TextStyle(color: AdminColors.textMuted)),
                      dropdownColor: AdminColors.bgCard,
                      items: _tiers.map((t) => DropdownMenuItem(
                        value: t.id,
                        child: Text('${t.tier} - ${t.price}', style: const TextStyle(color: AdminColors.textPrimary)),
                      )).toList(),
                      onChanged: (v) => setInnerState(() => selectedTier = v),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AdminTextField(
                  label: 'الكمية',
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final val = int.tryParse(v ?? '');
                    if (val == null || val <= 0 || val > 500) return 'أدخل رقم 1-500';
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                if (selectedNetwork == null || selectedTier == null) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('اختر الشبكة والفئة'), backgroundColor: AdminColors.warning),
                  );
                  return;
                }
                final qty = int.parse(qtyCtrl.text);
                final tier = _tiers.firstWhere((t) => t.id == selectedTier);
                final network = _networks.firstWhere((n) => n.id == selectedNetwork);

                try {
                  for (int i = 0; i < qty; i++) {
                    final code = _generateCode();
                    await DatabaseService.push('cards', {
                      'code': code,
                      'price': tier.price,
                      'data': tier.data,
                      'duration': tier.duration,
                      'isUsed': false,
                      'usedBy': '',
                      'tier': selectedTier,
                      'network': selectedNetwork,
                      'networkName': network.name,
                      'tierName': tier.tier,
                    });
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AdminColors.accent),
              child: const Text('توليد'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) _loadData();
    qtyCtrl.dispose();
  }

  String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rnd = Random();
    return List.generate(12, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Future<void> _deleteCard(CardItem card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('حذف الكرت', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Text(
          'هل أنت متأكد من حذف الكرت "${card.code}"؟',
          style: const TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.danger),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await DatabaseService.delete('cards/${card.id}');
        _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
          );
        }
      }
    }
  }

  String _networkName(String networkId) {
    final net = _networks.where((n) => n.id == networkId).firstOrNull;
    return net?.name ?? networkId;
  }

  String _tierName(String tierId) {
    final tier = _tiers.where((t) => t.id == tierId).firstOrNull;
    return tier?.tier ?? tierId;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الكروت...');

    final filtered = _filteredCards;
    final available = _cards.where((c) => !c.isUsed).length;
    final used = _cards.where((c) => c.isUsed).length;

    return Column(
      children: [
        // Stats row
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              _statChip('الكل', '${_cards.length}', AdminColors.accent),
              const SizedBox(width: 8),
              _statChip('متاحة', '$available', AdminColors.success),
              const SizedBox(width: 8),
              _statChip('مستخدمة', '$used', AdminColors.warning),
              const Spacer(),
              AdminButton(label: 'توليد', icon: Icons.add, onPressed: _showGenerateDialog),
            ],
          ),
        ),
        // Filters
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _filterDropdown('الشبكة', _filterNetwork, {'all': 'الكل', ...Map.fromEntries(_networks.map((n) => MapEntry(n.id, n.name)))}, (v) => setState(() => _filterNetwork = v!)),
              const SizedBox(width: 8),
              _filterDropdown('الفئة', _filterTier, {'all': 'الكل', ...Map.fromEntries(_tiers.map((t) => MapEntry(t.id, t.tier)))}, (v) => setState(() => _filterTier = v!)),
              const SizedBox(width: 8),
              _filterDropdown('الحالة', _filterStatus, {'all': 'الكل', 'available': 'متاحة', 'used': 'مستخدمة'}, (v) => setState(() => _filterStatus = v!)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? const AdminEmptyState(icon: Icons.credit_card, message: 'لا توجد كروت')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final card = filtered[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: (card.isUsed ? AdminColors.danger : AdminColors.success).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              card.isUsed ? Icons.check_circle : Icons.credit_card,
                              color: card.isUsed ? AdminColors.danger : AdminColors.success,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  card.code,
                                  style: const TextStyle(
                                    color: AdminColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      '${card.price} | ${_networkName(card.network)} | ${_tierName(card.tier)}',
                                      style: const TextStyle(
                                        color: AdminColors.textMuted,
                                        fontSize: 11,
                                        fontFamily: 'NotoSansArabic',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          AdminStatusBadge(
                            label: card.isUsed ? 'مستخدم' : 'متاح',
                            color: card.isUsed ? AdminColors.danger : AdminColors.success,
                          ),
                          if (!card.isUsed)
                            IconButton(
                              icon: const Icon(Icons.delete, color: AdminColors.danger, size: 18),
                              onPressed: () => _deleteCard(card),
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

  Widget _statChip(String label, String value, Color color) {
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
    return Expanded(
      child: Container(
        height: 40,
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
            hint: Text(hint, style: const TextStyle(color: AdminColors.textMuted, fontSize: 11)),
            dropdownColor: AdminColors.bgCard,
            style: const TextStyle(color: AdminColors.textPrimary, fontSize: 11),
            items: items.entries.map((e) => DropdownMenuItem(
              value: e.key,
              child: Text(e.value, overflow: TextOverflow.ellipsis),
            )).toList(),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
