import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Starlink product CRUD tab.
class StarlinkTab extends StatefulWidget {
  const StarlinkTab({super.key});

  @override
  State<StarlinkTab> createState() => _StarlinkTabState();
}

class _StarlinkTabState extends State<StarlinkTab> {
  List<StarlinkProduct> _products = [];
  List<StarlinkOrder> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final products = await DatabaseService.getList<StarlinkProduct>(
        'starlinkProducts',
        (map) => StarlinkProduct.fromMap(map),
      );
      final orders = await DatabaseService.getList<StarlinkOrder>(
        'starlinkOrders',
        (map) => StarlinkOrder.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _products = products;
          _orders = orders;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showProductDialog({StarlinkProduct? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? existing.priceUSD.toString() : '');
    final qtyCtrl = TextEditingController(text: existing != null ? existing.quantity.toString() : '');
    final dlSpeedCtrl = TextEditingController(text: existing?.specs.downloadSpeed ?? '');
    final ulSpeedCtrl = TextEditingController(text: existing?.specs.uploadSpeed ?? '');
    final latencyCtrl = TextEditingController(text: existing?.specs.latency ?? '');
    final coverageCtrl = TextEditingController(text: existing?.specs.coverage ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text(
          isEdit ? 'تعديل منتج' : 'إضافة منتج',
          style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic'),
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminTextField(label: 'اسم المنتج *', controller: nameCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
                const SizedBox(height: 10),
                AdminTextField(label: 'الوصف', controller: descCtrl, maxLines: 3),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: AdminTextField(label: 'السعر USD *', controller: priceCtrl, keyboardType: TextInputType.number, validator: (v) => double.tryParse(v ?? '') == null ? 'رقم غير صحيح' : null)),
                    const SizedBox(width: 8),
                    Expanded(child: AdminTextField(label: 'الكمية', controller: qtyCtrl, keyboardType: TextInputType.number)),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('المواصفات', style: TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600, fontFamily: 'NotoSansArabic')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: AdminTextField(label: 'سرعة التحميل', controller: dlSpeedCtrl, hint: '100 Mbps')),
                    const SizedBox(width: 8),
                    Expanded(child: AdminTextField(label: 'سرعة الرفع', controller: ulSpeedCtrl, hint: '20 Mbps')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: AdminTextField(label: 'زمن الاستجابة', controller: latencyCtrl, hint: '30ms')),
                    const SizedBox(width: 8),
                    Expanded(child: AdminTextField(label: 'التغطية', controller: coverageCtrl, hint: 'عالمية')),
                  ],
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
              try {
                final data = {
                  'name': nameCtrl.text,
                  'description': descCtrl.text,
                  'priceUSD': double.parse(priceCtrl.text),
                  'quantity': int.tryParse(qtyCtrl.text) ?? 0,
                  'specs': {
                    'downloadSpeed': dlSpeedCtrl.text,
                    'uploadSpeed': ulSpeedCtrl.text,
                    'latency': latencyCtrl.text,
                    'coverage': coverageCtrl.text,
                  },
                  'isActive': existing?.isActive ?? true,
                  'imageUrl': existing?.imageUrl ?? '',
                  'imageBase64': existing?.imageBase64 ?? '',
                };
                if (isEdit) {
                  await DatabaseService.update('starlinkProducts/${existing!.id}', data);
                } else {
                  await DatabaseService.push('starlinkProducts', data);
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

    if (saved == true) _loadData();
    nameCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
    qtyCtrl.dispose();
    dlSpeedCtrl.dispose();
    ulSpeedCtrl.dispose();
    latencyCtrl.dispose();
    coverageCtrl.dispose();
  }

  Future<void> _deleteProduct(StarlinkProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('حذف المنتج', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Text('حذف "${product.name}"؟', style: const TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), style: ElevatedButton.styleFrom(backgroundColor: AdminColors.danger), child: const Text('حذف')),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await DatabaseService.delete('starlinkProducts/${product.id}');
        _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
        }
      }
    }
  }

