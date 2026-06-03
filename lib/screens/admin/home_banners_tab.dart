import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Home banner CRUD tab.
class HomeBannersTab extends StatefulWidget {
  const HomeBannersTab({super.key});

  @override
  State<HomeBannersTab> createState() => _HomeBannersTabState();
}

class _HomeBannersTabState extends State<HomeBannersTab> {
  List<HomeBanner> _banners = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBanners();
  }

  Future<void> _loadBanners() async {
    setState(() => _loading = true);
    try {
      final banners = await DatabaseService.getList<HomeBanner>(
        'homeBanners',
        (map) => HomeBanner.fromMap(map),
      );
      banners.sort((a, b) => a.order.compareTo(b.order));
      if (mounted) {
        setState(() {
          _banners = banners;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showBannerDialog({HomeBanner? existing}) async {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final imageCtrl = TextEditingController(text: existing?.imageUrl ?? '');
    final linkCtrl = TextEditingController(text: existing?.link ?? '');
    final orderCtrl = TextEditingController(text: existing != null ? existing.order.toString() : '0');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text(isEdit ? 'تعديل بانر' : 'إضافة بانر', style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminTextField(label: 'العنوان *', controller: titleCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
                const SizedBox(height: 10),
                AdminTextField(label: 'الوصف', controller: descCtrl, maxLines: 2),
                const SizedBox(height: 10),
                AdminTextField(label: 'رابط الصورة', controller: imageCtrl),
                const SizedBox(height: 10),
                AdminTextField(label: 'الرابط', controller: linkCtrl, hint: 'رابط عند الضغط'),
                const SizedBox(height: 10),
                AdminTextField(label: 'الترتيب', controller: orderCtrl, keyboardType: TextInputType.number),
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
                  'link': linkCtrl.text,
                  'order': int.tryParse(orderCtrl.text) ?? 0,
                  'isActive': existing?.isActive ?? true,
                };
                if (isEdit) {
                  await DatabaseService.update('homeBanners/${existing!.id}', data);
                } else {
                  await DatabaseService.push('homeBanners', data);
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

    if (saved == true) _loadBanners();
    titleCtrl.dispose();
    descCtrl.dispose();
    imageCtrl.dispose();
    linkCtrl.dispose();
    orderCtrl.dispose();
  }

  Future<void> _toggleActive(HomeBanner banner) async {
    try {
      await DatabaseService.update('homeBanners/${banner.id}', {'isActive': !banner.isActive});
      _loadBanners();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
      }
    }
  }

  Future<void> _reorderBanner(HomeBanner banner, int newOrder) async {
    try {
      await DatabaseService.update('homeBanners/${banner.id}', {'order': newOrder});
      _loadBanners();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل البانرات...');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Text('${_banners.length} بانر', style: const TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontFamily: 'NotoSansArabic')),
              const Spacer(),
              AdminButton(label: 'إضافة بانر', icon: Icons.add, onPressed: () => _showBannerDialog()),
            ],
          ),
        ),
        Expanded(
          child: _banners.isEmpty
              ? const AdminEmptyState(icon: Icons.view_carousel, message: 'لا توجد بانرات')
              : ReorderableListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _banners.length,
                  onReorder: (oldIndex, newIndex) {
                    if (oldIndex < newIndex) newIndex--;
                    final banner = _banners[oldIndex];
                    _reorderBanner(banner, newIndex);
                  },
                  proxyDecorator: (child, index, animation) => Material(
                    color: Colors.transparent,
                    child: child,
                  ),
                  itemBuilder: (context, index) {
                    final banner = _banners[index];
                    return AdminCard(
                      key: ValueKey(banner.id),
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Row(
                        children: [
                          // Drag handle
                          ReorderableDragStartListener(
                            index: index,
                            child: const Icon(Icons.drag_handle, color: AdminColors.textMuted, size: 24),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 56,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AdminColors.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                              image: banner.imageUrl.isNotEmpty
                                  ? DecorationImage(image: NetworkImage(banner.imageUrl), fit: BoxFit.cover)
                                  : null,
                            ),
                            child: banner.imageUrl.isEmpty
                                ? const Icon(Icons.view_carousel, color: AdminColors.accent, size: 20)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(banner.title, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AdminColors.info.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text('#${banner.order}', style: const TextStyle(color: AdminColors.info, fontSize: 10, fontWeight: FontWeight.w700)),
                                    ),
                                  ],
                                ),
                                if (banner.description.isNotEmpty)
                                  Text(banner.description, style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'NotoSansArabic'), maxLines: 1, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                          Switch(
                            value: banner.isActive,
                            onChanged: (_) => _toggleActive(banner),
                            activeColor: AdminColors.accent,
                          ),
                          IconButton(icon: const Icon(Icons.edit, color: AdminColors.info, size: 20), onPressed: () => _showBannerDialog(existing: banner)),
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
