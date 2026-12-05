import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

/// A modular and reusable search widget with real-time suggestions
/// Generic type T allows searching through any type of data
class SearchWithSuggestions<T> extends StatefulWidget {
  /// Hint text for the search field
  final String hint;

  /// Controller for the search field (optional)
  final TextEditingController? controller;

  /// All available items to search through
  final List<T> items;

  /// Function to extract searchable text from an item
  final String Function(T item) itemToString;

  /// Function to build each suggestion item
  final Widget Function(BuildContext context, T item, int index)
  suggestionBuilder;

  /// Callback when a suggestion is selected
  final void Function(T item)? onSuggestionSelected;

  /// Callback when search text changes
  final void Function(String query)? onSearchChanged;

  /// Maximum number of suggestions to show (0 = unlimited)
  final int maxSuggestions;

  /// Maximum height of suggestions dropdown
  final double maxSuggestionsHeight;

  /// Whether to show suggestions when field is empty
  final bool showSuggestionsWhenEmpty;

  /// Custom filter function (optional, defaults to contains)
  final bool Function(T item, String query)? customFilter;

  /// Whether to clear suggestions after selection
  final bool clearAfterSelection;

  /// Icon to show in search field
  final IconData? prefixIcon;

  /// Whether to show clear button
  final bool showClearButton;

  const SearchWithSuggestions({
    super.key,
    this.hint = 'Search...',
    this.controller,
    required this.items,
    required this.itemToString,
    required this.suggestionBuilder,
    this.onSuggestionSelected,
    this.onSearchChanged,
    this.maxSuggestions = 0,
    this.maxSuggestionsHeight = 300,
    this.showSuggestionsWhenEmpty = false,
    this.customFilter,
    this.clearAfterSelection = true,
    this.prefixIcon = Icons.search,
    this.showClearButton = true,
  });

  @override
  State<SearchWithSuggestions<T>> createState() =>
      _SearchWithSuggestionsState<T>();
}

class _SearchWithSuggestionsState<T> extends State<SearchWithSuggestions<T>> {
  late TextEditingController _controller;
  List<T> _filteredItems = [];
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _controller.addListener(_onSearchChanged);

    // Show all items initially if configured
    if (widget.showSuggestionsWhenEmpty) {
      _filteredItems = widget.items;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onSearchChanged);
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _controller.text;
    _updateSuggestions(query);
    widget.onSearchChanged?.call(query);
  }

  void _updateSuggestions(String query) {
    if (query.isEmpty && !widget.showSuggestionsWhenEmpty) {
      setState(() {
        _filteredItems = [];
        _showSuggestions = false;
      });
      return;
    }

    setState(() {
      if (query.isEmpty) {
        _filteredItems = widget.items;
      } else {
        _filteredItems = widget.items.where((item) {
          if (widget.customFilter != null) {
            return widget.customFilter!(item, query);
          }
          // Default filter: case-insensitive contains
          final itemString = widget.itemToString(item).toLowerCase();
          return itemString.contains(query.toLowerCase());
        }).toList();
      }

      // Limit suggestions if maxSuggestions is set
      if (widget.maxSuggestions > 0 &&
          _filteredItems.length > widget.maxSuggestions) {
        _filteredItems = _filteredItems.sublist(0, widget.maxSuggestions);
      }

      _showSuggestions = _filteredItems.isNotEmpty;
    });
  }

  void _onSuggestionTap(T item) {
    if (widget.clearAfterSelection) {
      setState(() {
        _showSuggestions = false;
        _filteredItems = [];
      });
    }

    widget.onSuggestionSelected?.call(item);
  }

  void _onClear() {
    _controller.clear();
    setState(() {
      _filteredItems = [];
      _showSuggestions = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Search Field
        AppInputField.search(
          hint: widget.hint,
          controller: _controller,
          onChanged: (value) => _updateSuggestions(value),
          suffixIcon: widget.showClearButton
              ? IconButton(
                  icon: const Icon(Icons.close, size: AppDimensions.iconSm),
                  onPressed: _onClear,
                  color: AppColors.inkMuted,
                )
              : null,
        ),

        // Suggestions Dropdown
        if (_showSuggestions && _filteredItems.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          AppCard.outlined(
            padding: EdgeInsets.zero,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: widget.maxSuggestionsHeight,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                itemCount: _filteredItems.length,
                separatorBuilder: (context, index) => Divider(
                  height: 1,
                  color: AppColors.border.withValues(alpha: 0.3),
                ),
                itemBuilder: (context, index) {
                  final item = _filteredItems[index];
                  return InkWell(
                    onTap: () => _onSuggestionTap(item),
                    child: widget.suggestionBuilder(context, item, index),
                  );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}
