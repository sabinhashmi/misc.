import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:avira_aviations/features/suppliers/presentation/widgets/airport_search_field.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

class AirportListView extends ConsumerStatefulWidget {
  const AirportListView({super.key});

  @override
  ConsumerState<AirportListView> createState() => _AirportListViewState();
}

class _AirportListViewState extends ConsumerState<AirportListView> {
  final TextEditingController _searchController = TextEditingController();
  List<Airport>? _filteredAirports;
  String? _lastAirportsHash;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateToSuppliers(Airport airport) {
    context.push(
      NavigationConstants.airportsList,
      extra: {'airportName': airport.name, 'airportCode': airport.code},
    );
  }

  @override
  Widget build(BuildContext context) {
    final airportsAsync = ref.watch(airportsProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: airportsAsync.when(
        data: (airports) {
          final currentHash = airports.map((a) => a.code).join(',');
          if (_lastAirportsHash != currentHash) {
            _lastAirportsHash = currentHash;
            if (_searchController.text.isEmpty) {
              _filteredAirports = airports;
            }
          }
          return Column(
            children: [
              // ── Hero Header ──────────────────────────────────────────
              _SelectAirportHeader(
                onMapTap: () =>
                    context.push(NavigationConstants.airportsMapView),
                isMapView: false,
              ),

              // ── Search Bar ───────────────────────────────────────────
              _SearchBar(
                controller: _searchController,
                airports: airports,
                onSuggestionSelected: _navigateToSuppliers,
                onSearchChanged: (query) async {
                  if (query.isEmpty) {
                    setState(() => _filteredAirports = airports);
                  } else {
                    final results = await ref
                        .read(fuelSupplierRepositoryProvider)
                        .searchAirports(query);
                    setState(() => _filteredAirports = results);
                  }
                },
              ),

              // ── Airport List ──────────────────────────────────────────
              Expanded(
                child: (_filteredAirports?.isEmpty ?? true)
                    ? AppEmptyState(
                        icon: LucideIcons.searchX,
                        title: 'No Airports Found',
                        description: 'Try a different name or IATA code',
                        action: _searchController.text.isNotEmpty
                            ? AppButton.outline(
                                text: 'Clear Search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _filteredAirports = airports);
                                },
                              )
                            : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                        itemCount: _filteredAirports!.length,
                        itemBuilder: (context, index) {
                          final airport = _filteredAirports![index];
                          return _AirportListTile(
                                airport: airport,
                                onTap: () => _navigateToSuppliers(airport),
                              )
                              .animate(
                                delay: Duration(milliseconds: index * 40),
                              )
                              .fadeIn(duration: 200.ms)
                              .slideY(
                                begin: 0.04,
                                end: 0,
                                duration: 200.ms,
                                curve: Curves.easeOut,
                              );
                        },
                      ),
              ),
            ],
          );
        },
        loading: () => Column(
          children: [
            _SelectAirportHeader(onMapTap: () {}, isMapView: false),
            Expanded(child: _LoadingSkeleton()),
          ],
        ),
        error: (_, _) => Column(
          children: [
            _SelectAirportHeader(onMapTap: () {}, isMapView: false),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.errorTint,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusLg,
                        ),
                      ),
                      child: const Icon(
                        LucideIcons.alertCircle,
                        size: 36,
                        color: AppColors.error,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Could not load airports', style: AppTextStyles.h3),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Check your connection and try again',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Airport List Tile ────────────────────────────────────────────────────────

class _AirportListTile extends StatelessWidget {
  final Airport airport;
  final VoidCallback onTap;

  const _AirportListTile({required this.airport, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: AppColors.surface,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  // 44×44 primary circle with plane icon
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.plane,
                      size: 20,
                      color: AppColors.onPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  // Full airport name (top) + IATA code and location (below)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          airport.name,
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: AppColors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${airport.iataCode} - ${airport.city}, ${airport.country}',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 13,
                            color: AppColors.inkMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Chevron right
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: AppColors.inkSubtle,
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
      ],
    );
  }
}

// ─── Search Bar ───────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final List<Airport> airports;
  final void Function(Airport) onSuggestionSelected;
  final void Function(String) onSearchChanged;

  const _SearchBar({
    required this.controller,
    required this.airports,
    required this.onSuggestionSelected,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: AirportSearchField<Airport>(
          hint: 'Search airports...',
          controller: controller,
          items: airports,
          itemToString: (a) => '${a.name} ${a.code} ${a.location}',
          maxSuggestions: 5,
          maxSuggestionsHeight: 250,
          prefixIcon: LucideIcons.search,
          customFilter: (airport, query) {
            final q = query.toLowerCase();
            return airport.name.toLowerCase().contains(q) ||
                airport.code.toLowerCase().contains(q) ||
                airport.location.toLowerCase().contains(q);
          },
          suggestionBuilder: (context, airport, _) => ListTile(
            dense: true,
            leading: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.planeTakeoff,
                size: 16,
                color: AppColors.onPrimary,
              ),
            ),
            title: Text(airport.name, style: AppTextStyles.body),
            subtitle: Text(
              '${airport.city}, ${airport.country}',
              style: AppTextStyles.caption,
            ),
          ),
          onSuggestionSelected: onSuggestionSelected,
          onSearchChanged: onSearchChanged,
        ),
      ),
    );
  }
}

// ─── Select Airport Header ────────────────────────────────────────────────────

class _SelectAirportHeader extends StatelessWidget {
  final VoidCallback onMapTap;
  final bool isMapView;

  const _SelectAirportHeader({required this.onMapTap, required this.isMapView});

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
                    isActive: !isMapView,
                    onTap: isMapView ? () => context.pop() : () {},
                  ),
                ),
                Expanded(
                  child: _ToggleTab(
                    label: 'Map',
                    isActive: isMapView,
                    onTap: !isMapView ? onMapTap : () {},
                  ),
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

// ─── Loading Skeleton ─────────────────────────────────────────────────────────

class _LoadingSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      itemCount: 8,
      itemBuilder: (_, _) => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            AppSkeleton(
              width: 48,
              height: 48,
              borderRadius: AppDimensions.radiusCircular,
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSkeleton(
                    width: double.infinity,
                    height: 14,
                    borderRadius: AppDimensions.radiusSm,
                  ),
                  SizedBox(height: 6),
                  AppSkeleton(
                    width: 60,
                    height: 12,
                    borderRadius: AppDimensions.radiusSm,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
