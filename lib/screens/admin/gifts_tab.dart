import 'dart:math';
import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Gift code management tab.
class GiftsTab extends StatefulWidget {
  const GiftsTab({super.key});

  @override
  State<GiftsTab> createState() => _GiftsTabState();
}

class _GiftsTabState extends State<GiftsTab> {
  List<RedeemCode> _codes = [];
  List<SharedRedeemCode> _sharedCodes = [];
  bool _loading = true;
  String _filter = 'all'; // all, single, shared

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final codes = await DatabaseService.getList<RedeemCode>(
        'redeemCodes',
        (map) => RedeemCode.fromMap(map),
      );
      final shared = await DatabaseService.getList<SharedRedeemCode>(
        'sharedRedeemCodes',
        (map) => SharedRedeemCode.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _codes = codes;
          _sharedCodes = shared;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rnd = Random();
    return List.generate(10, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Future<void> _generateSingleCode() async {
    final amountCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('توليد كود هدية', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminTextField(
              label: 'المبلغ *',
              controller: amountCtrl,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text);
              if (amount == null || amount <= 0) return;
              try {
                final code = _generateCode();
                await DatabaseService.push('redeemCodes', {
                  'code': code,
                  'amount': amount,
                  'isUsed': false,
                  'usedBy': '',
                  'usedByName': '',
                  'createdBy': 'admin',
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.accent),
            child: const Text('توليد'),
          ),
        ],
      ),
    );
    if (confirmed == true) _loadData();
    amountCtrl.dispose();
  }

  Future<void> _generateSharedCode() async {
    final amountCtrl = TextEditingController();
    final maxRedCtrl = TextEditingController(text: '10');
    final descCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('توليد كود مشترك', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminTextField(label: 'المبلغ *', controller: amountCtrl, keyboardType: TextInputType.number),
            const SizedBox(height: 10),
            AdminTextField(label: 'الحد الأقصى للاستخدام', controller: maxRedCtrl, keyboardType: TextInputType.number),
            const SizedBox(height: 10),
            AdminTextField(label: 'الوصف', controller: descCtrl),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text);
              final maxRed = int.tryParse(maxRedCtrl.text) ?? 10;
              if (amount == null || amount <= 0) return;
              try {
                final code = _generateCode();
                await DatabaseService.push('sharedRedeemCodes', {
                  'code': code,
                  'amount': amount,
                  'maxRedemptions': maxRed,
                  'currentRedemptions': 0,
                  'description': descCtrl.text,
                  'isActive': true,
                  'createdBy': 'admin',
                  'redeemedBy': {},
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.accent),
            child: const Text('توليد'),
          ),
        ],
      ),
    );
    if (confirmed == true) _loadData();
    amountCtrl.dispose();
    maxRedCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل أكواد الهدايا...');

    return Column(
      children: [
        // Action buttons
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Text('${_codes.length + _sharedCodes.length} كود', style: const TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontFamily: 'NotoSansArabic')),
              const Spacer(),
              AdminButton(label: 'كود مشترك', icon: Icons.group, onPressed: _generateSharedCode, outline: true),
              const SizedBox(width: 8),
              AdminButton(label: 'كود فردي', icon: Icons.person, onPressed: _generateSingleCode),
            ],
          ),
        ),
        // Filter
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _filterChip('الكل', 'all'),
              const SizedBox(width: 8),
              _filterChip('فردي', 'single'),
              const SizedBox(width: 8),
              _filterChip('مشترك', 'shared'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _buildList(),
        ),
      ],
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AdminColors.accent : AdminColors.bgCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? AdminColors.accent : AdminColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AdminColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ),
    );
  }

  Widget _buildList() {
    final items = <Widget>[];

    if (_filter == 'all' || _filter == 'single') {
      for (final code in _codes) {
        items.add(AdminCard(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (code.isUsed ? AdminColors.danger : AdminColors.success).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.card_giftcard, color: code.isUsed ? AdminColors.danger : AdminColors.success, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(code.code, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
                    Text('المبلغ: ${code.amount}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'NotoSansArabic')),
                  ],
                ),
              ),
              AdminStatusBadge(
                label: code.isUsed ? 'مستخدم' : 'متاح',
                color: code.isUsed ? AdminColors.danger : AdminColors.success,
              ),
            ],
          ),
        ));
      }
    }

    if (_filter == 'all' || _filter == 'shared') {
      for (final code in _sharedCodes) {
        items.add(AdminCard(
          borderColor: AdminColors.info.withValues(alpha: 0.3),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (code.canRedeem ? AdminColors.info : AdminColors.danger).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.group, color: code.canRedeem ? AdminColors.info : AdminColors.danger, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(code.code, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
                    Text('المبلغ: ${code.amount} | ${code.currentRedemptions}/${code.maxRedemptions}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'NotoSansArabic')),
                    if (code.description.isNotEmpty)
                      Text(code.description, style: const TextStyle(color: AdminColors.textMuted, fontSize: 10, fontFamily: 'NotoSansArabic'), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              AdminStatusBadge(
                label: code.canRedeem ? 'مشترك' : 'منتهي',
                color: code.canRedeem ? AdminColors.info : AdminColors.danger,
              ),
            ],
          ),
        ));
      }
    }

    if (items.isEmpty) {
      return const AdminEmptyState(icon: Icons.card_giftcard, message: 'لا توجد أكواد هدايا');
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: items,
    );
  }
}
