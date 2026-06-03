// ============================================
// Apple.NET - Credit Page
// Balance management, redeem codes, subscriptions,
// quick actions, and transaction history
// ============================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/models.dart';
import '../../services/app_service.dart';
import '../../services/auth_provider.dart';
import '../../services/database_service.dart';
import '../../services/firebase_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/widgets.dart';
import '../auth/auth_screen.dart';
import '../deposit/deposit_page.dart';

class CreditPage extends StatefulWidget {
  const CreditPage({super.key});

  @override
  State<CreditPage> createState() => _CreditPageState();
}

class _CreditPageState extends State<CreditPage> {
  // ---------------------------------------------------------------------------
  // Controllers
  // ---------------------------------------------------------------------------
  final _codeController = TextEditingController();
  final _scrollController = ScrollController();

  // ---------------------------------------------------------------------------
  // Local state
  // ---------------------------------------------------------------------------
  bool _isRedeeming = false;
  int _historyDisplayCount = 20;
  Timer? _countdownTimer;

  // ---------------------------------------------------------------------------
  // Stream data
  // ---------------------------------------------------------------------------
  List<SubscriptionPlan> _plans = [];
  List<UserSubscription> _userSubscriptions = [];
  List<CreditHistory> _history = [];
  bool _isLoadingPlans = true;
  bool _isLoadingSubs = true; // ignore: unused_field
  bool _isLoadingHistory = true;

  StreamSubscription<List<SubscriptionPlan>>? _plansSub;
  StreamSubscription<List<UserSubscription>>? _subsSub;
  StreamSubscription<List<CreditHistory>>? _historySub;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    // Countdown timer for active subscriptions (updates every minute)
    _countdownTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initStreams();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _scrollController.dispose();
    _countdownTimer?.cancel();
    _plansSub?.cancel();
    _subsSub?.cancel();
    _historySub?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Stream initialization
  // ---------------------------------------------------------------------------

