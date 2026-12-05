import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/suppliers/presentation/widgets/supplier_card.dart';

// Token aliases used frequently in this file.
const Color _heading = AppColors.ink;
const Color _grey = AppColors.inkMuted;
const Color _stroke = AppColors.border;

class SupplierListScreen extends ConsumerWidget {
  final String airportName;
  final String airportCode;

  const SupplierListScreen({
    super.key,
    required this.airportName,
    required this.airportCode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suppliersAsync = ref.watch(suppliersForAirportProvider(airportCode));
    final airportAsync = ref.watch(airportByCodeProvider(airportCode));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: suppliersAsync.when(
        data: (suppliers) =>
            _buildContent(context, suppliers, airportAsync.value),
        loading: () => _buildLoading(context),
        error: (_, _) => _buildError(context),
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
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
                onTap: () => context.pop(),
                semanticsLabel: 'Back',
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '$airportName ($airportCode)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    // Step indicator
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Step 2 of 3',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AppGlassButton(
                icon: LucideIcons.slidersHorizontal,
                onTap: () {},
                semanticsLabel: 'Filter',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── States ──────────────────────────────────────────────────────────────────

  Widget _buildContent(
    BuildContext context,
    List<Supplier> suppliers,
    Airport? airport,
  ) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildHeader(context)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AirportContextCard(
                  airportName: airportName,
                  airportCode: airportCode,
                  airport: airport,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Available Suppliers at $airportCode',
                  style: AppTextStyles.h3.copyWith(color: _heading),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ),
        if (suppliers.isEmpty)
          SliverFillRemaining(hasScrollBody: false, child: _buildEmptyState())
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.xxl,
            ),
            sliver: SliverList.separated(
              itemCount: suppliers.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) =>
                  SupplierCard(supplier: suppliers[index], airport: airport)
                      .animate(delay: Duration(milliseconds: index * 40))
                      .fadeIn(duration: 200.ms)
                      .slideY(
                        begin: 0.05,
                        end: 0,
                        duration: 200.ms,
                        curve: Curves.easeOut,
                      ),
            ),
          ),
      ],
    );
  }

  Widget _buildLoading(BuildContext context) {
    return Column(
      children: [
        _buildHeader(context),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (_, _) => const SupplierCardSkeleton(),
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context) {
    return Column(
      children: [
        _buildHeader(context),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.errorTint,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusLg,
                      ),
                    ),
                    child: const Icon(
                      LucideIcons.alertCircle,
                      size: 30,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Could not load suppliers', style: AppTextStyles.h3),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                LucideIcons.fuel,
                size: AppIconSize.xl,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('No Suppliers Available', style: AppTextStyles.h3),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Check back soon for available fuel suppliers at $airportName.',
              style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Airport Context Card ─────────────────────────────────────────────────────

class _AirportContextCard extends StatelessWidget {
  final String airportName;
  final String airportCode;
  final Airport? airport;

  const _AirportContextCard({
    required this.airportName,
    required this.airportCode,
    this.airport,
  });

  @override
  Widget build(BuildContext context) {
    final airport = this.airport; // local for null promotion
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: ClipOval(
                  child: Image.network(
                    airport?.backgroundImage ??
                        'https://images.unsplash.com/photo-1542296332-2e4473faf563',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.surfaceDim,
                      child: const Icon(
                        LucideIcons.plane,
                        color: AppColors.inkMuted,
                        size: AppIconSize.lg,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '$airportName ($airportCode)',
                  style: AppTextStyles.h3.copyWith(color: _heading),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(height: 1, color: _stroke),
          ),
          Row(
            children: [
              const Icon(LucideIcons.building2, size: 16, color: _grey),
              const SizedBox(width: 6),
              Text(
                airport?.city ?? '—',
                style: AppTextStyles.caption.copyWith(color: _grey),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                width: 1,
                height: 14,
                color: _stroke,
              ),
              const Icon(LucideIcons.flag, size: 16, color: _grey),
              const SizedBox(width: 6),
              Text(
                airport?.country ?? '—',
                style: AppTextStyles.caption.copyWith(color: _grey),
              ),
              if (airport != null && airport.terminals.isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  width: 1,
                  height: 14,
                  color: _stroke,
                ),
                const Icon(LucideIcons.doorOpen, size: 16, color: _grey),
                const SizedBox(width: 6),
                Text(
                  '${airport.terminals.length} terminal${airport.terminals.length > 1 ? 's' : ''}',
                  style: AppTextStyles.caption.copyWith(color: _grey),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
