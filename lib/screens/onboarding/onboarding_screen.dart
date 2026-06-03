import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_colors.dart';
import '../../widgets/app_logo.dart';
import '../auth/auth_screen.dart';
import '../main_shell.dart';

// ---------------------------------------------------------------------------
// Onboarding Screen
// ---------------------------------------------------------------------------

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  /// Key used to persist onboarding completion state.
  static const String _prefsKey = 'onboarding_completed';

  /// Returns `true` if the user has already completed onboarding.
  static Future<bool> isCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefsKey) ?? false;
  }

  /// Marks onboarding as completed.
  static Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, true);
  }

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const _slideCount = 4;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _finish({bool asGuest = false}) async {
    await OnboardingScreen.markCompleted();
    if (!mounted) return;
    if (asGuest) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
    }
  }

  // -----------------------------------------------------------------------
  // Build
  // -----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              // Skip button
              Align(
                alignment: Alignment.topLeft,
                child: TextButton(
                  onPressed: () => _finish(asGuest: true),
                  child: const Text(
                    'تخطي',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ),
              ),

              // Page content
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemCount: _slideCount,
                  itemBuilder: (_, index) => _buildSlide(index),
                ),
              ),

              // Page indicator + buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: Column(
                  children: [
                    // Page indicator dots
                    _buildPageIndicator(),
                    const SizedBox(height: 24),

                    // Action buttons
                    if (_currentPage == _slideCount - 1)
                      _buildLastSlideButtons()
                    else
                      _buildNextButton(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Slides
  // -----------------------------------------------------------------------

  Widget _buildSlide(int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Slide icon / illustration
          _buildSlideIcon(index),
          const SizedBox(height: 40),

          // Title
          Text(
            _slideData[index].title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
              fontFamily: 'NotoSansArabic',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          // Subtitle
          Text(
            _slideData[index].subtitle,
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
              height: 1.6,
              fontFamily: 'NotoSansArabic',
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSlideIcon(int index) {
    final data = _slideData[index];
    return Container(
      width: 160,
      height: 160,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.lightGreen,
            AppColors.primary.withValues(alpha: 0.15),
          ],
        ),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: index == 0
            ? const AppleNetLogo(size: 72, showText: false)
            : Icon(
                data.icon,
                size: 64,
                color: AppColors.primary,
              ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Page indicator
  // -----------------------------------------------------------------------

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_slideCount, (i) {
        final isActive = i == _currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : AppColors.border,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  // -----------------------------------------------------------------------
  // Next button
  // -----------------------------------------------------------------------

  Widget _buildNextButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: () => _goToPage(_currentPage + 1),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Text(
          'التالي',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // Last-slide buttons
  // -----------------------------------------------------------------------

  Widget _buildLastSlideButtons() {
    return Column(
      children: [
        // Login
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () => _finish(asGuest: false),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'تسجيل دخول',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Register
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => const AuthScreen(initialMode: AuthMode.register),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'إنشاء حساب',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Browse as guest
        TextButton(
          onPressed: () => _finish(asGuest: true),
          child: const Text(
            'تصفح كزائر',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Slide data
// ---------------------------------------------------------------------------

class _SlideData {
  final String title;
  final String subtitle;
  final IconData icon;

  const _SlideData({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

const List<_SlideData> _slideData = [
  _SlideData(
    title: 'مرحباً بك في Apple Net',
    subtitle: 'منصتك اليمنية لشراء كروت الإنترنت وإدارة رصيدك بكل سهولة وأمان',
    icon: Icons.wifi,
  ),
  _SlideData(
    title: 'اشترِ كروت الإنترنت بسهولة',
    subtitle: 'اختر الشبكة والفئة المناسبة واحصل على كرت الإنترنت فوراً بدون انتظار',
    icon: Icons.wifi,
  ),
  _SlideData(
    title: 'أدر رصيدك بأمان',
    subtitle: 'أودع رصيدك وتابع مشترياتك وتاريخ عملياتك المالية في مكان واحد',
    icon: Icons.account_balance_wallet_outlined,
  ),
  _SlideData(
    title: 'ابدأ الآن',
    subtitle: 'سجّل دخولك أو أنشئ حسابك للاستمتاع بجميع المزايا',
    icon: Icons.rocket_launch_outlined,
  ),
];
