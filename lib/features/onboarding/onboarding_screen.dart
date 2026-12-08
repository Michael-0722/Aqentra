import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/verified_badge.dart';
import '../../state/app_state.dart';

class OnboardingScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const OnboardingScreen({super.key, this.onNavigate});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  void _onSkip() {
    _finishOnboarding('/login');
  }

  void _onGetStarted() {
    _finishOnboarding('/register');
  }

  void _onNext() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _onGetStarted();
    }
  }

  void _finishOnboarding(String targetRoute) {
    final appState = AqentraScope.of(context);
    appState.hasSeenOnboarding = true;

    if (widget.onNavigate != null) {
      widget.onNavigate!(targetRoute);
    } else {
      Navigator.of(context).pushReplacementNamed(targetRoute);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Centered Dot Indicators
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (index) {
                  final isActive = index == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: isActive ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isActive ? AppColors.blurple : AppColors.slateLight,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),

            // PageView
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                children: [
                  _buildSlide(
                    headline: 'Ask anything, learn faster',
                    subtitle:
                        'Stuck on complex problem sets or lecture proofs? Post questions and get clear, peer-tested answers from classmates.',
                    illustration: _buildSlide1Illustration(),
                  ),
                  _buildSlide(
                    headline: 'Get tutored by real peers',
                    subtitle:
                        'Book 1-on-1 sessions with top campus tutors who aced the exact same courses and understand your syllabus.',
                    illustration: _buildSlide2Illustration(),
                  ),
                  _buildSlide(
                    headline: 'Build your campus rep',
                    subtitle:
                        'Earn XP, unlock verified tutor badges, maintain study streaks, and climb campus leaderboards.',
                    illustration: _buildSlide3Illustration(),
                  ),
                ],
              ),
            ),

            // Bottom action button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: _currentPage == 2
                  ? AqentraButton(
                      label: 'Get Started →',
                      variant: ButtonVariant.primary,
                      isFullWidth: true,
                      onPressed: _onGetStarted,
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AqentraButton(
                          label: 'Skip',
                          variant: ButtonVariant.ghost,
                          isTactile: false,
                          onPressed: _onSkip,
                        ),
                        AqentraButton(
                          label: 'Next →',
                          variant: ButtonVariant.primary,
                          onPressed: _onNext,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlide({
    required String headline,
    required String subtitle,
    required Widget illustration,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          illustration,
          const SizedBox(height: 36),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: AppTypography.displayLarge.copyWith(fontSize: 26),
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.slate,
              fontSize: 15,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide1Illustration() {
    return Container(
      width: 220,
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.blurpleLight,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.blurple.withValues(alpha: 0.2), width: 1.5),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              color: AppColors.blurple,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.question_answer_rounded,
              size: 56,
              color: Colors.white,
            ),
          ),
          Positioned(
            top: 24,
            right: 28,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Text('💬 Q&A', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide2Illustration() {
    return Container(
      width: 220,
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.emeraldLight,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.emerald.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppColors.blurple,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person_rounded, size: 40, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      color: AppColors.emerald,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.school_rounded, size: 38, color: Colors.white),
                  ),
                  const Positioned(
                    right: -2,
                    top: -2,
                    child: VerifiedBadge(size: 22),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSlide3Illustration() {
    return Container(
      width: 260,
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.amberLight,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('🔥', style: TextStyle(fontSize: 13)),
                    SizedBox(width: 4),
                    Text('5 Streak', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppColors.coral)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('⭐', style: TextStyle(fontSize: 13)),
                    SizedBox(width: 4),
                    Text('420 XP', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppColors.amberDark)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: 140,
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.slateLight,
              borderRadius: BorderRadius.circular(5),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.72,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.amber,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
