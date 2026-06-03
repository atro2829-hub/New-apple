import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Advertisement CRUD tab.
class AdsTab extends StatefulWidget {
  const AdsTab({super.key});

  @override
  State<AdsTab> createState() => _AdsTabState();
}

class _AdsTabState extends State<AdsTab> {
  List<Advertisement> _ads = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAds();
  }

  Future<void> _loadAds() async {
    setState(() => _loading = true);
    try {
      final ads = await DatabaseService.getList<Advertisement>(
        'advertisements',
        (map) => Advertisement.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _ads = ads;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showAdDialog({Advertisement? existing}) async {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final imageCtrl = TextEditingController(text: existing?.imageUrl ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text(isEdit ? 'تعديل إعلان' : 'إضافة إعلان', style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminTextField(label: 'العنوان *', controller: titleCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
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
                  'title': titleCtrl.text,
                  'description': descCtrl.text,
                  'imageUrl': imageCtrl.text,
                  'isActive': existing?.isActive ?? true,
                };
                if (isEdit) {
                  await DatabaseService.update('advertisements/${existing!.id}', data);
                } else {
                  await DatabaseService.push('advertisements', data);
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

    if (saved == true) _loadAds();
    titleCtrl.dispose();
    descCtrl.dispose();
    imageCtrl.dispose();
  }

  Future<void> _toggleActive(Advertisement ad) async {
    try {
      await DatabaseService.update('advertisements/${ad.id}', {'isActive': !ad.isActive});
      _loadAds();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الإعلانات...');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Text('${_ads.length} إعلان', style: const TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontFamily: 'NotoSansArabic')),
              const Spacer(),
              AdminButton(label: 'إضافة إعلان', icon: Icons.add, onPressed: () => _showAdDialog()),
            ],
          ),
        ),
        Expanded(
          child: _ads.isEmpty
              ? const AdminEmptyState(icon: Icons.campaign, message: 'لا توجد إعلانات')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _ads.length,
                  itemBuilder: (context, index) {
                    final ad = _ads[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AdminColors.warning.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              image: ad.imageUrl.isNotEmpty
                                  ? DecorationImage(image: NetworkImage(ad.imageUrl), fit: BoxFit.cover)
                                  : null,
                            ),
                            child: ad.imageUrl.isEmpty
                                ? const Icon(Icons.campaign, color: AdminColors.warning, size: 28)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ad.title, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                                if (ad.description.isNotEmpty)
                                  Text(ad.description, style: const TextStyle(color: AdminColors.textMuted, fontSize: 12, fontFamily: 'NotoSansArabic'), maxLines: 2, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                          Switch(
                            value: ad.isActive,
                            onChanged: (_) => _toggleActive(ad),
                            activeColor: AdminColors.accent,
                          ),
                          IconButton(icon: const Icon(Icons.edit, color: AdminColors.info, size: 20), onPressed: () => _showAdDialog(existing: ad)),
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
