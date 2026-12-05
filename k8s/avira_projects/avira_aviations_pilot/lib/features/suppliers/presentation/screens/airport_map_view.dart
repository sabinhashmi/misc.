import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:avira_aviations/features/suppliers/presentation/widgets/airport_card.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

class AirportMapView extends ConsumerStatefulWidget {
  const AirportMapView({super.key});

  @override
  ConsumerState<AirportMapView> createState() => _AirportMapViewState();
}

class _AirportMapViewState extends ConsumerState<AirportMapView> {
  void _navigateToSupplier(Airport airport) {
    context.push(
      NavigationConstants.airportsList,
      extra: {'airportName': airport.name, 'airportCode': airport.code},
    );
  }

  @override
  Widget build(BuildContext context) {
    final airportsAsync = ref.watch(airportsProvider);
    final screenHeight = MediaQuery.of(context).size.height;
    // Sheet initial fraction: 0.38 of available body height
    const sheetInitialFraction = 0.38;
    final buttonBottomOffset = screenHeight * sheetInitialFraction + 16;

    return airportsAsync.when(
      data: (airports) {
        return Stack(
          children: [
            // ── Map background ─────────────────────────────────────────
            Positioned.fill(child: _MapBackground(airports: airports)),

            // ── Bottom sheet ───────────────────────────────────────────
            DraggableScrollableSheet(
              initialChildSize: sheetInitialFraction,
              minChildSize: 0.18,
              maxChildSize: 0.88,
              snap: true,
              snapSizes: const [0.18, sheetInitialFraction, 0.88],
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(40),
                      topRight: Radius.circular(40),
                    ),
                  ),
                  child: ListView(
                    controller: scrollController,
                    padding: EdgeInsets.zero,
                    children: [
                      // Handle bar
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: Container(
                            width: 81,
                            height: 5,
                            decoration: BoxDecoration(
                              color: AppColors.border,
                              borderRadius: BorderRadius.circular(100),
                            ),
                          ),
                        ),
                      ),

                      // Airport cards
                      ...airports.map(
                        (airport) => Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            0,
                            AppSpacing.md,
                            AppSpacing.md,
                          ),
                          child: AirportCard(
                            airport: airport,
                            onTap: () => _navigateToSupplier(airport),
                          ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                );
              },
            ),

            // ── "List View" floating button ────────────────────────────
            Positioned(
              bottom: buttonBottomOffset,
              left: 0,
              right: 0,
              child: Center(
                child: _FloatingNavButton(
                  label: 'List View',
                  icon: LucideIcons.list,
                  onTap: () => context.pop(),
                ),
              ),
            ),

            // ── Overlay header ─────────────────────────────────────────
            Positioned(top: 0, left: 0, right: 0, child: _MapOverlayHeader()),
          ],
        );
      },
      loading: () => const Center(child: AppLoadingIndicator()),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.errorTint,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              ),
              child: const Icon(
                LucideIcons.alertCircle,
                size: 36,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Could not load airports', style: AppTextStyles.h3),
          ],
        ),
      ),
    );
  }
}

// ─── Map Background ───────────────────────────────────────────────────────────

class _MapBackground extends StatelessWidget {
  final List<Airport> airports;

  const _MapBackground({required this.airports});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Map image or gradient fallback
        Positioned.fill(
          child: Image.asset(
            'assets/images/map_view_background.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.brand.withValues(alpha: 0.08),
                    AppColors.canvas,
                  ],
                ),
              ),
              child: const Center(
                child: Icon(
                  LucideIcons.map,
                  size: 80,
                  color: AppColors.inkMuted,
                ),
              ),
            ),
          ),
        ),

        // Location pin markers (illustrative)
        if (airports.isNotEmpty)
          Positioned(
            top: MediaQuery.of(context).size.height * 0.22,
            left: MediaQuery.of(context).size.width * 0.45,
            child: _LocationPin(),
          ),
      ],
    );
  }
}

// ─── Location Pin ─────────────────────────────────────────────────────────────

class _LocationPin extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: AppColors.coral,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(LucideIcons.plane, size: 16, color: Colors.white),
        ),
        Container(width: 2, height: 8, color: AppColors.coral),
      ],
    );
  }
}

// ─── Overlay Header ───────────────────────────────────────────────────────────

class _MapOverlayHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + AppSpacing.md,
        left: AppSpacing.md,
        right: AppSpacing.md,
        bottom: AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandGradientStart, AppColors.brandGradientEnd],
        ),
        image: DecorationImage(
          image: AssetImage('assets/images/app_bar_background-566ec7.png'),
          fit: BoxFit.cover,
          opacity: 0.15,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(AppDimensions.radiusXl),
          bottomRight: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              AppGlassButton(
                icon: LucideIcons.arrowLeft,
                onTap: context.canPop() ? () => context.pop() : null,
                semanticsLabel: 'Back',
              ),
              const Expanded(
                child: Text(
                  'Select Airport',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 48), // Spacer to balance back button
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          // Toggle List/Map
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ToggleTab(
                    label: 'List',
                    isActive: false,
                    onTap: () => context.pop(),
                  ),
                ),
                Expanded(
                  child: _ToggleTab(label: 'Map', isActive: true, onTap: () {}),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleTab extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _ToggleTab({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd - 2),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(
            color: isActive ? AppColors.primary : Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ─── Floating Nav Button ──────────────────────────────────────────────────────

class _FloatingNavButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _FloatingNavButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.24),
              blurRadius: 39,
              offset: const Offset(7, 7),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: Colors.white),
            const SizedBox(width: AppSpacing.md),
            Text(
              label,
              style: AppTextStyles.body.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