  void _initStreams() {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;
    final uid = auth.uid;

    // Subscription plans
    _plansSub = DatabaseService.watchList<SubscriptionPlan>(
      'subscriptionPlans',
      SubscriptionPlan.fromMap,
    ).listen((plans) {
      if (mounted) {
        setState(() {
          _plans = plans.where((p) => p.isActive).toList();
          _isLoadingPlans = false;
        });
      }
    });

    // User subscriptions
    _subsSub = DatabaseService.watchList<UserSubscription>(
      'subscriptions/$uid',
      UserSubscription.fromMap,
    ).listen((subs) {
      if (mounted) {
        setState(() {
          _userSubscriptions = subs;
          _isLoadingSubs = false;
        });
      }
    });

    // Credit history
    _historySub = DatabaseService.watchList<CreditHistory>(
      'credit/$uid',
      CreditHistory.fromMap,
    ).listen((history) {
      if (mounted) {
        setState(() {
          // Sort by date descending (newest first)
          _history = history.toList()
            ..sort((a, b) => b.date.compareTo(a.date));
          _isLoadingHistory = false;
        });
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Redeem code logic
  // ---------------------------------------------------------------------------

  Future<void> _redeemCode() async {
    final rawCode = _codeController.text.trim();
    if (rawCode.isEmpty) return;

    setState(() => _isRedeeming = true);

    try {
      final code = AppService.normalizeCode(rawCode);

      // Read code data to determine type (single vs shared)
      final snapshot = await FirebaseService.ref('codes/$code').get();

      if (!snapshot.exists || snapshot.value == null) {
        if (mounted) {
          _showSnackBar('الكود غير صالح', isError: true);
        }
        return;
      }

      final codeData = DatabaseService.castMap(snapshot.value);
      final isShared = codeData['shared'] == true;

      int amount;
      if (isShared) {
        amount = await AppService.redeemSharedCode(rawCode);
      } else {
        amount = await AppService.redeemCode(rawCode);
      }

      // Refresh profile to update balance
      if (mounted) {
        await context.read<AuthProvider>().refreshProfile();
      }

      _codeController.clear();
      if (mounted) {
        _showSnackBar('تم شحن رصيدك بـ $amount ريال بنجاح ✓');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(e.toString().replaceFirst('Exception: ', ''), isError: true);
      }
    } finally {
      if (mounted) setState(() => _isRedeeming = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Subscribe to plan
  // ---------------------------------------------------------------------------

  Future<void> _subscribeToPlan(SubscriptionPlan plan) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;

    // Confirm dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          title: const Text(
            'تأكيد الاشتراك',
            style: TextStyle(fontFamily: 'NotoSansArabic', fontWeight: FontWeight.w800),
          ),
          content: Text(
            'سيتم خصم ${plan.price.toInt()} ريال من رصيدك للاشتراك في ${plan.name}',
            style: const TextStyle(fontFamily: 'NotoSansArabic'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء', style: TextStyle(fontFamily: 'NotoSansArabic')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('اشتراك', style: TextStyle(fontFamily: 'NotoSansArabic')),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    try {
      await AppService.subscribe(
        networkId: '',
        networkName: '',
        planId: plan.id,
        planName: plan.name,
        price: plan.price.toInt(),
        durationDays: plan.durationDays,
      );
      if (mounted) {
        await context.read<AuthProvider>().refreshProfile();
        _showSnackBar('تم الاشتراك في ${plan.name} بنجاح ✓');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(e.toString().replaceFirst('Exception: ', ''), isError: true);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Toggle auto-renew
  // ---------------------------------------------------------------------------

  Future<void> _toggleAutoRenew(UserSubscription sub, bool value) async {
    try {
      await DatabaseService.update('subscriptions/${sub.uid}/${sub.id}', {
        'autoRenew': value,
      });
      if (mounted) {
        _showSnackBar(value ? 'تم تفعيل التجديد التلقائي' : 'تم إلغاء التجديد التلقائي');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('حدث خطأ', isError: true);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Helper: snackbar
  // ---------------------------------------------------------------------------

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'NotoSansArabic')),
        backgroundColor: isError ? AppColors.destructive : AppColors.textPrimary,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 4 : 3),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Navigate to deposit page
  // ---------------------------------------------------------------------------

  void _navigateToDeposit() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DepositPage()),
    );
  }

  // ---------------------------------------------------------------------------
  // Navigate to banks (WhatsApp)
  // ---------------------------------------------------------------------------

  Future<void> _openBanksWhatsApp() async {
    final link = AppService.whatsappLink(
      ADMIN_WHATSAPP,
      message: 'مرحباً، أريد الاستفسار عن البنوك المتاحة للإيداع',
    );
    final uri = Uri.parse(link);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn) {
      return _buildAuthPrompt();
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => auth.refreshProfile(),
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Balance Card
            _buildBalanceCard(auth),
            const SizedBox(height: AppSpacing.xl),

            // 2. Redeem Code Section
            _buildRedeemSection(),
            const SizedBox(height: AppSpacing.xl),

            // 3. Subscription Plans
            _buildSubscriptionSection(),
            const SizedBox(height: AppSpacing.xl),

            // 4. Quick Action Buttons
            _buildQuickActions(),
            const SizedBox(height: AppSpacing.xl),

            // 5. Transaction History
            _buildHistorySection(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Auth prompt (not logged in)
  // ---------------------------------------------------------------------------

  Widget _buildAuthPrompt() {
    return EmptyState(
      icon: Icons.account_balance_wallet,
      title: 'سجّل دخولك أولاً',
      subtitle: 'يجب تسجيل الدخول لعرض رصيدك وإدارة حسابك',
      actionText: 'تسجيل الدخول',
      onAction: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Balance Card
  // ---------------------------------------------------------------------------

  Widget _buildBalanceCard(AuthProvider auth) {
    final user = auth.appUser;
    final balance = user?.balance.toInt() ?? 0;

    return BalanceCard(
      userName: auth.displayName.isNotEmpty ? auth.displayName : 'مستخدم',
      balance: balance,
      greeting: 'مرحباً،',
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Redeem Code Section
  // ---------------------------------------------------------------------------

  Widget _buildRedeemSection() {
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section title
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(
                  Icons.confirmation_number,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Text(
                'شحن كود',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Code input + button row
          Row(
            children: [
              Expanded(
                child: CustomTextField(
                  controller: _codeController,
                  hint: 'أدخل الكود هنا...',
                  prefixIcon: Icons.tag,
                  enabled: !_isRedeeming,
                  textInputAction: TextInputAction.go,
                  onFieldSubmitted: (_) => _redeemCode(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 90,
                child: GreenButton(
                  text: 'شحن',
                  onTap: _isRedeeming ? null : _redeemCode,
                  isLoading: _isRedeeming,
                  enabled: !_isRedeeming,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Hint text
          Text(
            'يمكنك شحن أكواد فردية أو مشتركة',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Subscription Plans Section
  // ---------------------------------------------------------------------------

  Widget _buildSubscriptionSection() {
    // Active subscription card
    final activeSub = _userSubscriptions.where((s) => s.isActive && !s.isExpired).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.emoji_events,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Text(
                  'باقات الاشتراك',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Active subscription card (if any)
        if (activeSub != null) ...[
          _buildActiveSubscriptionCard(activeSub),
          const SizedBox(height: AppSpacing.md),
        ],

        // Plans list (horizontal scroll)
        if (_isLoadingPlans)
          _buildPlansSkeleton()
        else if (_plans.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(
              child: Text(
                'لا توجد باقات متاحة حالياً',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          )
        else
          SizedBox(
            height: 155,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _plans.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, index) {
                return _buildPlanCard(_plans[index], activeSub);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildActiveSubscriptionCard(UserSubscription sub) {
    final remaining = sub.remainingTime;
    final days = remaining.inDays;
    final hours = remaining.inHours % 24;
    final minutes = remaining.inMinutes % 60;

    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Text(
                  'مشترك',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  sub.planName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Countdown
          Row(
            children: [
              const Icon(Icons.access_time, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'متبقي: $days يوم $hours ساعة $minutes دقيقة',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Auto-renew toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'تجديد تلقائي',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              SizedBox(
                height: 28,
                child: Switch.adaptive(
                  value: sub.autoRenew,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) => _toggleAutoRenew(sub, value),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(SubscriptionPlan plan, UserSubscription? activeSub) {
    final isCurrentPlan = activeSub?.planId == plan.id;
    final balance = context.read<AuthProvider>().balance;
    final canAfford = balance >= plan.price;

    return GestureDetector(
      onTap: isCurrentPlan ? null : () => _subscribeToPlan(plan),
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: isCurrentPlan
              ? AppColors.lightGreen
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: isCurrentPlan
                ? AppColors.primary.withValues(alpha: 0.4)
                : AppColors.borderLight,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Plan name
            Text(
              plan.name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isCurrentPlan ? AppColors.primary : AppColors.textPrimary,
                fontFamily: 'NotoSansArabic',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.xs),

            // Price
            Text(
              '${plan.price.toInt()} ريال',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: isCurrentPlan ? AppColors.primary : AppColors.textPrimary,
                fontFamily: 'NotoSansArabic',
                height: 1.2,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            // Duration
            Text(
              '${plan.durationDays} يوم',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontFamily: 'NotoSansArabic',
              ),
            ),

            const Spacer(),

            // Subscribe button or active badge
            if (isCurrentPlan)
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Text(
                    'مشترك ✓',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ),
              )
            else
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    gradient: canAfford
                        ? const LinearGradient(
                            colors: [AppColors.primary, AppColors.secondaryGreen],
                          )
                        : null,
                    color: canAfford ? null : AppColors.textMuted,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    canAfford ? 'اشتراك' : 'رصيد غير كافي',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlansSkeleton() {
    return SizedBox(
      height: 155,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (_, _) => const SkeletonLoader(
          shape: SkeletonShape.rectangle,
          width: 150,
          height: 155,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.xl)),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Quick Action Buttons
  // ---------------------------------------------------------------------------

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            icon: Icons.add_circle,
            label: 'إيداع رصيد',
            onTap: _navigateToDeposit,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _QuickActionButton(
            icon: Icons.business,
            label: 'البنوك',
            onTap: _openBanksWhatsApp,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 5. Transaction History Section
  // ---------------------------------------------------------------------------

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Icon(
                Icons.history,
                size: 16,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Text(
              'سجل المعاملات',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // History list
        if (_isLoadingHistory)
          _buildHistorySkeleton()
        else if (_history.isEmpty)
          EmptyState(
            icon: Icons.receipt_long,
            title: 'لا توجد معاملات',
            subtitle: 'ستظهر معاملاتك هنا بعد أول عملية شراء أو شحن',
          )
        else
          _buildHistoryList(),
      ],
    );
  }

  Widget _buildHistoryList() {
    final displayItems = _history.take(_historyDisplayCount).toList();
    final hasMore = _history.length > _historyDisplayCount;

    return Column(
      children: [
        ...displayItems.map((item) => _HistoryTimelineItem(item: item)),
        if (hasMore)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: TextButton(
              onPressed: () {
                setState(() => _historyDisplayCount += 20);
              },
              child: const Text(
                'تحميل المزيد',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHistorySkeleton() {
    return Column(
      children: List.generate(5, (_) => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: SkeletonListItem(),
      )),
    );
  }
}

// =============================================================================
// Quick Action Button
// =============================================================================

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.borderLight, width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// History Timeline Item
// =============================================================================

class _HistoryTimelineItem extends StatelessWidget {
  final CreditHistory item;

  const _HistoryTimelineItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final isPositive = item.amount >= 0;
    final typeInfo = _getTypeInfo(item.type);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Type icon circle
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: typeInfo.backgroundColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              typeInfo.icon,
              size: 18,
              color: typeInfo.iconColor,
            ),
          ),
          const SizedBox(width: AppSpacing.md),

          // Description + date
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.description.isNotEmpty ? item.description : _defaultDescription(item.type),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontFamily: 'NotoSansArabic',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _formatDate(item.date),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),

          // Amount
          Text(
            isPositive
                ? '+${item.amount.toInt()} ريال'
                : '${item.amount.toInt()} ريال',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isPositive ? AppColors.primary : AppColors.destructive,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    if (date.year == 1970) return '';
    try {
      return formatDate(date.millisecondsSinceEpoch);
    } catch (_) {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  String _defaultDescription(CreditType type) {
    switch (type) {
      case CreditType.deposit:
        return 'إيداع رصيد';
      case CreditType.purchase:
        return 'شراء كارت';
      case CreditType.gift:
        return 'هدية رصيد';
      case CreditType.redeem:
        return 'شحن كود';
      case CreditType.commission:
        return 'عمولة';
      case CreditType.refund:
        return 'استرجاع';
      case CreditType.subscription:
        return 'اشتراك';
      case CreditType.starlinkOrder:
        return 'طلب ستارلينك';
      case CreditType.redeemShared:
        return 'شحن كود مشترك';
    }
  }

  _TypeInfo _getTypeInfo(CreditType type) {
    switch (type) {
      case CreditType.deposit:
        return _TypeInfo(
          icon: Icons.south_west,
          iconColor: const Color(0xFF7C3AED), // purple
          backgroundColor: const Color(0xFFF3E8FF), // purple-50
        );
      case CreditType.purchase:
        return _TypeInfo(
          icon: Icons.shopping_cart,
          iconColor: const Color(0xFFEF4444), // red
          backgroundColor: const Color(0xFFFEE2E2), // red-50
        );
      case CreditType.gift:
        return _TypeInfo(
          icon: Icons.card_giftcard,
          iconColor: const Color(0xFFEC4899), // pink
          backgroundColor: const Color(0xFFFCE7F3), // pink-50
        );
      case CreditType.redeem:
        return _TypeInfo(
          icon: Icons.confirmation_number,
          iconColor: AppColors.primary, // green
          backgroundColor: AppColors.lightGreen,
        );
      case CreditType.commission:
        return _TypeInfo(
          icon: Icons.percent,
          iconColor: const Color(0xFFF97316), // orange
          backgroundColor: const Color(0xFFFFF7ED), // orange-50
        );
      case CreditType.refund:
        return _TypeInfo(
          icon: Icons.refresh,
          iconColor: const Color(0xFF3B82F6), // blue
          backgroundColor: const Color(0xFFEFF6FF), // blue-50
        );
      case CreditType.subscription:
        return _TypeInfo(
          icon: Icons.emoji_events,
          iconColor: const Color(0xFF0D9488), // teal
          backgroundColor: const Color(0xFFF0FDFA), // teal-50
        );
      case CreditType.starlinkOrder:
        return _TypeInfo(
          icon: Icons.satellite_alt,
          iconColor: const Color(0xFF6366F1), // indigo
          backgroundColor: const Color(0xFFEEF2FF), // indigo-50
        );
      case CreditType.redeemShared:
        return _TypeInfo(
          icon: Icons.people,
          iconColor: const Color(0xFF22C55E), // green
          backgroundColor: const Color(0xFFF0FDF4), // green-50
        );
    }
  }
}

class _TypeInfo {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;

  const _TypeInfo({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
  });
}
