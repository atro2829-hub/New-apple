import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Network CRUD tab.
class NetworksTab extends StatefulWidget {
  const NetworksTab({super.key});

  @override
  State<NetworksTab> createState() => _NetworksTabState();
}

class _NetworksTabState extends State<NetworksTab> {
  List<NetworkItem> _networks = [];
  List<AppUser> _managers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final networks = await DatabaseService.getList<NetworkItem>(
        'networks',
        (map) => NetworkItem.fromMap(map),
      );
      final users = await DatabaseService.getList<AppUser>(
        'users',
        (map) => AppUser.fromMap(map),
      );
      final managers = users.where((u) => u.role == UserRole.networkManager).toList();
      if (mounted) {
        setState(() {
          _networks = networks;
          _managers = managers;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showAddNetworkDialog({NetworkItem? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final colorCtrl = TextEditingController(text: existing?.color ?? '#1B7A3D');
    final emojiCtrl = TextEditingController(text: existing?.emoji ?? '📶');
    final provinceCtrl = TextEditingController(text: existing?.provinceName ?? '');
    final districtCtrl = TextEditingController(text: existing?.district ?? '');
    final locationCtrl = TextEditingController(text: existing?.exactLocation ?? '');
    final typeCtrl = TextEditingController(text: existing?.networkType ?? '');
    final coverageCtrl = TextEditingController(text: existing?.coverage ?? '');
    final speedCtrl = TextEditingController(text: existing?.speed ?? '');
    String? selectedOwnerId = existing?.ownerId;

    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInnerState) => AlertDialog(
          backgroundColor: AdminColors.bgCard,
          title: Text(
            isEdit ? 'تعديل شبكة' : 'إضافة شبكة',
            style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic'),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AdminTextField(label: 'اسم الشبكة *', controller: nameCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: AdminTextField(label: 'اللون', controller: colorCtrl)),
                      const SizedBox(width: 8),
                      Expanded(child: AdminTextField(label: 'الرمز', controller: emojiCtrl)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AdminTextField(label: 'المحافظة', controller: provinceCtrl),
                  const SizedBox(height: 10),
                  AdminTextField(label: 'المديرية', controller: districtCtrl),
                  const SizedBox(height: 10),
                  AdminTextField(label: 'الموقع الدقيق', controller: locationCtrl),
                  const SizedBox(height: 10),
                  AdminTextField(label: 'نوع الشبكة', controller: typeCtrl),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: AdminTextField(label: 'التغطية', controller: coverageCtrl)),
                      const SizedBox(width: 8),
                      Expanded(child: AdminTextField(label: 'السرعة', controller: speedCtrl)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Owner/manager selector
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'مالك الشبكة',
                      style: TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600, fontFamily: 'NotoSansArabic'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AdminColors.bgInput,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedOwnerId,
                        isExpanded: true,
                        hint: const Text('اختر مالك', style: TextStyle(color: AdminColors.textMuted, fontSize: 13)),
                        dropdownColor: AdminColors.bgCard,
                        items: _managers.map((m) => DropdownMenuItem(
                          value: m.uid,
                          child: Text(m.displayName, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 13)),
                        )).toList(),
                        onChanged: (v) => setInnerState(() => selectedOwnerId = v),
                      ),
                    ),
                  ),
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
                final owner = _managers.firstWhere((m) => m.uid == selectedOwnerId, orElse: () => AppUser(uid: '', email: ''));
                final data = {
                  'name': nameCtrl.text,
                  'color': colorCtrl.text,
                  'emoji': emojiCtrl.text,
                  'provinceName': provinceCtrl.text,
                  'district': districtCtrl.text,
                  'exactLocation': locationCtrl.text,
                  'networkType': typeCtrl.text,
                  'coverage': coverageCtrl.text,
                  'speed': speedCtrl.text,
                  'ownerId': selectedOwnerId ?? '',
                  'ownerName': owner.displayName,
                  'ownerPhone': owner.phone,
                };
                try {
                  if (isEdit) {
                    await DatabaseService.update('networks/${existing.id}', data);
                  } else {
                    await DatabaseService.push('networks', {
                      ...data,
                      'id': '',
                      'bgColor': '#FFFFFF',
                      'imageBase64': '',
                      'connectionIP': '',
                      'provinceId': '',
                      'location': '',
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
              child: Text(isEdit ? 'حفظ' : 'إضافة'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) _loadData();
    nameCtrl.dispose();
    colorCtrl.dispose();
    emojiCtrl.dispose();
    provinceCtrl.dispose();
    districtCtrl.dispose();
    locationCtrl.dispose();
    typeCtrl.dispose();
    coverageCtrl.dispose();
    speedCtrl.dispose();
  }

  Future<void> _deleteNetwork(NetworkItem network) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('حذف الشبكة', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Text(
          'هل أنت متأكد من حذف "${network.name}"؟',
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
        await DatabaseService.delete('networks/${network.id}');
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

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الشبكات...');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Text(
                '${_networks.length} شبكة',
                style: const TextStyle(
                  color: AdminColors.textSecondary,
                  fontSize: 13,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              AdminButton(
                label: 'إضافة شبكة',
                icon: Icons.add,
                onPressed: () => _showAddNetworkDialog(),
              ),
            ],
          ),
        ),
        Expanded(
          child: _networks.isEmpty
              ? const AdminEmptyState(icon: Icons.wifi, message: 'لا توجد شبكات')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _networks.length,
                  itemBuilder: (context, index) {
                    final net = _networks[index];
                    Color netColor;
                    try {
                      netColor = _parseColor(net.color);
                    } catch (_) {
                      netColor = AdminColors.accent;
                    }
                    return AdminCard(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: netColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(net.emoji, style: const TextStyle(fontSize: 22)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  net.name,
                                  style: const TextStyle(
                                    color: AdminColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'NotoSansArabic',
                                  ),
                                ),
                                if (net.provinceName.isNotEmpty || net.district.isNotEmpty)
                                  Text(
                                    '${net.provinceName} - ${net.district}',
                                    style: const TextStyle(
                                      color: AdminColors.textMuted,
                                      fontSize: 11,
                                      fontFamily: 'NotoSansArabic',
                                    ),
                                  ),
                                if (net.ownerName.isNotEmpty)
                                  Text(
                                    'المالك: ${net.ownerName}',
                                    style: const TextStyle(
                                      color: AdminColors.textSecondary,
                                      fontSize: 11,
                                      fontFamily: 'NotoSansArabic',
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, color: AdminColors.info, size: 20),
                            onPressed: () => _showAddNetworkDialog(existing: net),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: AdminColors.danger, size: 20),
                            onPressed: () => _deleteNetwork(net),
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

  Color _parseColor(String hex) {
    final code = hex.replaceAll('#', '');
    return Color(int.parse('FF$code', radix: 16));
  }
}
