import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Deposit request management tab.
class OrdersTab extends StatefulWidget {
  final VoidCallback onBadgeUpdate;
  const OrdersTab({super.key, required this.onBadgeUpdate});

  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  List<DepositRequest> _requests = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _loading = true);
    try {
      final reqs = await DatabaseService.getList<DepositRequest>(
        'depositRequests',
        (map) => DepositRequest.fromMap(map),
      );
      // Sort: pending first
      reqs.sort((a, b) {
        if (a.status == DepositStatus.pending && b.status != DepositStatus.pending) return -1;
        if (a.status != DepositStatus.pending && b.status == DepositStatus.pending) return 1;
        return b.createdAt.compareTo(a.createdAt);
      });
      if (mounted) {
        setState(() {
          _requests = reqs;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _approveRequest(DepositRequest req) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('قبول الطلب', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Text(
          'سيتم إضافة ${req.amount} إلى رصيد ${req.userName}. متأكد؟',
          style: const TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.success),
            child: const Text('قبول'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // Update request status
        await DatabaseService.update('depositRequests/${req.id}', {
          'status': 'approved',
        });

        // Add balance to user
        final userSnap = await DatabaseService.get<Map<String, dynamic>>(
          'users/${req.userId}',
          (map) => map,
        );
        final currentBalance = (userSnap?['balance'] as num?)?.toDouble() ?? 0.0;
        await DatabaseService.update('users/${req.userId}', {
          'balance': currentBalance + req.amount,
        });

        // Create credit history
        await DatabaseService.push('creditHistory', {
          'type': 'deposit',
          'amount': req.amount,
          'description': 'إيداع - طلب #${req.id.substring(0, 6)}',
          'userId': req.userId,
        });

        // Send notification
        await DatabaseService.push('notifications/${req.userId}', {
          'type': 'success',
          'title': 'تم قبول إيداعك',
          'message': 'تم إضافة ${req.amount} إلى رصيدك',
          'isRead': false,
        });

        widget.onBadgeUpdate();
        _loadRequests();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم قبول الطلب'), backgroundColor: AdminColors.success),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
          );
        }
      }
    }
  }

  Future<void> _rejectRequest(DepositRequest req) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('رفض الطلب', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'رفض طلب إيداع ${req.amount} من ${req.userName}',
              style: const TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic'),
            ),
            const SizedBox(height: 12),
            AdminTextField(
              label: 'سبب الرفض',
              hint: 'أدخل سبب الرفض',
              controller: reasonCtrl,
              maxLines: 3,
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
            child: const Text('رفض'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await DatabaseService.update('depositRequests/${req.id}', {
          'status': 'rejected',
          'rejectionReason': reasonCtrl.text,
        });

        await DatabaseService.push('notifications/${req.userId}', {
          'type': 'error',
          'title': 'تم رفض إيداعك',
          'message': 'تم رفض طلب الإيداع. السبب: ${reasonCtrl.text}',
          'isRead': false,
        });

        widget.onBadgeUpdate();
        _loadRequests();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
          );
        }
      }
    }
    reasonCtrl.dispose();
  }

  void _viewReceipt(String? imageBase64) {
    if (imageBase64 == null || imageBase64.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد صورة'), backgroundColor: AdminColors.warning),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AdminColors.bgDark,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Text('صورة الإيصال', style: TextStyle(color: AdminColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: AdminColors.textSecondary),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            // Display base64 image placeholder
            Container(
              height: 300,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AdminColors.bgCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.border),
              ),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.receipt_long, size: 64, color: AdminColors.textMuted),
                    SizedBox(height: 8),
                    Text('صورة الإيصال', style: TextStyle(color: AdminColors.textMuted, fontFamily: 'NotoSansArabic')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(DepositStatus status) {
    switch (status) {
      case DepositStatus.pending:
        return AdminColors.warning;
      case DepositStatus.approved:
        return AdminColors.success;
      case DepositStatus.rejected:
        return AdminColors.danger;
    }
  }

  String _statusLabel(DepositStatus status) {
    switch (status) {
      case DepositStatus.pending:
        return 'معلق';
      case DepositStatus.approved:
        return 'مقبول';
      case DepositStatus.rejected:
        return 'مرفوض';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الطلبات...');

    return _requests.isEmpty
        ? const AdminEmptyState(icon: Icons.receipt_long, message: 'لا توجد طلبات إيداع')
        : ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: _requests.length,
            itemBuilder: (context, index) {
              final req = _requests[index];
              return AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AdminColors.accent.withValues(alpha: 0.15),
                          child: Text(
                            req.userName.isNotEmpty ? req.userName[0] : '?',
                            style: const TextStyle(color: AdminColors.accent, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.userName,
                                style: const TextStyle(
                                  color: AdminColors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'NotoSansArabic',
                                ),
                              ),
                              Text(
                                req.userEmail,
                                style: const TextStyle(color: AdminColors.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        AdminStatusBadge(
                          label: _statusLabel(req.status),
                          color: _statusColor(req.status),
                        ),
                      ],
                    ),
                    const Divider(color: AdminColors.border, height: 20),
                    Row(
                      children: [
                        _detailItem('المبلغ', '${req.amount}', AdminColors.accentLight),
                        const SizedBox(width: 16),
                        _detailItem('البنك', req.bankName, AdminColors.info),
                        const SizedBox(width: 16),
                        _detailItem('المرجع', req.referenceNumber, AdminColors.textSecondary),
                      ],
                    ),
                    if (req.receiptImageBase64.isNotEmpty)
                      TextButton.icon(
                        icon: const Icon(Icons.image, size: 16),
                        label: const Text('عرض الإيصال', style: TextStyle(fontFamily: 'NotoSansArabic')),
                        onPressed: () => _viewReceipt(req.receiptImageBase64),
                      ),
                    if (req.status == DepositStatus.rejected && req.rejectionReason.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'سبب الرفض: ${req.rejectionReason}',
                          style: const TextStyle(color: AdminColors.danger, fontSize: 12, fontFamily: 'NotoSansArabic'),
                        ),
                      ),
                    if (req.status == DepositStatus.pending) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AdminButton(
                            label: 'رفض',
                            icon: Icons.close,
                            color: AdminColors.danger,
                            outline: true,
                            onPressed: () => _rejectRequest(req),
                          ),
                          const SizedBox(width: 8),
                          AdminButton(
                            label: 'قبول',
                            icon: Icons.check,
                            onPressed: () => _approveRequest(req),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          );
  }

  Widget _detailItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AdminColors.textMuted, fontSize: 10, fontFamily: 'NotoSansArabic')),
        Text(value, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
      ],
    );
  }
}
