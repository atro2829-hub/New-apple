import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Balance management tab.
class BalancesTab extends StatefulWidget {
  const BalancesTab({super.key});

  @override
  State<BalancesTab> createState() => _BalancesTabState();
}

class _BalancesTabState extends State<BalancesTab> {
  List<AppUser> _users = [];
  List<AppUser> _filtered = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);
    try {
      final users = await DatabaseService.getList<AppUser>(
        'users',
        (map) => AppUser.fromMap(map),
      );
      users.sort((a, b) => b.balance.compareTo(a.balance));
      if (mounted) {
        setState(() {
          _users = users;
          _filtered = users;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _filterUsers(String query) {
    setState(() {
      _filtered = _users.where((u) {
        final q = query.toLowerCase();
        return u.displayName.toLowerCase().contains(q) ||
            u.email.toLowerCase().contains(q) ||
            u.phone.contains(q);
      }).toList();
    });
  }

  Future<void> _sendBalance(AppUser user) async {
    final amountCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text(
          'إرسال رصيد إلى ${user.displayName}',
          style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'الرصيد الحالي: ${user.balance.toStringAsFixed(0)}',
              style: const TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic'),
            ),
            const SizedBox(height: 12),
            AdminTextField(
              label: 'المبلغ',
              hint: 'أدخل المبلغ',
              controller: amountCtrl,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.accent),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final amount = double.tryParse(amountCtrl.text) ?? 0;
      if (amount <= 0) return;
      try {
        final newBalance = user.balance + amount;
        await DatabaseService.update('users/${user.uid}', {'balance': newBalance});
        // Create credit history
        await DatabaseService.push('creditHistory', {
          'type': 'deposit',
          'amount': amount,
          'description': 'إيداع رصيد من الإدارة',
          'userId': user.uid,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم إرسال $amount إلى ${user.displayName}'),
              backgroundColor: AdminColors.success,
            ),
          );
          _loadUsers();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
          );
        }
      }
    }
    amountCtrl.dispose();
  }

  Future<void> _withdrawBalance(AppUser user) async {
    final amountCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text(
          'سحب رصيد من ${user.displayName}',
          style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'الرصيد الحالي: ${user.balance.toStringAsFixed(0)}',
              style: const TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic'),
            ),
            const SizedBox(height: 12),
            AdminTextField(
              label: 'المبلغ',
              hint: 'أدخل المبلغ',
              controller: amountCtrl,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.danger),
            child: const Text('تأكيد السحب'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final amount = double.tryParse(amountCtrl.text) ?? 0;
      if (amount <= 0) return;
      if (amount > user.balance) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('المبلغ أكبر من الرصيد المتاح'),
              backgroundColor: AdminColors.danger,
            ),
          );
        }
        return;
      }
      try {
        final newBalance = user.balance - amount;
        await DatabaseService.update('users/${user.uid}', {'balance': newBalance});
        await DatabaseService.push('creditHistory', {
          'type': 'purchase',
          'amount': -amount,
          'description': 'سحب رصيد من الإدارة',
          'userId': user.uid,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم سحب $amount من ${user.displayName}'),
              backgroundColor: AdminColors.success,
            ),
          );
          _loadUsers();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
          );
        }
      }
    }
    amountCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الأرصدة...');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: AdminTextField(
            hint: 'بحث بالاسم أو البريد...',
            controller: _searchCtrl,
            prefixIcon: const Icon(Icons.search, color: AdminColors.textMuted, size: 20),
            onChanged: _filterUsers,
          ),
        ),
        Expanded(
          child: _filtered.isEmpty
              ? const AdminEmptyState(
                  icon: Icons.account_balance_wallet,
                  message: 'لا يوجد مستخدمين',
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _filtered.length,
                  itemBuilder: (context, index) {
                    final user = _filtered[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AdminColors.accent.withValues(alpha: 0.15),
                            child: Text(
                              user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
                              style: const TextStyle(color: AdminColors.accent, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.displayName.isNotEmpty ? user.displayName : 'بدون اسم',
                                  style: const TextStyle(
                                    color: AdminColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'NotoSansArabic',
                                  ),
                                ),
                                Text(
                                  user.email,
                                  style: const TextStyle(
                                    color: AdminColors.textMuted,
                                    fontSize: 11,
                                    fontFamily: 'NotoSansArabic',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                user.balance.toStringAsFixed(0),
                                style: const TextStyle(
                                  color: AdminColors.accentLight,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'NotoSansArabic',
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _actionBtn(Icons.add, AdminColors.success, () => _sendBalance(user)),
                                  const SizedBox(width: 4),
                                  _actionBtn(Icons.remove, AdminColors.danger, () => _withdrawBalance(user)),
                                ],
                              ),
                            ],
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

  Widget _actionBtn(IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, color: color, size: 16),
        ),
      ),
    );
  }
}
