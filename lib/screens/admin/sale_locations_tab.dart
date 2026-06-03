import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Sale location CRUD tab.
class SaleLocationsTab extends StatefulWidget {
  const SaleLocationsTab({super.key});

  @override
  State<SaleLocationsTab> createState() => _SaleLocationsTabState();
}

class _SaleLocationsTabState extends State<SaleLocationsTab> {
  List<CardSaleLocation> _locations = [];
  List<NetworkItem> _networks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final locations = await DatabaseService.getList<CardSaleLocation>(
        'cardSaleLocations',
        (map) => CardSaleLocation.fromMap(map),
      );
      final networks = await DatabaseService.getList<NetworkItem>(
        'networks',
        (map) => NetworkItem.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _locations = locations;
          _networks = networks;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showLocationDialog({CardSaleLocation? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final provinceCtrl = TextEditingController(text: existing?.provinceName ?? '');
    final districtCtrl = TextEditingController(text: existing?.district ?? '');
    final exactCtrl = TextEditingController(text: existing?.exactLocation ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    String? selectedNetworkId = existing?.networkId;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInnerState) => AlertDialog(
          backgroundColor: AdminColors.bgCard,
          title: Text(isEdit ? 'تعديل موقع' : 'إضافة موقع', style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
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
                        value: selectedNetworkId,
                        isExpanded: true,
                        hint: const Text('اختر الشبكة *', style: TextStyle(color: AdminColors.textMuted)),
                        dropdownColor: AdminColors.bgCard,
                        items: _networks.map((n) => DropdownMenuItem(
                          value: n.id,
                          child: Text('${n.emoji} ${n.name}', style: const TextStyle(color: AdminColors.textPrimary)),
                        )).toList(),
                        onChanged: (v) => setInnerState(() => selectedNetworkId = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AdminTextField(label: 'اسم الموقع *', controller: nameCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
                  const SizedBox(height: 10),
                  AdminTextField(label: 'المحافظة', controller: provinceCtrl),
                  const SizedBox(height: 10),
                  AdminTextField(label: 'المديرية', controller: districtCtrl),
                  const SizedBox(height: 10),
                  AdminTextField(label: 'الموقع الدقيق', controller: exactCtrl),
                  const SizedBox(height: 10),
                  AdminTextField(label: 'الهاتف', controller: phoneCtrl, keyboardType: TextInputType.phone),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                if (selectedNetworkId == null) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('اختر الشبكة'), backgroundColor: AdminColors.warning),
                  );
                  return;
                }
                final network = _networks.firstWhere((n) => n.id == selectedNetworkId, orElse: () => NetworkItem(id: '', name: ''));
                try {
                  final data = {
                    'networkId': selectedNetworkId,
                    'networkName': network.name,
                    'name': nameCtrl.text,
                    'provinceName': provinceCtrl.text,
                    'provinceId': network.provinceId,
                    'district': districtCtrl.text,
                    'exactLocation': exactCtrl.text,
                    'phone': phoneCtrl.text,
                    'isActive': existing?.isActive ?? true,
                  };
                  if (isEdit) {
                    await DatabaseService.update('cardSaleLocations/${existing!.id}', data);
                  } else {
                    await DatabaseService.push('cardSaleLocations', data);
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
      ),
    );

    if (saved == true) _loadData();
    nameCtrl.dispose();
    provinceCtrl.dispose();
    districtCtrl.dispose();
    exactCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _toggleActive(CardSaleLocation loc) async {
    try {
      await DatabaseService.update('cardSaleLocations/${loc.id}', {'isActive': !loc.isActive});
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل أماكن البيع...');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Text('${_locations.length} موقع', style: const TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontFamily: 'NotoSansArabic')),
              const Spacer(),
              AdminButton(label: 'إضافة موقع', icon: Icons.add, onPressed: () => _showLocationDialog()),
            ],
          ),
        ),
        Expanded(
          child: _locations.isEmpty
              ? const AdminEmptyState(icon: Icons.store, message: 'لا توجد أماكن بيع')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _locations.length,
                  itemBuilder: (context, index) {
                    final loc = _locations[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: (loc.isActive ? AdminColors.accent : AdminColors.danger).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.store, color: loc.isActive ? AdminColors.accent : AdminColors.danger, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(loc.name, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                                Text('${loc.networkName} | ${loc.provinceName} - ${loc.district}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'NotoSansArabic')),
                                if (loc.phone.isNotEmpty)
                                  Text(loc.phone, style: const TextStyle(color: AdminColors.textMuted, fontSize: 10)),
                              ],
                            ),
                          ),
                          Switch(
                            value: loc.isActive,
                            onChanged: (_) => _toggleActive(loc),
                            activeColor: AdminColors.accent,
                          ),
                          IconButton(icon: const Icon(Icons.edit, color: AdminColors.info, size: 20), onPressed: () => _showLocationDialog(existing: loc)),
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
