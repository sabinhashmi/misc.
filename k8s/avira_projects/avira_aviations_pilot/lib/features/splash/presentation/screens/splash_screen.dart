import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const Duration _minSplashDuration = Duration(milliseconds: 1200);

  bool _didNavigate = false;
  bool _minDurationElapsed = false;

  @override
  void initState() {
    super.initState();
    // Floor on splash visibility so the brand animation finishes even when
    // auth resolves instantly. Ceiling is governed by authStateProvider —
    // navigation never blocks on a hard timer.
    Timer(_minSplashDuration, () {
      if (!mounted) return;
      _minDurationElapsed = true;
      _handleNavigation();
    });
  }

  void _handleNavigation() {
    if (_didNavigate || !_minDurationElapsed) return;

    final isLoading = ref.read(isAuthLoadingProvider);
    if (isLoading) return; // wait for first auth event

    final isAuth = ref.read(isAuthenticatedProvider);
    _didNavigate = true;
    if (isAuth) {
      context.go(NavigationConstants.home);
    } else {
      context.go(NavigationConstants.onboarding);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Drive navigation entirely off the auth stream — never gate on a hard
    // timer for routing correctness, only for minimum brand visibility.
    ref.listen(isAuthLoadingProvider, (previous, next) {
      if (!next) _handleNavigation();
    });

    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    return Scaffold(
      body: Container(
        // Background: deep navy solid color
        color: AppColors.primary,
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 3),

                // Concentric pulse rings + logo
                Stack(
                      alignment: Alignment.center,
                      children: [
                        // Outermost ring (furthest from logo, lowest opacity)
                        const _PulseRing(size: 280, opacity: 0.04, delay: 300),
                        const _PulseRing(size: 230, opacity: 0.07, delay: 200),
                        const _PulseRing(size: 180, opacity: 0.12, delay: 100),
                        // Innermost ring (closest to logo, highest opacity)
                        const _PulseRing(size: 130, opacity: 0.18, delay: 0),
                        // Logo circle
                        Container(
                          width: 90,
                          height: 90,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/avira_logo.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, stack) => const Icon(
                                Icons.airplanemode_active,
                                size: 52,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                    .animate()
                    .fadeIn(duration: 600.ms, curve: Curves.easeOut)
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      end: const Offset(1.0, 1.0),
                      duration: 600.ms,
                      curve: Curves.elasticOut,
                    ),

                const SizedBox(height: AppSpacing.lg),

                // Brand name
                const Text(
                      'AVIRA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 6,
                        fontFamily: 'Sora',
                      ),
                    )
                    .animate(delay: 400.ms)
                    .fadeIn(duration: 500.ms, curve: Curves.easeOut),

                const Spacer(flex: 3),

                // Loading indicator
                _LoadingDots()
                    .animate(delay: 700.ms)
                    .fadeIn(duration: 400.ms, curve: Curves.easeOut),

                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A single concentric ring that pulses (scale 0.95 → 1.0, looping).
class _PulseRing extends StatelessWidget {
  const _PulseRing({
    required this.size,
    required this.opacity,
    required this.delay,
  });

  final double size;
  final double opacity;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: opacity),
              width: 1.5,
            ),
          ),
        )
        .animate(
          onPlay: (controller) => controller.repeat(reverse: true),
          delay: Duration(milliseconds: delay),
        )
        .scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1.0, 1.0),
          duration: 2000.ms,
          curve: Curves.easeInOut,
        );
  }
}

// Simple loading dots indicator
class _LoadingDots extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        return Container(
              margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5 + (index * 0.15)),
                shape: BoxShape.circle,
              ),
            )
            .animate(onPlay: (controller) => controller.repeat(reverse: true))
            .fadeIn(
              duration: 400.ms,
              delay: Duration(milliseconds: 100 * index),
            )
            .then(delay: Duration(milliseconds: 200 * index))
            .fade(begin: 0.5, end: 1.0, duration: 400.ms);
      }),
    );
  }
}
