import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Bank CRUD tab.
class BanksTab extends StatefulWidget {
  const BanksTab({super.key});

  @override
  State<BanksTab> createState() => _BanksTabState();
}

class _BanksTabState extends State<BanksTab> {
  List<BankDetail> _banks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBanks();
  }

  Future<void> _loadBanks() async {
    setState(() => _loading = true);
    try {
      final banks = await DatabaseService.getList<BankDetail>(
        'bankDetails',
        (map) => BankDetail.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _banks = banks;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showBankDialog({BankDetail? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.bankName ?? '');
    final accNameCtrl = TextEditingController(text: existing?.accountName ?? '');
    final accNumCtrl = TextEditingController(text: existing?.accountNumber ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: Text(isEdit ? 'تعديل بنك' : 'إضافة بنك', style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AdminTextField(label: 'اسم البنك *', controller: nameCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
              const SizedBox(height: 10),
              AdminTextField(label: 'اسم الحساب *', controller: accNameCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
              const SizedBox(height: 10),
              AdminTextField(label: 'رقم الحساب *', controller: accNumCtrl, validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final data = {
                  'bankName': nameCtrl.text,
                  'accountName': accNameCtrl.text,
                  'accountNumber': accNumCtrl.text,
                  'isActive': existing?.isActive ?? true,
                };
                if (isEdit) {
                  await DatabaseService.update('bankDetails/${existing!.id}', data);
                } else {
                  await DatabaseService.push('bankDetails', data);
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

    if (saved == true) _loadBanks();
    nameCtrl.dispose();
    accNameCtrl.dispose();
    accNumCtrl.dispose();
  }

  Future<void> _toggleActive(BankDetail bank) async {
    try {
      await DatabaseService.update('bankDetails/${bank.id}', {'isActive': !bank.isActive});
      _loadBanks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل البنوك...');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Text('${_banks.length} بنك', style: const TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontFamily: 'NotoSansArabic')),
              const Spacer(),
              AdminButton(label: 'إضافة بنك', icon: Icons.add, onPressed: () => _showBankDialog()),
            ],
          ),
        ),
        Expanded(
          child: _banks.isEmpty
              ? const AdminEmptyState(icon: Icons.account_balance, message: 'لا توجد بنوك')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _banks.length,
                  itemBuilder: (context, index) {
                    final bank = _banks[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: (bank.isActive ? AdminColors.info : AdminColors.danger).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.account_balance, color: bank.isActive ? AdminColors.info : AdminColors.danger, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(bank.bankName, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                                Text(bank.accountName, style: const TextStyle(color: AdminColors.textSecondary, fontSize: 12, fontFamily: 'NotoSansArabic')),
                                Text(bank.accountNumber, style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'monospace')),
                              ],
                            ),
                          ),
                          Switch(
                            value: bank.isActive,
                            onChanged: (_) => _toggleActive(bank),
                            activeColor: AdminColors.accent,
                          ),
                          IconButton(icon: const Icon(Icons.edit, color: AdminColors.info, size: 20), onPressed: () => _showBankDialog(existing: bank)),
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
