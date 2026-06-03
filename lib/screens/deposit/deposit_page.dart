// ============================================
// Apple.NET - Deposit Page
// Submit deposit requests with bank selection,
// amount, reference, receipt image, and history
// ============================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../models/models.dart';
import '../../services/app_service.dart';
import '../../services/auth_provider.dart';
import '../../services/database_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/widgets.dart';
import '../auth/auth_screen.dart';

class DepositPage extends StatefulWidget {
  const DepositPage({super.key});

  @override
  State<DepositPage> createState() => _DepositPageState();
}

class _DepositPageState extends State<DepositPage> {
  // ---------------------------------------------------------------------------
  // Controllers
  // ---------------------------------------------------------------------------
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();

  // ---------------------------------------------------------------------------
  // Local state
  // ---------------------------------------------------------------------------
  BankDetail? _selectedBank;
  String? _receiptImageBase64;
  bool _isSubmitting = false;
  bool _isPickingImage = false;

  // ---------------------------------------------------------------------------
  // Stream data
  // ---------------------------------------------------------------------------
  List<BankDetail> _banks = [];
  List<DepositRequest> _deposits = [];
  bool _isLoadingBanks = true;
  bool _isLoadingDeposits = true;

  StreamSubscription<List<BankDetail>>? _banksSub;
  StreamSubscription<List<DepositRequest>>? _depositsSub;

  // ---------------------------------------------------------------------------
  // Computed
  // ---------------------------------------------------------------------------

  bool get _canSubmit =>
      _selectedBank != null &&
      _amountController.text.trim().isNotEmpty &&
      !_isSubmitting;

