import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// Bulk notifications tab.
class NotificationsTab extends StatefulWidget {
  const NotificationsTab({super.key});

  @override
  State<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
  List<AppUser> _users = [];
  List<AppNotification> _history = [];
  bool _loading = true;
  bool _sending = false;

  final _titleCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  NotificationType _selectedType = NotificationType.info;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final users = await DatabaseService.getList<AppUser>(
        'users',
        (map) => AppUser.fromMap(map),
      );
      final history = await DatabaseService.getList<AppNotification>(
        'notifications/admin',
        (map) => AppNotification.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _users = users;
          _history = history;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendToAll() async {
    if (_titleCtrl.text.isEmpty || _messageCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل العنوان والرسالة'), backgroundColor: AdminColors.warning),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('إرسال إشعار', style: TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
        content: Text(
          'سيتم إرسال إشعار إلى جميع ${_users.length} مستخدم. متأكد؟',
          style: const TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.accent),
            child: const Text('إرسال'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _sending = true);
    try {
      // Create notification for each user
      for (final user in _users) {
        await DatabaseService.push('notifications/${user.uid}', {
          'type': _selectedType.name,
          'title': _titleCtrl.text,
          'message': _messageCtrl.text,
          'isRead': false,
        });
      }

      // Save in admin history
      await DatabaseService.push('notifications/admin', {
        'type': _selectedType.name,
        'title': _titleCtrl.text,
        'message': _messageCtrl.text,
        'isRead': true,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم إرسال الإشعار إلى ${_users.length} مستخدم'), backgroundColor: AdminColors.success),
        );
        _titleCtrl.clear();
        _messageCtrl.clear();
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
        );
      }
    }
    if (mounted) setState(() => _sending = false);
  }

  Color _typeColor(NotificationType type) {
    switch (type) {
      case NotificationType.info: return AdminColors.info;
      case NotificationType.warning: return AdminColors.warning;
      case NotificationType.success: return AdminColors.success;
      case NotificationType.error: return AdminColors.danger;
      case NotificationType.promotion: return const Color(0xFFD8B4FE);
      case NotificationType.system: return AdminColors.textSecondary;
    }
  }

  String _typeLabel(NotificationType type) {
    switch (type) {
      case NotificationType.info: return 'معلومات';
      case NotificationType.warning: return 'تحذير';
      case NotificationType.success: return 'نجاح';
      case NotificationType.error: return 'خطأ';
      case NotificationType.promotion: return 'ترويج';
      case NotificationType.system: return 'نظام';
    }
  }

  IconData _typeIcon(NotificationType type) {
    switch (type) {
      case NotificationType.info: return Icons.info;
      case NotificationType.warning: return Icons.warning;
      case NotificationType.success: return Icons.check_circle;
      case NotificationType.error: return Icons.error;
      case NotificationType.promotion: return Icons.campaign;
      case NotificationType.system: return Icons.settings;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الإشعارات...');

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const SizedBox(height: 8),
        const AdminSectionTitle(title: 'إنشاء إشعار', icon: Icons.add_circle),
        AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdminTextField(label: 'العنوان *', controller: _titleCtrl),
              const SizedBox(height: 10),
              AdminTextField(label: 'الرسالة *', controller: _messageCtrl, maxLines: 4),
              const SizedBox(height: 12),
              const Text(
                'نوع الإشعار',
                style: TextStyle(color: AdminColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600, fontFamily: 'NotoSansArabic'),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: NotificationType.values.map((type) {
                  final isSelected = _selectedType == type;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedType = type),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? _typeColor(type).withValues(alpha: 0.2) : AdminColors.bgInput,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? _typeColor(type) : AdminColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_typeIcon(type), color: _typeColor(type), size: 16),
                          const SizedBox(width: 6),
                          Text(
                            _typeLabel(type),
                            style: TextStyle(
                              color: isSelected ? _typeColor(type) : AdminColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'NotoSansArabic',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              AdminButton(
                label: _sending ? 'جاري الإرسال...' : 'إرسال للجميع',
                icon: Icons.send,
                loading: _sending,
                onPressed: _sending ? null : _sendToAll,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const AdminSectionTitle(title: 'سجل الإشعارات', icon: Icons.history),
        if (_history.isEmpty)
          const AdminEmptyState(icon: Icons.notifications_none, message: 'لا توجد إشعارات سابقة')
        else
          ..._history.map((n) => AdminCard(
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _typeColor(n.type).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(_typeIcon(n.type), color: _typeColor(n.type), size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n.title, style: const TextStyle(color: AdminColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'NotoSansArabic')),
                          Text(n.message, style: const TextStyle(color: AdminColors.textMuted, fontSize: 11, fontFamily: 'NotoSansArabic'), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    AdminStatusBadge(label: _typeLabel(n.type), color: _typeColor(n.type)),
                  ],
                ),
              )),
      ],
    );
  }
}
