import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Widgets/AppButton.dart';
import '../Core/Routing/RouteNames.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;

  List<_OnboardData> _pagesFor(BuildContext context) => [
    _OnboardData(
      icon: Icons.camera_alt_outlined,
      title: context.l10n('Detect Wheat Diseases', 'گندم کی بیماریوں کی شناخت کریں'),
      description: context.l10n(
        'Capture a crop image and receive guidance.',
        'فصل کی تصویر کھینچیں اور فوری رہنمائی حاصل کریں۔',
      ),
    ),
    _OnboardData(
      icon: Icons.trending_up,
      title: context.l10n('Compare Mandi Rates', 'منڈی کے نرخوں کا موازنہ کریں'),
      description: context.l10n(
        'View crop prices across different cities.',
        'مختلف شہروں میں فصلوں کے تازہ نرخ دیکھیں۔',
      ),
    ),
    _OnboardData(
      icon: Icons.storefront_outlined,
      title: context.l10n('Buy and Sell Directly', 'براہِ راست خرید و فروخت کریں'),
      description: context.l10n(
        'Connect farmers and buyers in one marketplace.',
        'کسانوں اور خریداروں کو ایک ہی منڈی میں جوڑیں۔',
      ),
    ),
  ];

  void _next(int count) {
    if (_currentPage == count - 1) {
      Navigator.of(context).pushReplacementNamed(RouteNames.login);
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pagesFor(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const LanguageToggleButton(compact: true),
                  TextButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pushReplacementNamed(RouteNames.login),
                    child: Text(context.l10n('Skip', 'چھوڑیں')),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (context, index) {
                  final page = pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 70,
                          backgroundColor: AppColors.primaryLight,
                          child: Icon(
                            page.icon,
                            size: 64,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          page.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SmoothPageIndicator(
              controller: _controller,
              count: pages.length,
              effect: const ExpandingDotsEffect(
                activeDotColor: AppColors.primary,
                dotColor: AppColors.border,
                dotHeight: 8,
                dotWidth: 8,
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AppButton(
                label: _currentPage == pages.length - 1
                    ? context.l10n('Get Started', 'شروع کریں')
                    : context.l10n('Next', 'اگلا'),
                onPressed: () => _next(pages.length),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _OnboardData {
  final IconData icon;
  final String title;
  final String description;
  const _OnboardData({
    required this.icon,
    required this.title,
    required this.description,
  });
}
