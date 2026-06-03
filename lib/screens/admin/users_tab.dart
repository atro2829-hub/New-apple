import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'package:apple_net/models/models.dart';
import 'admin_panel.dart';

/// User management tab.
class UsersTab extends StatefulWidget {
  const UsersTab({super.key});

  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> {
  List<AppUser> _users = [];
  List<AppUser> _filtered = [];
  List<NetworkItem> _networks = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final users = await DatabaseService.getList<AppUser>(
        'users',
        (map) => AppUser.fromMap(map),
      );
      final networks = await DatabaseService.getList<NetworkItem>(
        'networks',
        (map) => NetworkItem.fromMap(map),
      );
      if (mounted) {
        setState(() {
          _users = users;
          _filtered = users;
          _networks = networks;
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
            u.email.toLowerCase().contains(q);
      }).toList();
    });
  }

  Future<void> _changeRole(AppUser user) async {
    UserRole? selected = user.role;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInnerState) => AlertDialog(
          backgroundColor: AdminColors.bgCard,
          title: Text(
            'تغيير دور ${user.displayName}',
            style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _roleOption(UserRole.user, 'مستخدم', selected, (r) => setInnerState(() => selected = r)),
              _roleOption(UserRole.admin, 'مدير', selected, (r) => setInnerState(() => selected = r)),
              _roleOption(UserRole.networkManager, 'مدير شبكة', selected, (r) => setInnerState(() => selected = r)),
              if (selected == UserRole.networkManager) ...[
                const SizedBox(height: 12),
                const Text(
                  'تعيين شبكة مُدارة',
                  style: TextStyle(color: AdminColors.textSecondary, fontSize: 12, fontFamily: 'NotoSansArabic'),
                ),
                const SizedBox(height: 8),
                ..._networks.map((n) => ListTile(
                      dense: true,
                      title: Text(n.name, style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic')),
                      trailing: user.managedNetwork == n.id
                          ? const Icon(Icons.check, color: AdminColors.accent)
                          : null,
                      onTap: () async {
                        await DatabaseService.update('users/${user.uid}', {
                          'managedNetwork': n.id,
                          'role': 'networkManager',
                        });
                        if (ctx.mounted) Navigator.pop(ctx, true);
                        _loadData();
                      },
                    )),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await DatabaseService.update('users/${user.uid}', {
                    'role': selected!.name,
                  });
                  if (ctx.mounted) Navigator.pop(ctx, true);
                  _loadData();
                } catch (e) {
                  if (ctx.mounted) Navigator.pop(ctx, false);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AdminColors.accent),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) _loadData();
  }

  Widget _roleOption(UserRole role, String label, UserRole? selected, Function(UserRole) onSelect) {
    final isSelected = selected == role;
    return ListTile(
      dense: true,
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? AdminColors.accent : AdminColors.textMuted,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: isSelected ? AdminColors.accent : AdminColors.textSecondary,
          fontFamily: 'NotoSansArabic',
        ),
      ),
      onTap: () => onSelect(role),
    );
  }

  Future<void> _toggleActive(AppUser user) async {
    try {
      await DatabaseService.update('users/${user.uid}', {
        'isActive': !user.isActive,
      });
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
        );
      }
    }
  }

  String _roleLabel(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'مدير';
      case UserRole.networkManager:
        return 'مدير شبكة';
      case UserRole.user:
        return 'مستخدم';
    }
  }

  Color _roleColor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return AdminColors.danger;
      case UserRole.networkManager:
        return AdminColors.info;
      case UserRole.user:
        return AdminColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل المستخدمين...');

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
              ? const AdminEmptyState(icon: Icons.people, message: 'لا يوجد مستخدمين')
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _filtered.length,
                  itemBuilder: (context, index) {
                    final user = _filtered[index];
                    return AdminCard(
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: AdminColors.accent.withValues(alpha: 0.15),
                                child: Text(
                                  user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
                                  style: const TextStyle(color: AdminColors.accent, fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (!user.isActive)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: AdminColors.danger,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AdminColors.bgCard, width: 2),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        user.displayName.isNotEmpty ? user.displayName : 'بدون اسم',
                                        style: const TextStyle(
                                          color: AdminColors.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: 'NotoSansArabic',
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AdminStatusBadge(
                                      label: _roleLabel(user.role),
                                      color: _roleColor(user.role),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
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
                            children: [
                              IconButton(
                                icon: Icon(
                                  user.isActive ? Icons.toggle_on : Icons.toggle_off,
                                  color: user.isActive ? AdminColors.success : AdminColors.danger,
                                  size: 28,
                                ),
                                onPressed: () => _toggleActive(user),
                                tooltip: user.isActive ? 'تعطيل' : 'تفعيل',
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit, color: AdminColors.info, size: 20),
                                onPressed: () => _changeRole(user),
                                tooltip: 'تغيير الدور',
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
}
