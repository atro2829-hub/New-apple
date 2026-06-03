import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Subscriptions tab (placeholder for subscription plan management).
class SubscriptionsTab extends StatefulWidget {
  const SubscriptionsTab({super.key});

  @override
  State<SubscriptionsTab> createState() => _SubscriptionsTabState();
}

class _SubscriptionsTabState extends State<SubscriptionsTab> {
  List<UserSubscription> _subscriptions = [];
  List<SubscriptionPlan> _plans = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final subs = await DatabaseService.getList<UserSubscription>(
        'userSubscriptions',
        (map) => UserSubscription.fromMap(map),
      );
      final plans = await DatabaseService.getList<SubscriptionPlan>(
        'subscriptionPlans',
        (map) => SubscriptionPlan.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _subscriptions = subs;
          _plans = plans;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showPlanDialog({SubscriptionPlan? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? existing.price.toString() : '');
    final durationCtrl = TextEditingController(text: existing != null ? existing.durationDays.toString() : '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text(isEdit ? 'تعديل خطة' : 'إضافة خطة', style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminTextField(label: 'اسم الخطة *', controller: nameCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
                const SizedBox(height: 10),
                AdminTextField(label: 'السعر *', controller: priceCtrl, keyboardType: TextInputType.number, validator: (v) => double.tryParse(v ?? '') == null ? 'رقم' : null),
                const SizedBox(height: 10),
                AdminTextField(label: 'المدة (أيام) *', controller: durationCtrl, keyboardType: TextInputType.number, validator: (v) => int.tryParse(v ?? '') == null ? 'رقم' : null),
                const SizedBox(height: 10),
                AdminTextField(label: 'الوصف', controller: descCtrl, maxLines: 2),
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
                  'durationDays': int.parse(durationCtrl.text),
                  'description': descCtrl.text,
                  'isActive': existing?.isActive ?? true,
                };
                if (isEdit) {
                  await DatabaseService.update('subscriptionPlans/${existing!.id}', data);
                } else {
                  await DatabaseService.push('subscriptionPlans', data);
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

    if (saved == true) _loadData();
    nameCtrl.dispose();
    priceCtrl.dispose();
    durationCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الاشتراكات...');

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: const [
              Tab(text: 'خطط الاشتراك'),
              Tab(text: 'اشتراكات المستخدمين'),
            ],
            labelColor: AdminColors.accentLight,
            unselectedLabelColor: AdminColors.textMuted,
            indicatorColor: AdminColors.accent,
            dividerColor: AdminColors.border,
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildPlansList(),
                _buildSubscriptionsList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlansList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Text('${_plans.length} خطة', style: const TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontFamily: 'NotoSansArabic')),
              const Spacer(),
              AdminButton(label: 'إضافة خطة', icon: Icons.add, onPressed: () => _showPlanDialog()),
            ],
          ),
        ),
        Expanded(
          child: _plans.isEmpty
              ? const AdminEmptyState(icon: Icons.subscriptions, message: 'لا توجد خطط')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _plans.length,
                  itemBuilder: (context, index) {
                    final plan = _plans[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AdminColors.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.subscriptions, color: AdminColors.accent, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(plan.name, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                                Text('${plan.price} | ${plan.durationDays} يوم', style: const TextStyle(color: AdminColors.textMuted, fontSize: 12, fontFamily: 'NotoSansArabic')),
                              ],
                            ),
                          ),
                          IconButton(icon: const Icon(Icons.edit, color: AdminColors.info, size: 20), onPressed: () => _showPlanDialog(existing: plan)),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSubscriptionsList() {
    return _subscriptions.isEmpty
        ? const AdminEmptyState(icon: Icons.people, message: 'لا توجد اشتراكات')
        : ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: _subscriptions.length,
            itemBuilder: (context, index) {
              final sub = _subscriptions[index];
              final isActive = sub.expiresAt.isAfter(DateTime.now());
              return AdminCard(
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: (isActive ? AdminColors.success : AdminColors.danger).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.subscriptions, color: isActive ? AdminColors.success : AdminColors.danger, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sub.uid.isNotEmpty ? sub.uid : sub.planName, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                          Text('خطة: ${sub.planName}', style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'NotoSansArabic')),
                        ],
                      ),
                    ),
                    AdminStatusBadge(
                      label: isActive ? 'نشط' : 'منتهي',
                      color: isActive ? AdminColors.success : AdminColors.danger,
                    ),
                  ],
                ),
              );
            },
          );
  }
}