  Future<void> _updateOrderStatus(StarlinkOrder order, StarlinkOrderStatus newStatus) async {
    try {
      await DatabaseService.update('starlinkOrders/${order.id}', {'status': newStatus.name});
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
      }
    }
  }

  Color _orderStatusColor(StarlinkOrderStatus status) {
    switch (status) {
      case StarlinkOrderStatus.pending: return AdminColors.warning;
      case StarlinkOrderStatus.confirmed: return AdminColors.info;
      case StarlinkOrderStatus.shipped: return const Color(0xFF8B5CF6);
      case StarlinkOrderStatus.delivered: return AdminColors.success;
      case StarlinkOrderStatus.cancelled: return AdminColors.danger;
    }
  }

  String _orderStatusLabel(StarlinkOrderStatus status) {
    switch (status) {
      case StarlinkOrderStatus.pending: return 'معلق';
      case StarlinkOrderStatus.confirmed: return 'مؤكد';
      case StarlinkOrderStatus.shipped: return 'مشحون';
      case StarlinkOrderStatus.delivered: return 'تم التوصيل';
      case StarlinkOrderStatus.cancelled: return 'ملغي';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل منتجات Starlink...');

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: const [
              Tab(text: 'المنتجات'),
              Tab(text: 'الطلبات'),
            ],
            labelColor: AdminColors.accentLight,
            unselectedLabelColor: AdminColors.textMuted,
            indicatorColor: AdminColors.accent,
            dividerColor: AdminColors.border,
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildProductsList(),
                _buildOrdersList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Text('${_products.length} منتج', style: const TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontFamily: 'NotoSansArabic')),
              const Spacer(),
              AdminButton(label: 'إضافة منتج', icon: Icons.add, onPressed: () => _showProductDialog()),
            ],
          ),
        ),
        Expanded(
          child: _products.isEmpty
              ? const AdminEmptyState(icon: Icons.satellite_alt, message: 'لا توجد منتجات')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final p = _products[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AdminColors.info.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.satellite_alt, color: AdminColors.info, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                                Text('\$${p.priceUSD} | الكمية: ${p.quantity}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 12, fontFamily: 'NotoSansArabic')),
                              ],
                            ),
                          ),
                          AdminStatusBadge(
                            label: p.isActive ? 'متاح' : 'غير متاح',
                            color: p.isActive ? AdminColors.success : AdminColors.danger,
                          ),
                          IconButton(icon: const Icon(Icons.edit, color: AdminColors.info, size: 20), onPressed: () => _showProductDialog(existing: p)),
                          IconButton(icon: const Icon(Icons.delete, color: AdminColors.danger, size: 20), onPressed: () => _deleteProduct(p)),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildOrdersList() {
    return _orders.isEmpty
        ? const AdminEmptyState(icon: Icons.receipt_long, message: 'لا توجد طلبات')
        : ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: _orders.length,
            itemBuilder: (context, index) {
              final order = _orders[index];
              return AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(order.productName, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                        ),
                        AdminStatusBadge(label: _orderStatusLabel(order.status), color: _orderStatusColor(order.status)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('${order.userName} | ${order.userEmail}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 12, fontFamily: 'NotoSansArabic')),
                    Text('\$${order.priceUSD}', style: const TextStyle(color: AdminColors.accentLight, fontSize: 14, fontWeight: FontWeight.w700)),
                    if (order.status == StarlinkOrderStatus.pending) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AdminButton(label: 'إلغاء', color: AdminColors.danger, outline: true, icon: Icons.close, onPressed: () => _updateOrderStatus(order, StarlinkOrderStatus.cancelled)),
                          const SizedBox(width: 8),
                          AdminButton(label: 'تأكيد', icon: Icons.check, onPressed: () => _updateOrderStatus(order, StarlinkOrderStatus.confirmed)),
                        ],
                      ),
                    ],
                    if (order.status == StarlinkOrderStatus.confirmed)
                      Align(alignment: Alignment.centerLeft, child: AdminButton(label: 'شحن', icon: Icons.local_shipping, onPressed: () => _updateOrderStatus(order, StarlinkOrderStatus.shipped))),
                    if (order.status == StarlinkOrderStatus.shipped)
                      Align(alignment: Alignment.centerLeft, child: AdminButton(label: 'تم التوصيل', icon: Icons.check_circle, onPressed: () => _updateOrderStatus(order, StarlinkOrderStatus.delivered))),
                  ],
                ),
              );
            },
          );
  }
}
