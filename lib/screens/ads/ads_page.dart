// ============================================
// Apple.NET - Ads Page
// List of active advertisements
// ============================================

import 'package:flutter/material.dart';

import '../../models/advertisement.dart';
import '../../services/database_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/green_button.dart';
import '../../widgets/skeleton_loader.dart';

class AdsPage extends StatefulWidget {
  const AdsPage({super.key});

  @override
  State<AdsPage> createState() => _AdsPageState();
}

class _AdsPageState extends State<AdsPage> {
  List<Advertisement> _ads = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAds();
  }

  Future<void> _loadAds() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final ads = await DatabaseService.getList<Advertisement>(
        'advertisements',
        (map) => Advertisement.fromMap(map),
      );
      final activeAds = ads.where((a) => a.isActive).toList();
      if (!mounted) return;
      setState(() {
        _ads = activeAds;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'فشل تحميل الإعلانات';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildSkeleton();
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _error!,
              style: const TextStyle(
                color: AppColors.destructive,
                fontFamily: 'NotoSansArabic',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GreenButton(
              text: 'إعادة المحاولة',
              onTap: _loadAds,
            ),
          ],
        ),
      );
    }

    if (_ads.isEmpty) {
      return const EmptyState(
        icon: Icons.campaign,
        title: 'لا توجد إعلانات',
        subtitle: 'لم يتم إضافة إعلانات بعد',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAds,
      color: AppColors.primary,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        itemCount: _ads.length,
        itemBuilder: (context, index) => _buildAdCard(_ads[index]),
      ),
    );
  }

  Widget _buildAdCard(Advertisement ad) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          if (ad.imageUrl.isNotEmpty)
            Image.network(
              ad.imageUrl,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildImagePlaceholder(),
            )
          else
            _buildImagePlaceholder(),

          // Content
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  ad.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                if (ad.description.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    ad.description,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontFamily: 'NotoSansArabic',
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      height: 140,
      width: double.infinity,
      color: AppColors.lightGreen,
      child: const Icon(
        Icons.campaign,
        size: 48,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      itemCount: 3,
      itemBuilder: (_, _) => const Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.md),
        child: SkeletonLoader.card(height: 240),
      ),
    );
  }
}