  int get _enteredAmount {
    final text = _amountController.text.trim();
    return int.tryParse(text) ?? 0;
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initStreams();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _banksSub?.cancel();
    _depositsSub?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Stream initialization
  // ---------------------------------------------------------------------------

  void _initStreams() {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;
    final uid = auth.uid;

    // Banks
    _banksSub = DatabaseService.watchList<BankDetail>(
      'bankDetails',
      BankDetail.fromMap,
    ).listen((banks) {
      if (mounted) {
        setState(() {
          _banks = banks.where((b) => b.isActive).toList();
          _isLoadingBanks = false;
        });
      }
    });

    // Deposit history
    _depositsSub = DatabaseService.watchList<DepositRequest>(
      'deposits/$uid',
      DepositRequest.fromMap,
    ).listen((deposits) {
      if (mounted) {
        setState(() {
          _deposits = deposits.toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          _isLoadingDeposits = false;
        });
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Pick receipt image
  // ---------------------------------------------------------------------------

  Future<void> _pickReceiptImage() async {
    setState(() => _isPickingImage = true);

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 70,
      );

      if (picked == null) {
        setState(() => _isPickingImage = false);
        return;
      }

      final base64 = await compressImageToBase64(picked.path);
      setState(() {
        _receiptImageBase64 = base64;
        _isPickingImage = false;
      });
    } catch (e) {
      setState(() => _isPickingImage = false);
      if (mounted) {
        _showSnackBar('حدث خطأ في اختيار الصورة', isError: true);
      }
    }
  }

  void _removeReceiptImage() {
    setState(() => _receiptImageBase64 = null);
  }

  // ---------------------------------------------------------------------------
  // Submit deposit
  // ---------------------------------------------------------------------------

  Future<void> _submitDeposit() async {
    if (!_canSubmit) return;

    final amount = _enteredAmount;
    if (amount < 100) {
      _showSnackBar('الحد الأدنى للإيداع 100 ريال', isError: true);
      return;
    }

    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;
    final uid = auth.uid;
    final user = auth.appUser;

    setState(() => _isSubmitting = true);

    try {
      final now = ServerValue.timestamp;

      // Write deposit directly with all fields (DepositRequest model)
      final depositId = await DatabaseService.push('deposits/$uid', {
        'userId': uid,
        'userName': user?.displayName ?? '',
        'userEmail': user?.email ?? '',
        'bankId': _selectedBank!.id,
        'bankName': _selectedBank!.bankName,
        'amount': amount,
        'referenceNumber': _referenceController.text.trim(),
        'receiptImageBase64': _receiptImageBase64 ?? '',
        'status': 'pending',
        'createdAt': now,
        'updatedAt': now,
      });

      // Create notification
      await DatabaseService.push('notifications/$uid', {
        'title': 'طلب إيداع',
        'body': 'تم إرسال طلب إيداع بقيمة $amount ريال',
        'type': 'deposit',
        'read': false,
        'depositId': depositId,
        'createdAt': now,
      });

      // Clear form
      _amountController.clear();
      _referenceController.clear();
      setState(() {
        _selectedBank = null;
        _receiptImageBase64 = null;
      });

      if (mounted) {
        _showSnackBar('تم إرسال طلب الإيداع بنجاح ✓');

        // Auto-open WhatsApp with admin
        await _openWhatsAppDeposit(amount);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(e.toString().replaceFirst('Exception: ', ''), isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Open WhatsApp after deposit
  // ---------------------------------------------------------------------------

  Future<void> _openWhatsAppDeposit(int amount) async {
    final auth = context.read<AuthProvider>();
    final userName = auth.displayName;
    final bankName = _selectedBank?.bankName ?? '';
    final ref = _referenceController.text.trim();

    final message = '''مرحباً، أريد إيداع رصيد
المبلغ: $amount ريال
البنك: $bankName
رقم المرجع: ${ref.isNotEmpty ? ref : 'لم يتم إدخاله'}
اسم المستخدم: $userName''';

    final link = AppService.whatsappLink(ADMIN_WHATSAPP, message: message);
    final uri = Uri.parse(link);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ---------------------------------------------------------------------------
  // Copy to clipboard
  // ---------------------------------------------------------------------------

  void _copyToClipboard(String text) {
    // Use the ScaffoldMessenger to copy
    final data = ClipboardData(text: text);
    Clipboard.setData(data);
    _showSnackBar('تم النسخ: $text');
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
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundGray,
        appBar: AppBar(
          title: const Text('إيداع رصيد'),
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_forward),
          ),
        ),
        body: !auth.isLoggedIn
            ? _buildAuthPrompt()
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Bank Selection
                    _buildBankSection(),
                    const SizedBox(height: AppSpacing.xl),

                    // 2. Deposit Form
                    _buildDepositForm(),
                    const SizedBox(height: AppSpacing.xl),

                    // 3. Deposit History
                    _buildDepositHistory(),
                  ],
                ),
              ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Auth prompt
  // ---------------------------------------------------------------------------

  Widget _buildAuthPrompt() {
    return EmptyState(
      icon: Icons.account_balance_wallet,
      title: 'سجّل دخولك أولاً',
      subtitle: 'يجب تسجيل الدخول لإيداع الرصيد',
      actionText: 'تسجيل الدخول',
      onAction: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Bank Selection
  // ---------------------------------------------------------------------------

  Widget _buildBankSection() {
    return Column(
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
                Icons.business,
                size: 16,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Text(
              'اختر البنك',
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

        // Banks list
        if (_isLoadingBanks)
          _buildBanksSkeleton()
        else if (_banks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(
              child: Text(
                'لا توجد بنوك متاحة حالياً',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          )
        else
          ..._banks.map((bank) => _buildBankCard(bank)),
      ],
    );
  }

  Widget _buildBankCard(BankDetail bank) {
    final isSelected = _selectedBank?.id == bank.id;

    return GestureDetector(
      onTap: () => setState(() => _selectedBank = bank),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.lightGreen : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : AppColors.borderLight,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.greenShadow,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bank name + selected indicator
            Row(
              children: [
                Expanded(
                  child: Text(
                    bank.bankName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ),
                if (isSelected)
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Account name
            Row(
              children: [
                const Text(
                  'اسم الحساب: ',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                Expanded(
                  child: Text(
                    bank.accountName,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),

            // Account number with copy
            Row(
              children: [
                const Text(
                  'رقم الحساب: ',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                Expanded(
                  child: Text(
                    bank.accountNumber,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                // Copy button
                GestureDetector(
                  onTap: () => _copyToClipboard(bank.accountNumber),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy, size: 12, color: AppColors.textSecondary),
                        SizedBox(width: 4),
                        Text(
                          'نسخ',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            fontFamily: 'NotoSansArabic',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBanksSkeleton() {
    return Column(
      children: List.generate(2, (_) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: SkeletonLoader(
          shape: SkeletonShape.rectangle,
          height: 100,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      )),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Deposit Form
  // ---------------------------------------------------------------------------

  Widget _buildDepositForm() {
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
                  Icons.send,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Text(
                'بيانات الإيداع',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Amount input
          CustomTextField(
            controller: _amountController,
            label: 'المبلغ (ريال)',
            hint: 'أدخل المبلغ (الحد الأدنى 100 ريال)',
            prefixIcon: Icons.monetization_on,
            keyboardType: TextInputType.number,
            enabled: !_isSubmitting,
            errorText: _enteredAmount > 0 && _enteredAmount < 100
                ? 'الحد الأدنى 100 ريال'
                : null,
          ),
          const SizedBox(height: AppSpacing.lg),

          // Reference number input
          CustomTextField(
            controller: _referenceController,
            label: 'رقم المرجع (اختياري)',
            hint: 'رقم إيصال التحويل',
            prefixIcon: Icons.description,
            keyboardType: TextInputType.text,
            enabled: !_isSubmitting,
          ),
          const SizedBox(height: AppSpacing.lg),

          // Receipt image upload
          _buildReceiptImageSection(),
          const SizedBox(height: AppSpacing.xl),

          // Submit button
          GreenButton(
            text: 'إرسال طلب الإيداع',
            onTap: _canSubmit ? _submitDeposit : null,
            isLoading: _isSubmitting,
            enabled: _canSubmit,
            icon: Icons.send,
          ),

          // WhatsApp hint
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Text(
              'سيتم فتح واتساب لإرسال إيصال التحويل للإدارة',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
                fontFamily: 'NotoSansArabic',
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'صورة الإيصال (اختياري)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        if (_receiptImageBase64 != null)
          // Image preview + remove button
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.image,
                    size: 24,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تم إرفاق الصورة',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'اضغط لحذف الصورة',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _removeReceiptImage,
                  icon: const Icon(Icons.close, size: 18, color: AppColors.destructive),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFFEE2E2),
                    minimumSize: const Size(32, 32),
                  ),
                ),
              ],
            ),
          )
        else
          // Upload button
          GestureDetector(
            onTap: _isPickingImage ? null : _pickReceiptImage,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: AppColors.border,
                  style: BorderStyle.solid,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _isPickingImage
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(AppColors.primary),
                          ),
                        )
                      : const Icon(
                          Icons.camera_alt,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    _isPickingImage ? 'جاري الاختيار...' : 'اختر صورة الإيصال',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Deposit History
  // ---------------------------------------------------------------------------

  Widget _buildDepositHistory() {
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
              'سجل الإيداعات',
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

        // Deposits list
        if (_isLoadingDeposits)
          _buildDepositsSkeleton()
        else if (_deposits.isEmpty)
          EmptyState(
            icon: Icons.inbox,
            title: 'لا توجد إيداعات',
            subtitle: 'ستظهر طلبات الإيداع هنا بعد أول عملية',
          )
        else
          ..._deposits.map((deposit) => _buildDepositItem(deposit)),
      ],
    );
  }

  Widget _buildDepositItem(DepositRequest deposit) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Amount + status row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${deposit.amount.toInt()} ريال',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              _buildDepositStatusBadge(deposit.status),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Bank name
          if (deposit.bankName.isNotEmpty)
            Row(
              children: [
                const Icon(Icons.business, size: 13, color: AppColors.textMuted),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  deposit.bankName,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.xs),

          // Date
          Row(
            children: [
              const Icon(Icons.access_time, size: 13, color: AppColors.textMuted),
              const SizedBox(width: AppSpacing.xs),
              Text(
                _formatDate(deposit.createdAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),

          // Rejection reason
          if (deposit.status == DepositStatus.rejected &&
              deposit.rejectionReason.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline, size: 14, color: AppColors.destructive),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'سبب الرفض: ${deposit.rejectionReason}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB91C1C),
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDepositStatusBadge(DepositStatus status) {
    switch (status) {
      case DepositStatus.pending:
        return const StatusBadge(text: 'قيد المراجعة', status: BadgeStatus.pending);
      case DepositStatus.approved:
        return const StatusBadge(text: 'مقبول', status: BadgeStatus.approved);
      case DepositStatus.rejected:
        return const StatusBadge(text: 'مرفوض', status: BadgeStatus.rejected);
    }
  }

  Widget _buildDepositsSkeleton() {
    return Column(
      children: List.generate(3, (_) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: SkeletonLoader(
          shape: SkeletonShape.rectangle,
          height: 80,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      )),
    );
  }

  String _formatDate(DateTime date) {
    if (date.year == 1970) return '...';
    try {
      return formatDate(date.millisecondsSinceEpoch);
    } catch (_) {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
