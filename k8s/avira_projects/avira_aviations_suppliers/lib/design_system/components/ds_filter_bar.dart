import 'package:flutter/material.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// A horizontal search + filter bar for list/table screens.
///
/// Contains:
///   - A search field with search icon
///   - Toggleable status filter pills
///   - A [trailing] slot for extra actions (e.g. export button)
///   - A clear button when any filter is active
///
/// Usage:
/// ```dart
/// DSFilterBar(
///   searchHint: 'Search orders…',
///   onSearch: _onSearch,
///   statusOptions: ['Pending', 'In Progress', 'Completed'],
///   selectedStatuses: _selected,
///   onStatusToggle: _toggle,
///   onClear: _clear,
/// )
/// ```
class DSFilterBar extends StatefulWidget {
  const DSFilterBar({
    super.key,
    this.searchHint = 'Search…',
    this.onSearch,
    this.statusOptions,
    this.selectedStatuses,
    this.onStatusToggle,
    this.trailing,
    this.onClear,
  });

  final String searchHint;
  final ValueChanged<String>? onSearch;
  final List<String>? statusOptions;
  final List<String>? selectedStatuses;
  final Function(String)? onStatusToggle;
  final Widget? trailing;
  final VoidCallback? onClear;

  @override
  State<DSFilterBar> createState() => _DSFilterBarState();
}

class _DSFilterBarState extends State<DSFilterBar> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters {
    final hasQuery = _query.isNotEmpty;
    final hasStatus =
        widget.selectedStatuses != null && widget.selectedStatuses!.isNotEmpty;
    return hasQuery || hasStatus;
  }

  void _clear() {
    setState(() {
      _searchCtrl.clear();
      _query = '';
    });
    widget.onSearch?.call('');
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // ----- Search input -----
          SizedBox(
            width: 260,
            height: 36,
            child: _CompactSearch(
              controller: _searchCtrl,
              hint: widget.searchHint,
              onChanged: (v) {
                setState(() => _query = v);
                widget.onSearch?.call(v);
              },
            ),
          ),

          // ----- Status filter pills -----
          if (widget.statusOptions != null &&
              widget.statusOptions!.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.xs),
            const _Divider(),
            const SizedBox(width: AppSpacing.xs),
            ...widget.statusOptions!.map((status) {
              final isSelected =
                  widget.selectedStatuses?.contains(status) ?? false;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xxs),
                child: _FilterPill(
                  label: status,
                  isSelected: isSelected,
                  onTap: () => widget.onStatusToggle?.call(status),
                ),
              );
            }),
          ],

          // ----- Clear button -----
          if (_hasActiveFilters) ...[
            const SizedBox(width: AppSpacing.xs),
            GestureDetector(
              onTap: _clear,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(
                  'Clear',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],

          // ----- Trailing slot -----
          if (widget.trailing != null) ...[
            const SizedBox(width: AppSpacing.xs),
            const _Divider(),
            const SizedBox(width: AppSpacing.xs),
            widget.trailing!,
          ],
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Compact search field
// -----------------------------------------------------------------------------
class _CompactSearch extends StatelessWidget {
  const _CompactSearch({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.tag),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Icon(
              Icons.search_rounded,
              size: 16,
              color: AppColors.inkSubtle,
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: AppTypography.body.copyWith(fontSize: 13),
              cursorColor: AppColors.accent,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppTypography.caption.copyWith(
                  color: AppColors.inkSubtle,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Filter pill
// -----------------------------------------------------------------------------
class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentSubtle : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: isSelected ? AppColors.accent : AppColors.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: isSelected ? AppColors.accent : AppColors.inkMuted,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Vertical divider
// -----------------------------------------------------------------------------
class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 20, color: AppColors.border);
  }
}
