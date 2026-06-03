import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Tier CRUD tab.
class TiersTab extends StatefulWidget {
  const TiersTab({super.key});

  @override
  State<TiersTab> createState() => _TiersTabState();
}

class _TiersTabState extends State<TiersTab> {
  List<TierItem> _tiers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTiers();
  }

  Future<void> _loadTiers() async {
    setState(() => _loading = true);
    try {
      final tiers = await DatabaseService.getList<TierItem>(
        'tiers',
        (map) => TierItem.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _tiers = tiers;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showTierDialog({TierItem? existing}) async {
    final isEdit = existing != null;
    final tierCtrl = TextEditingController(text: existing?.tier ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? existing.price.toString() : '');
    final dataCtrl = TextEditingController(text: existing?.data ?? '');
    final durationCtrl = TextEditingController(text: existing?.duration ?? '');
    final iconCtrl = TextEditingController(text: existing?.icon ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text(
          isEdit ? 'تعديل الفئة' : 'إضافة فئة',
          style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic'),
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminTextField(label: 'اسم الفئة *', controller: tierCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
                const SizedBox(height: 10),
                AdminTextField(label: 'السعر *', controller: priceCtrl, keyboardType: TextInputType.number, validator: (v) => double.tryParse(v ?? '') == null ? 'أدخل رقم صحيح' : null),
                const SizedBox(height: 10),
                AdminTextField(label: 'البيانات', controller: dataCtrl, hint: 'مثال: 10 GB'),
                const SizedBox(height: 10),
                AdminTextField(label: 'المدة', controller: durationCtrl, hint: 'مثال: 30 يوم'),
                const SizedBox(height: 10),
                AdminTextField(label: 'الأيقونة', controller: iconCtrl, hint: 'رمز تعبيري'),
              ],
            ),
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
              try {
                final data = {
                  'tier': tierCtrl.text,
                  'price': double.parse(priceCtrl.text),
                  'data': dataCtrl.text,
                  'duration': durationCtrl.text,
                  'icon': iconCtrl.text,
                };
                if (isEdit) {
                  await DatabaseService.update('tiers/${existing.id}', data);
                } else {
                  await DatabaseService.push('tiers', data);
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
            child: Text(isEdit ? 'حفظ' : 'إضافة'),
          ),
        ],
      ),
    );

    if (saved == true) _loadTiers();
    tierCtrl.dispose();
    priceCtrl.dispose();
    dataCtrl.dispose();
    durationCtrl.dispose();
    iconCtrl.dispose();
  }

  Future<void> _deleteTier(TierItem tier) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('حذف الفئة', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Text(
          'هل أنت متأكد من حذف "${tier.tier}"؟',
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
        await DatabaseService.delete('tiers/${tier.id}');
        _loadTiers();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الفئات...');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Text(
                '${_tiers.length} فئة',
                style: const TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontFamily: 'NotoSansArabic'),
              ),
              const Spacer(),
              AdminButton(label: 'إضافة فئة', icon: Icons.add, onPressed: () => _showTierDialog()),
            ],
          ),
        ),
        Expanded(
          child: _tiers.isEmpty
              ? const AdminEmptyState(icon: Icons.layers, message: 'لا توجد فئات')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _tiers.length,
                  itemBuilder: (context, index) {
                    final tier = _tiers[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AdminColors.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                tier.icon.isNotEmpty ? tier.icon : tier.tier[0],
                                style: const TextStyle(fontSize: 20),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tier.tier,
                                  style: const TextStyle(
                                    color: AdminColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'NotoSansArabic',
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      '${tier.price} | ${tier.data} | ${tier.duration}',
                                      style: const TextStyle(
                                        color: AdminColors.textMuted,
                                        fontSize: 12,
                                        fontFamily: 'NotoSansArabic',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, color: AdminColors.info, size: 20),
                            onPressed: () => _showTierDialog(existing: tier),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: AdminColors.danger, size: 20),
                            onPressed: () => _deleteTier(tier),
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
}
