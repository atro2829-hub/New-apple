// ============================================
// Apple.NET - Starlink Page
// Product grid, detail bottom sheet,
// order modal, and order tracking
// ============================================

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/starlink_order.dart';
import '../../models/starlink_product.dart';
import '../../services/app_service.dart';
import '../../services/auth_provider.dart';
import '../../services/database_service.dart';

import '../../theme/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/green_button.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/status_badge.dart';
import '../auth/auth_screen.dart';

class StarlinkPage extends StatefulWidget {
  const StarlinkPage({super.key});

  @override
  State<StarlinkPage> createState() => _StarlinkPageState();
}

class _StarlinkPageState extends State<StarlinkPage> with SingleTickerProviderStateMixin {
  List<StarlinkProduct> _products = [];
  List<StarlinkOrder> _myOrders = [];
  bool _isLoadingProducts = true;
  bool _isLoadingOrders = true;
  String? _productsError;
  String? _ordersError;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _loadOrders();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoadingProducts = true;
      _productsError = null;
    });

    try {
      final products = await DatabaseService.getList<StarlinkProduct>(
        'starlinkProducts',
        (map) => StarlinkProduct.fromMap(map),
      );
      final activeProducts = products.where((p) => p.isActive).toList();
      if (!mounted) return;
      setState(() {
        _products = activeProducts;
        _isLoadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _productsError = 'فشل تحميل المنتجات';
        _isLoadingProducts = false;
      });
    }
  }

  Future<void> _loadOrders() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      setState(() => _isLoadingOrders = false);
      return;
    }

    setState(() => _isLoadingOrders = true);

    try {
      final orders = await DatabaseService.getList<StarlinkOrder>(
        'orders',
        (map) => StarlinkOrder.fromMap(map),
      );
      // Filter starlink orders for current user
      final myOrders = orders
          .where((o) => o.userId == auth.uid)
          .toList();
      myOrders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (!mounted) return;
      setState(() {
        _myOrders = myOrders;
        _isLoadingOrders = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ordersError = 'فشل تحميل الطلبات';
        _isLoadingOrders = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn) {
      return _buildAuthPrompt();
    }

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([_loadProducts(), _loadOrders()]);
      },
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Section: Products
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.md,
              ),
              child: Text(
                'منتجات ستارلينك',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          ),

          // Product grid
          _buildProductGrid(),

          // Section: My orders
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.xxl, AppSpacing.lg, AppSpacing.md,
              ),
              child: Text(
                'طلباتي',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          ),

          // Orders list
          _buildOrdersList(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Product Grid
  // ---------------------------------------------------------------------------

  Widget _buildProductGrid() {
    if (_isLoadingProducts) {
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: 0.72,
          ),
          delegate: SliverChildBuilderDelegate(
            (_, _) => const SkeletonLoader.card(height: 200),
            childCount: 4,
          ),
        ),
      );
    }

    if (_productsError != null) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              children: [
                Text(
                  _productsError!,
                  style: const TextStyle(
                    color: AppColors.destructive,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                GreenButton(
                  text: 'إعادة المحاولة',
                  onTap: _loadProducts,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_products.isEmpty) {
      return const SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.satellite_alt,
          title: 'لا توجد منتجات',
          subtitle: 'لم يتم إضافة منتجات ستارلينك بعد',
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: 0.68,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildProductCard(_products[index]),
          childCount: _products.length,
        ),
      ),
    );
  }

  Widget _buildProductCard(StarlinkProduct product) {
    return GestureDetector(
      onTap: () => _showProductDetail(product),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: AppColors.borderLight, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.xl),
              ),
              child: _buildProductImage(product, height: 120),
            ),

            // Info
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '\$${product.priceUSD.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Specs preview
                  if (product.specs.downloadSpeed.isNotEmpty)
                    Text(
                      '↓ ${product.specs.downloadSpeed}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(StarlinkProduct product, {double height = 120}) {
    if (product.imageBase64.isNotEmpty) {
      return Image.memory(
        _decodeBase64(product.imageBase64),
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildImagePlaceholder(height),
      );
    }
    if (product.imageUrl.isNotEmpty) {
      return Image.network(
        product.imageUrl,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildImagePlaceholder(height),
      );
    }
    return _buildImagePlaceholder(height);
  }

  Widget _buildImagePlaceholder(double height) {
    return Container(
      height: height,
      width: double.infinity,
      color: AppColors.lightGreen,
      child: const Icon(
        Icons.satellite_alt,
        size: 40,
        color: AppColors.primary,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Product Detail Bottom Sheet
  // ---------------------------------------------------------------------------

  void _showProductDetail(StarlinkProduct product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (_, scrollController) => SingleChildScrollView(
            controller: scrollController,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: _buildProductImage(product, height: 200),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Name
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Price
                  Text(
                    '\$${product.priceUSD.toStringAsFixed(0)} USD',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Specs
                  const Text(
                    'المواصفات',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (product.specs.downloadSpeed.isNotEmpty)
                    _buildSpecRow(Icons.download, 'سرعة التحميل', product.specs.downloadSpeed),
                  if (product.specs.uploadSpeed.isNotEmpty)
                    _buildSpecRow(Icons.upload, 'سرعة الرفع', product.specs.uploadSpeed),
                  if (product.specs.latency.isNotEmpty)
                    _buildSpecRow(Icons.timer, 'زمن الاستجابة', product.specs.latency),
                  if (product.specs.coverage.isNotEmpty)
                    _buildSpecRow(Icons.map, 'نطاق التغطية', product.specs.coverage),

                  const SizedBox(height: AppSpacing.xl),

                  // Description
                  if (product.description.isNotEmpty) ...[
                    const Text(
                      'الوصف',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      product.description,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontFamily: 'NotoSansArabic',
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // Order button
                  GreenButton(
                    text: 'طلب الآن',
                    icon: Icons.shopping_cart,
                    onTap: () {
                      Navigator.of(context).pop();
                      _showOrderModal(product);
                    },
                  ),

                  const SizedBox(height: AppSpacing.xxxl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpecRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Order Modal
  // ---------------------------------------------------------------------------

  void _showOrderModal(StarlinkProduct product) {
    final phoneController = TextEditingController();
    final notesController = TextEditingController();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setModalState) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Title
                  Text(
                    'طلب ${product.name}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '\$${product.priceUSD.toStringAsFixed(0)} USD',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Phone input
                  CustomTextField(
                    label: 'رقم الهاتف',
                    hint: '7XXXXXXXX',
                    controller: phoneController,
                    prefixIcon: Icons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Notes input
                  CustomTextField(
                    label: 'ملاحظات (اختياري)',
                    hint: 'أي ملاحظات إضافية...',
                    controller: notesController,
                    prefixIcon: Icons.chat,
                    maxLines: 3,
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Confirm button
                  GreenButton(
                    text: 'تأكيد الطلب',
                    icon: Icons.check_circle,
                    isLoading: isSubmitting,
                    onTap: isSubmitting
                        ? null
                        : () async {
                            final phone = phoneController.text.trim();
                            if (phone.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('أدخل رقم الهاتف')),
                              );
                              return;
                            }

                            setModalState(() => isSubmitting = true);

                            try {
                              await AppService.placeStarlinkOrder(
                                productId: product.id,
                                productName: product.name,
                                priceUSD: product.priceUSD,
                                phone: phone,
                                notes: notesController.text.trim(),
                              );

                              if (!context.mounted) return;
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('تم الطلب بنجاح')),
                              );
                              _loadOrders();
                            } catch (e) {
                              setModalState(() => isSubmitting = false);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
                              );
                            }
                          },
                  ),

                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Orders List
  // ---------------------------------------------------------------------------

  Widget _buildOrdersList() {
    if (_isLoadingOrders) {
      return SliverList(
        delegate: SliverChildBuilderDelegate(
          (_, _) => const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: SkeletonLoader.card(height: 100),
          ),
          childCount: 2,
        ),
      );
    }

    if (_ordersError != null || _myOrders.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
          child: EmptyState(
            icon: Icons.inventory_2,
            title: _ordersError ?? 'لا توجد طلبات',
            subtitle: 'طلبات ستارلينك ستظهر هنا',
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildOrderCard(_myOrders[index]),
          childCount: _myOrders.length,
        ),
      ),
    );
  }

  Widget _buildOrderCard(StarlinkOrder order) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.productName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ),
                _buildStatusBadge(order.status),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Progress bar
            _buildProgressBar(order.status),
            const SizedBox(height: AppSpacing.md),

            // Price & Date
            Row(
              children: [
                Text(
                  '\$${order.priceUSD.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDate(order.createdAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(StarlinkOrderStatus status) {
    final (text, badgeStatus) = switch (status) {
      StarlinkOrderStatus.pending => ('قيد الانتظار', BadgeStatus.pending),
      StarlinkOrderStatus.confirmed => ('مؤكد', BadgeStatus.approved),
      StarlinkOrderStatus.shipped => ('تم الشحن', BadgeStatus.info),
      StarlinkOrderStatus.delivered => ('تم التوصيل', BadgeStatus.success),
      StarlinkOrderStatus.cancelled => ('ملغي', BadgeStatus.rejected),
    };
    return StatusBadge(text: text, status: badgeStatus);
  }

  Widget _buildProgressBar(StarlinkOrderStatus status) {
    final steps = [
      StarlinkOrderStatus.pending,
      StarlinkOrderStatus.confirmed,
      StarlinkOrderStatus.shipped,
      StarlinkOrderStatus.delivered,
    ];

    final currentIndex = steps.indexOf(status);
    final isCancelled = status == StarlinkOrderStatus.cancelled;

    return Row(
      children: List.generate(steps.length, (i) {
        final isCompleted = !isCancelled && i <= currentIndex;
        final isCurrent = !isCancelled && i == currentIndex;

        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: isCancelled
                        ? AppColors.destructive.withValues(alpha: 0.3)
                        : isCompleted
                            ? AppColors.primary
                            : AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              if (i < steps.length - 1)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCancelled
                        ? AppColors.destructive
                        : isCompleted
                            ? AppColors.primary
                            : AppColors.border,
                    border: isCurrent
                        ? Border.all(color: AppColors.primary, width: 2)
                        : null,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  String _formatDate(DateTime date) {
    try {
      return formatDate(date.millisecondsSinceEpoch);
    } catch (_) {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  // ---------------------------------------------------------------------------
  // Auth prompt
  // ---------------------------------------------------------------------------

  Widget _buildAuthPrompt() {
    return EmptyState(
      icon: Icons.lock,
      title: 'تسجيل الدخول مطلوب',
      subtitle: 'يجب تسجيل الدخول لتصفح منتجات ستارلينك',
      actionText: 'تسجيل الدخول',
      onAction: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Utility
  // ---------------------------------------------------------------------------

  static Uint8List _decodeBase64(String base64Str) {
    return Uri.parse('data:application/octet-stream;base64,$base64Str')
        .data!
        .contentAsBytes();
  }
}


