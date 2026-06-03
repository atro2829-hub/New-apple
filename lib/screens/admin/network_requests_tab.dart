import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Network submission review tab.
class NetworkRequestsTab extends StatefulWidget {
  final VoidCallback onBadgeUpdate;
  const NetworkRequestsTab({super.key, required this.onBadgeUpdate});

  @override
  State<NetworkRequestsTab> createState() => _NetworkRequestsTabState();
}

class _NetworkRequestsTabState extends State<NetworkRequestsTab> {
  List<NetworkSubmission> _submissions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSubmissions();
  }

  Future<void> _loadSubmissions() async {
    setState(() => _loading = true);
    try {
      final subs = await DatabaseService.getList<NetworkSubmission>(
        'networkSubmissions',
        (map) => NetworkSubmission.fromMap(map),
      );
      // Sort: pending first
      subs.sort((a, b) {
        if (a.status == SubmissionStatus.pending && b.status != SubmissionStatus.pending) return -1;
        if (a.status != SubmissionStatus.pending && b.status == SubmissionStatus.pending) return 1;
        return b.createdAt.compareTo(a.createdAt);
      });
      if (mounted) {
        setState(() {
          _submissions = subs;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _approveSubmission(NetworkSubmission sub) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('قبول الطلب', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Text(
          'سيتم إنشاء شبكة "${sub.networkName}" وتعيين ${sub.userName} كمدير لها. متأكد؟',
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
        // Create network from submission
        final networkKey = await DatabaseService.push('networks', {
          'name': sub.networkName,
          'emoji': '📶',
          'color': '#1B7A3D',
          'bgColor': '#FFFFFF',
          'ownerId': sub.userId,
          'ownerName': sub.userName,
          'ownerPhone': sub.userPhone,
          'provinceId': sub.provinceId,
          'provinceName': sub.provinceName,
          'district': sub.district,
          'exactLocation': sub.exactLocation,
          'networkType': sub.networkType,
          'coverage': sub.coverage,
          'speed': sub.speed,
          'imageBase64': sub.imageBase64,
          'connectionIP': '',
          'location': '',
        });

        // Update submission status
        await DatabaseService.update('networkSubmissions/${sub.id}', {
          'status': 'approved',
          'assignedNetworkId': networkKey,
        });

        // Assign manager role to user
        await DatabaseService.update('users/${sub.userId}', {
          'role': 'networkManager',
          'managedNetwork': networkKey,
        });

        // Send notification
        await DatabaseService.push('notifications/${sub.userId}', {
          'type': 'success',
          'title': 'تم قبول طلبك',
          'message': 'تم قبول طلب شبكة "${sub.networkName}" وتم تعيينك كمدير لها',
          'isRead': false,
        });

        widget.onBadgeUpdate();
        _loadSubmissions();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم قبول الطلب بنجاح'), backgroundColor: AdminColors.success),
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

  Future<void> _rejectSubmission(NetworkSubmission sub) async {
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
              'رفض طلب شبكة "${sub.networkName}"',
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
        await DatabaseService.update('networkSubmissions/${sub.id}', {
          'status': 'rejected',
          'rejectionReason': reasonCtrl.text,
        });

        await DatabaseService.push('notifications/${sub.userId}', {
          'type': 'error',
          'title': 'تم رفض طلبك',
          'message': 'تم رفض طلب شبكة "${sub.networkName}". السبب: ${reasonCtrl.text}',
          'isRead': false,
        });

        widget.onBadgeUpdate();
        _loadSubmissions();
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

  Color _statusColor(SubmissionStatus status) {
    switch (status) {
      case SubmissionStatus.pending:
        return AdminColors.warning;
      case SubmissionStatus.approved:
        return AdminColors.success;
      case SubmissionStatus.rejected:
        return AdminColors.danger;
    }
  }

  String _statusLabel(SubmissionStatus status) {
    switch (status) {
      case SubmissionStatus.pending:
        return 'معلقة';
      case SubmissionStatus.approved:
        return 'مقبولة';
      case SubmissionStatus.rejected:
        return 'مرفوضة';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الطلبات...');

    return _submissions.isEmpty
        ? const AdminEmptyState(icon: Icons.outgoing_mail, message: 'لا توجد طلبات شبكات')
        : ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: _submissions.length,
            itemBuilder: (context, index) {
              final sub = _submissions[index];
              return AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sub.networkName,
                            style: const TextStyle(
                              color: AdminColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'NotoSansArabic',
                            ),
                          ),
                        ),
                        AdminStatusBadge(
                          label: _statusLabel(sub.status),
                          color: _statusColor(sub.status),
                        ),
                      ],
                    ),
                    const Divider(color: AdminColors.border, height: 20),
                    _infoRow(Icons.person, 'المقدم', sub.userName),
                    _infoRow(Icons.email, 'البريد', sub.userEmail),
                    _infoRow(Icons.location_on, 'الموقع', '${sub.provinceName} - ${sub.district}'),
                    _infoRow(Icons.wifi, 'النوع', sub.networkType),
                    _infoRow(Icons.signal_cellular_alt, 'التغطية', sub.coverage),
                    _infoRow(Icons.speed, 'السرعة', sub.speed),
                    if (sub.status == SubmissionStatus.rejected && sub.rejectionReason.isNotEmpty)
                      _infoRow(Icons.info, 'سبب الرفض', sub.rejectionReason),
                    if (sub.status == SubmissionStatus.pending) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AdminButton(
                            label: 'رفض',
                            icon: Icons.close,
                            color: AdminColors.danger,
                            outline: true,
                            onPressed: () => _rejectSubmission(sub),
                          ),
                          const SizedBox(width: 8),
                          AdminButton(
                            label: 'قبول',
                            icon: Icons.check,
                            onPressed: () => _approveSubmission(sub),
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

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, color: AdminColors.textMuted, size: 16),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(
              color: AdminColors.textMuted,
              fontSize: 12,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AdminColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansArabic',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
