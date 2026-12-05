import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/suppliers/data/models/review.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avira_aviations/features/profile/data/providers/profile_provider.dart';
import 'package:avira_aviations/features/suppliers/data/providers/favorite_suppliers_provider.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

// Token aliases used frequently in this file.
const Color _kHeading = AppColors.ink;
const Color _kPrimary = AppColors.accent;
const Color _kGrey = AppColors.inkMuted;

// Hero section layout constants.
const double _kHeroHeight = 236.0;
const double _kHeroBannerHeight = 171.0;
const double _kHeroAvatarTop = 106.0;

class SupplierProfileScreen extends ConsumerStatefulWidget {
  final Supplier supplier;
  final Airport airport;

  const SupplierProfileScreen({
    super.key,
    required this.supplier,
    required this.airport,
  });

  @override
  ConsumerState<SupplierProfileScreen> createState() =>
      _SupplierProfileScreenState();
}

class _SupplierProfileScreenState extends ConsumerState<SupplierProfileScreen> {
  int? _starFilter;

  @override
  Widget build(BuildContext context) {
    final isFavorite = ref.watch(
      favoriteSuppliersProvider.select(
        (favoriteIds) => favoriteIds.contains(widget.supplier.id),
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Column(
        children: [
          _HeroSection(
            supplier: widget.supplier,
            isFavorite: isFavorite,
            onToggleFavorite: () {
              if (isFavorite) {
                ref
                    .read(favoriteSuppliersProvider.notifier)
                    .removeFavorite(widget.supplier.id);
              } else {
                ref
                    .read(favoriteSuppliersProvider.notifier)
                    .addFavorite(widget.supplier);
              }
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _NameInfoSection(
                    supplier: widget.supplier,
                    airport: widget.airport,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: AppSpacing.lg),
                        _DescriptionBlock(supplier: widget.supplier),
                        const SizedBox(height: AppSpacing.lg),
                        _HorizontalDivider(),
                        const SizedBox(height: AppSpacing.lg),
                        _ContactBlock(supplier: widget.supplier),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: AppSpacing.lg),
                        _FuelTypesBlock(supplier: widget.supplier),
                        const SizedBox(height: AppSpacing.lg),
                        _ReviewsBlock(
                          supplierId: widget.supplier.id,
                          starFilter: _starFilter,
                          onStarFilter: (v) => setState(() => _starFilter = v),
                        ),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Sticky CTA
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: SafeArea(
              top: false,
              child: AppButton.primary(
                text: 'Request Fuel',
                onPressed: () => context.push(
                  NavigationConstants.requestFuel,
                  extra: {
                    'airport': widget.airport,
                    'supplier': widget.supplier,
                  },
                ),
                isFullWidth: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Hero ─────────────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  final Supplier supplier;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  const _HeroSection({
    required this.supplier,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _kHeroHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Banner image
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: _kHeroBannerHeight,
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(
                    'assets/images/supplier_header_background.png',
                  ),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          // Gradient Overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: _kHeroBannerHeight,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.4),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Nav row
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppGlassButton(
                      icon: LucideIcons.arrowLeft,
                      onTap: context.canPop() ? () => context.pop() : null,
                      dark: true,
                      semanticsLabel: 'Back',
                    ),
                    AppGlassButton(
                      icon: isFavorite
                          ? LucideIcons.bookmarkMinus
                          : LucideIcons.bookmark,
                      onTap: onToggleFavorite,
                      dark: true,
                      semanticsLabel: isFavorite
                          ? 'Remove from favourites'
                          : 'Add to favourites',
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Centered supplier avatar
          Positioned(
            top: _kHeroAvatarTop,
            left: 0,
            right: 0,
            child: Center(
              child: Hero(
                tag: 'supplier-logo-${supplier.id}',
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                    border: Border.all(color: AppColors.white, width: 4),
                  ),
                  child: ClipOval(
                    child: supplier.logoUrl != null
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Image.network(
                              supplier.logoUrl!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) =>
                                  _AvatarFallback(name: supplier.companyName),
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.all(20),
                            child: Image.asset(
                              'assets/images/supplier_logo_detail.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  final String name;
  const _AvatarFallback({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.accent,
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: AppTextStyles.h2.copyWith(
          color: AppColors.white,
          fontSize: 28,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ─── Name + Location + Rating ─────────────────────────────────────────────────

class _NameInfoSection extends StatelessWidget {
  final Supplier supplier;
  final Airport airport;

  const _NameInfoSection({required this.supplier, required this.airport});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          Text(
            supplier.companyName,
            style: AppTextStyles.h2.copyWith(
              color: _kHeading,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(LucideIcons.mapPin, size: 16, color: _kGrey),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${airport.name} (${airport.iataCode}), ${airport.country}',
                  style: AppTextStyles.label.copyWith(color: _kGrey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                width: 1,
                height: 16,
                color: AppColors.border,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              const Icon(LucideIcons.star, size: 16, color: AppColors.warning),
              const SizedBox(width: 4),
              Text(
                '(${supplier.rating.toStringAsFixed(1)}) ${supplier.reviewCount} reviews',
                style: AppTextStyles.label.copyWith(color: _kGrey),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Description ──────────────────────────────────────────────────────────────

class _DescriptionBlock extends StatelessWidget {
  final Supplier supplier;
  const _DescriptionBlock({required this.supplier});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Description:',
          style: AppTextStyles.h3.copyWith(
            color: _kHeading,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          supplier.about,
          style: AppTextStyles.body.copyWith(color: _kGrey, height: 1.5),
        ),
      ],
    );
  }
}

class _HorizontalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: AppColors.surfaceDim);
  }
}

// ─── Contact ──────────────────────────────────────────────────────────────────

class _ContactBlock extends StatelessWidget {
  final Supplier supplier;
  const _ContactBlock({required this.supplier});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'For Contact & Inquiries',
          style: AppTextStyles.h3.copyWith(
            color: _kHeading,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            // Email icon + text
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: _kPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.mail,
                size: 18,
                color: AppColors.white,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                supplier.notes ?? 'Contact via support',
                style: AppTextStyles.label.copyWith(color: _kGrey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Phone button
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: _kPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.phone,
                size: 16,
                color: AppColors.white,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Message button
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: _kPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.messageCircle,
                size: 16,
                color: AppColors.white,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─── Fuel Types ───────────────────────────────────────────────────────────────

class _FuelTypesBlock extends ConsumerStatefulWidget {
  final Supplier supplier;
  const _FuelTypesBlock({required this.supplier});

  @override
  ConsumerState<_FuelTypesBlock> createState() => _FuelTypesBlockState();
}

class _FuelTypesBlockState extends ConsumerState<_FuelTypesBlock> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profileAsync = ref.read(pilotProfileProvider);
      profileAsync.whenData((profile) {
        final preferred = profile?.preferredFuelType;
        if (preferred == null) return;
        final fuels = widget.supplier.fuelTypesAvailable;
        final idx = fuels.indexWhere(
          (f) => f.toLowerCase() == preferred.toLowerCase(),
        );
        if (idx >= 0 && mounted) setState(() => _selectedIndex = idx);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final fuels = widget.supplier.fuelTypesAvailable;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Available Fuel Types',
          style: AppTextStyles.h3.copyWith(
            color: _kHeading,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: fuels.length,
            separatorBuilder: (_, index) =>
                const SizedBox(width: AppSpacing.sm),
            itemBuilder: (_, i) {
              final isSelected = i == _selectedIndex;
              final price =
                  '£${widget.supplier.priceForFuel(fuels[i]).toStringAsFixed(2)} / L';
              return GestureDetector(
                onTap: () => setState(() => _selectedIndex = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? _kPrimary : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    boxShadow: isSelected
                        ? null
                        : [
                            BoxShadow(
                              color: AppColors.inkSubtle.withValues(
                                alpha: 0.10,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        fuels[i],
                        style: AppTextStyles.label.copyWith(
                          color: isSelected ? AppColors.white : _kHeading,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        price,
                        style: AppTextStyles.caption.copyWith(
                          color: isSelected
                              ? AppColors.white.withValues(alpha: 0.85)
                              : _kHeading,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Reviews ──────────────────────────────────────────────────────────────────

class _ReviewsBlock extends ConsumerWidget {
  final String supplierId;
  final int? starFilter;
  final ValueChanged<int?> onStarFilter;

  const _ReviewsBlock({
    required this.supplierId,
    required this.starFilter,
    required this.onStarFilter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(reviewsForSupplierProvider(supplierId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Text(
          'User Reviews',
          style: AppTextStyles.h2.copyWith(
            color: _kHeading,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...[5, 4, 3].map(
                (star) => Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: _StarFilterChip(
                    star: star,
                    isSelected: starFilter == star,
                    onTap: () => onStarFilter(starFilter == star ? null : star),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        // Review list
        reviewsAsync.when(
          data: (reviews) {
            final filtered = starFilter == null
                ? reviews
                : reviews.where((r) => r.rating.round() == starFilter).toList();

            if (filtered.isEmpty) {
              return const AppEmptyState(
                icon: LucideIcons.messageSquare,
                title: 'No reviews yet',
                description: 'Be the first to rate this supplier',
              );
            }

            return Column(
              children: filtered.map((r) => _ReviewCard(review: r)).toList(),
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: AppLoadingIndicator()),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text(
                'Unable to load reviews',
                style: AppTextStyles.body.copyWith(color: _kGrey),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StarFilterChip extends StatelessWidget {
  final int star;
  final bool isSelected;
  final VoidCallback onTap;

  const _StarFilterChip({
    required this.star,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: isSelected ? _kPrimary : _kGrey),
          borderRadius: BorderRadius.circular(AppDimensions.radiusCircular),
          color: isSelected
              ? _kPrimary.withValues(alpha: 0.12)
              : Colors.transparent,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.star,
              size: 16,
              color: isSelected ? _kPrimary : _kGrey,
            ),
            const SizedBox(width: 4),
            Text(
              '$star',
              style: AppTextStyles.label.copyWith(
                color: isSelected ? _kPrimary : _kGrey,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Reviewer row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _kPrimary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  review.authorInitials,
                  style: AppTextStyles.label.copyWith(
                    color: _kPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name + time
                    Row(
                      children: [
                        Text(
                          review.author,
                          style: AppTextStyles.body.copyWith(
                            color: _kHeading,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          review.timeAgo,
                          style: AppTextStyles.label.copyWith(
                            color: _kGrey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Comment
                    Text(
                      review.comment,
                      style: AppTextStyles.body.copyWith(
                        color: _kGrey,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // Star rating row
                    Row(
                      children: [
                        Row(
                          children: List.generate(5, (i) {
                            return Icon(
                              LucideIcons.star,
                              size: 20,
                              color: i < review.rating.round()
                                  ? AppColors.warning
                                  : AppColors.border,
                            );
                          }),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          review.rating.toStringAsFixed(1),
                          style: AppTextStyles.label.copyWith(
                            color: _kHeading,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Separator
          Container(height: 1, color: AppColors.surfaceDim),
        ],
      ),
    );
  }
}
