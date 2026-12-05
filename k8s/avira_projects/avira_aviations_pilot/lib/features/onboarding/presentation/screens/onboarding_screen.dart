import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:flutter/material.dart';
import 'package:avira_aviations/features/onboarding/presentation/screens/onboarding_page_1.dart';
import 'package:avira_aviations/features/onboarding/presentation/screens/onboarding_page_2.dart';
import 'package:avira_aviations/features/onboarding/presentation/screens/onboarding_page_3.dart';
import 'package:go_router/go_router.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 3;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
  }

  void _skipOnboarding() {
    _pageController.animateToPage(
      _totalPages - 1,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _navigateToNextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    } else {
      context.go(NavigationConstants.signup);
    }
  }

  void _navigateToPreviousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Main content with PageView
          PageView(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            physics: const BouncingScrollPhysics(),
            children: [
              OnboardingPage1(
                onNext: _navigateToNextPage,
                onPrevious: null,
                isLastPage: false,
              ),
              OnboardingPage2(
                onNext: _navigateToNextPage,
                onPrevious: _navigateToPreviousPage,
                isLastPage: false,
              ),
              OnboardingPage3(
                onNext: _navigateToNextPage,
                onPrevious: _navigateToPreviousPage,
                isLastPage: true,
              ),
            ],
          ),

          // Skip Button (top right, shown on pages 1 and 2 only)
          if (_currentPage < _totalPages - 1)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              right: 16,
              child: TextButton(
                onPressed: _skipOnboarding,
                child: Text(
                  'Skip',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.inkMuted,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
