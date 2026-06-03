import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// SIM card CRUD tab.
class SimsTab extends StatefulWidget {
  const SimsTab({super.key});

  @override
  State<SimsTab> createState() => _SimsTabState();
}

class _SimsTabState extends State<SimsTab> {
  List<SimCard> _sims = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSims();
  }

  Future<void> _loadSims() async {
    setState(() => _loading = true);
    try {
      final sims = await DatabaseService.getList<SimCard>(
        'simCards',
        (map) => SimCard.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _sims = sims;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showSimDialog({SimCard? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? existing.price.toString() : '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final imageCtrl = TextEditingController(text: existing?.imageUrl ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text(isEdit ? 'تعديل شريحة' : 'إضافة شريحة', style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminTextField(label: 'اسم الشريحة *', controller: nameCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
                const SizedBox(height: 10),
                AdminTextField(label: 'السعر *', controller: priceCtrl, keyboardType: TextInputType.number, validator: (v) => double.tryParse(v ?? '') == null ? 'رقم غير صحيح' : null),
                const SizedBox(height: 10),
                AdminTextField(label: 'الوصف', controller: descCtrl, maxLines: 3),
                const SizedBox(height: 10),
                AdminTextField(label: 'رابط الصورة', controller: imageCtrl),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final data = {
                  'name': nameCtrl.text,
                  'price': double.parse(priceCtrl.text),
                  'description': descCtrl.text,
                  'imageUrl': imageCtrl.text,
                  'isAvailable': existing?.isAvailable ?? true,
                };
                if (isEdit) {
                  await DatabaseService.update('simCards/${existing!.id}', data);
                } else {
                  await DatabaseService.push('simCards', data);
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.accent),
            child: Text(isEdit ? 'حفظ' : 'إضافة'),
          ),
        ],
      ),
    );

    if (saved == true) _loadSims();
    nameCtrl.dispose();
    priceCtrl.dispose();
    descCtrl.dispose();
    imageCtrl.dispose();
  }

  Future<void> _toggleAvailable(SimCard sim) async {
    try {
      await DatabaseService.update('simCards/${sim.id}', {'isAvailable': !sim.isAvailable});
      _loadSims();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل شرائح SIM...');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Text('${_sims.length} شريحة', style: const TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontFamily: 'NotoSansArabic')),
              const Spacer(),
              AdminButton(label: 'إضافة شريحة', icon: Icons.add, onPressed: () => _showSimDialog()),
            ],
          ),
        ),
        Expanded(
          child: _sims.isEmpty
              ? const AdminEmptyState(icon: Icons.sim_card, message: 'لا توجد شرائح SIM')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _sims.length,
                  itemBuilder: (context, index) {
                    final sim = _sims[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: (sim.isAvailable ? AdminColors.accent : AdminColors.danger).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.sim_card, color: sim.isAvailable ? AdminColors.accent : AdminColors.danger, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(sim.name, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                                Text(sim.description, style: const TextStyle(color: AdminColors.textMuted, fontSize: 12, fontFamily: 'NotoSansArabic'), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text('${sim.price}', style: const TextStyle(color: AdminColors.accentLight, fontSize: 13, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          Switch(
                            value: sim.isAvailable,
                            onChanged: (_) => _toggleAvailable(sim),
                            activeColor: AdminColors.accent,
                          ),
                          IconButton(icon: const Icon(Icons.edit, color: AdminColors.info, size: 20), onPressed: () => _showSimDialog(existing: sim)),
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
