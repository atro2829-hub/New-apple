import 'package:flutter/material.dart';
import 'package:apple_net/services/database_service.dart';
import 'admin_panel.dart';

/// App settings tab.
class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  bool _loading = true;
  bool _saving = false;

  final _maxBalanceCtrl = TextEditingController();
  final _appVersionCtrl = TextEditingController();
  final _appUrlCtrl = TextEditingController();

  bool _starlinkEnabled = true;
  bool _simsEnabled = true;
  bool _adsEnabled = true;
  bool _networkSubmissionEnabled = true;
  bool _maintenanceMode = false;
  bool _depositsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _maxBalanceCtrl.dispose();
    _appVersionCtrl.dispose();
    _appUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() => _loading = true);
    try {
      final snap = await DatabaseService.get<Map<String, dynamic>>(
        'settings/app',
        (map) => map,
      );
      if (snap != null) {
        _maxBalanceCtrl.text = (snap['maxBalance'] as num?)?.toString() ?? '1000000';
        _appVersionCtrl.text = snap['latestAppVersion'] as String? ?? '2.1.0';
        _appUrlCtrl.text = snap['appDownloadUrl'] as String? ?? '';
        _starlinkEnabled = snap['starlinkEnabled'] as bool? ?? true;
        _simsEnabled = snap['simCardsEnabled'] as bool? ?? true;
        _adsEnabled = snap['adsEnabled'] as bool? ?? true;
        _networkSubmissionEnabled = snap['networkSubmissionsEnabled'] as bool? ?? true;
        _maintenanceMode = snap['maintenanceMode'] as bool? ?? false;
        _depositsEnabled = snap['depositsEnabled'] as bool? ?? true;
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _saving = true);
    try {
      await DatabaseService.set('settings/app', {
        'maxBalance': double.tryParse(_maxBalanceCtrl.text) ?? 1000000,
        'latestAppVersion': _appVersionCtrl.text,
        'appDownloadUrl': _appUrlCtrl.text,
        'starlinkEnabled': _starlinkEnabled,
        'simCardsEnabled': _simsEnabled,
        'adsEnabled': _adsEnabled,
        'networkSubmissionsEnabled': _networkSubmissionEnabled,
        'maintenanceMode': _maintenanceMode,
        'depositsEnabled': _depositsEnabled,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ الإعدادات بنجاح'), backgroundColor: AdminColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: AdminColors.danger),
        );
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const AdminLoading(message: 'جاري تحميل الإعدادات...');

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const SizedBox(height: 8),
        // General settings
        _buildSection(
          icon: Icons.tune,
          title: 'إعدادات عامة',
          child: Column(
            children: [
              AdminTextField(
                label: 'الحد الأقصى للرصيد',
                controller: _maxBalanceCtrl,
                keyboardType: TextInputType.number,
                hint: '1000000',
              ),
              const SizedBox(height: 10),
              AdminTextField(
                label: 'آخر إصدار للتطبيق',
                controller: _appVersionCtrl,
                hint: '2.1.0',
              ),
              const SizedBox(height: 10),
              AdminTextField(
                label: 'رابط تحميل التطبيق',
                controller: _appUrlCtrl,
                hint: 'https://...',
              ),
            ],
          ),
        ),
        // Feature toggles
        _buildSection(
          icon: Icons.toggle_on,
          title: 'تفعيل الميزات',
          child: Column(
            children: [
              _toggleTile(
                icon: Icons.satellite_alt,
                title: 'Starlink',
                subtitle: 'تفعيل منتجات وطلبات Starlink',
                value: _starlinkEnabled,
                onChanged: (v) => setState(() => _starlinkEnabled = v),
              ),
              _toggleTile(
                icon: Icons.sim_card,
                title: 'شرائح SIM',
                subtitle: 'تفعيل شراء شرائح SIM',
                value: _simsEnabled,
                onChanged: (v) => setState(() => _simsEnabled = v),
              ),
              _toggleTile(
                icon: Icons.campaign,
                title: 'الإعلانات',
                subtitle: 'عرض الإعلانات في التطبيق',
                value: _adsEnabled,
                onChanged: (v) => setState(() => _adsEnabled = v),
              ),
              _toggleTile(
                icon: Icons.outgoing_mail,
                title: 'طلبات الشبكات',
                subtitle: 'السماح للمستخدمين بتقديم طلبات شبكات جديدة',
                value: _networkSubmissionEnabled,
                onChanged: (v) => setState(() => _networkSubmissionEnabled = v),
              ),
              _toggleTile(
                icon: Icons.account_balance,
                title: 'الإيداع',
                subtitle: 'السماح بطلبات الإيداع',
                value: _depositsEnabled,
                onChanged: (v) => setState(() => _depositsEnabled = v),
              ),
            ],
          ),
        ),
        // Maintenance mode
        _buildSection(
          icon: Icons.build,
          title: 'الصيانة',
          child: _toggleTile(
            icon: Icons.warning,
            title: 'وضع الصيانة',
            subtitle: 'عند التفعيل، لن يتمكن المستخدمون من استخدام التطبيق',
            value: _maintenanceMode,
            onChanged: (v) async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AdminColors.bgCard,
                  title: Text(
                    v ? 'تفعيل وضع الصيانة' : 'إلغاء وضع الصيانة',
                    style: const TextStyle(color: AdminColors.textPrimary, fontFamily: 'NotoSansArabic'),
                  ),
                  content: Text(
                    v
                        ? 'سيتم منع المستخدمين من استخدام التطبيق. متأكد؟'
                        : 'سيتم السماح للمستخدمين باستخدام التطبيق مرة أخرى.',
                    style: const TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic'),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted)),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: v ? AdminColors.danger : AdminColors.success,
                      ),
                      child: Text(v ? 'تفعيل' : 'إلغاء'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                setState(() => _maintenanceMode = v);
              }
            },
            dangerMode: _maintenanceMode,
          ),
        ),
        const SizedBox(height: 16),
        // Save button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AdminButton(
            label: _saving ? 'جاري الحفظ...' : 'حفظ الإعدادات',
            icon: Icons.save,
            loading: _saving,
            onPressed: _saving ? null : _saveSettings,
          ),
        ),
        const SizedBox(height: 24),
        // Danger zone
        _buildSection(
          icon: Icons.dangerous,
          title: 'منطقة الخطر',
          child: Column(
            children: [
              _dangerAction(
                icon: Icons.delete_forever,
                title: 'حذف الكروت المستخدمة',
                subtitle: 'حذف جميع الكروت التي تم استخدامها',
                onTap: () => _deleteUsedCards(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSection({required IconData icon, required String title, required Widget child}) {
    return AdminCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AdminColors.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AdminColors.accent, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: AdminColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _toggleTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool dangerMode = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            icon,
            color: dangerMode && value ? AdminColors.danger : AdminColors.textSecondary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: dangerMode && value ? AdminColors.danger : AdminColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AdminColors.textMuted,
                    fontSize: 11,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: dangerMode ? AdminColors.danger : AdminColors.accent,
          ),
        ],
      ),
    );
  }

  Widget _dangerAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AdminColors.danger.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AdminColors.danger, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AdminColors.danger,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AdminColors.textMuted,
                        fontSize: 11,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left, color: AdminColors.danger),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteUsedCards() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.bgCard,
        title: const Text('حذف الكروت المستخدمة', style: TextStyle(color: AdminColors.danger, fontFamily: 'NotoSansArabic')),
        content: const Text(
          'سيتم حذف جميع الكروت المستخدمة نهائياً. هذا الإجراء لا يمكن التراجع عنه!',
          style: TextStyle(color: AdminColors.textSecondary, fontFamily: 'NotoSansArabic'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: AdminColors.textMuted))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.danger),
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final cards = await DatabaseService.getList<Map<String, dynamic>>(
          'cards',
          (map) => map,
        );
        for (final card in cards) {
          if (card['isUsed'] == true) {
            final id = card['id'] as String? ?? '';
            if (id.isNotEmpty) {
              await DatabaseService.delete('cards/$id');
            }
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم حذف الكروت المستخدمة'), backgroundColor: AdminColors.success),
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
}
