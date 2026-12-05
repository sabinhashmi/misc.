import 'package:flutter/material.dart';

/// Animated counter that counts up from 0 to a target value.
/// Used for KPI metrics and other numeric displays.
///
/// Usage:
/// ```dart
/// DSAnimatedCounter(
///   target: 1234,
///   prefix: '£',
///   duration: const Duration(milliseconds: 1200),
/// )
/// ```
class DSAnimatedCounter extends StatefulWidget {
  const DSAnimatedCounter({
    super.key,
    required this.target,
    this.prefix = '',
    this.suffix = '',
    this.duration = const Duration(milliseconds: 1200),
    this.style,
    this.intOnly = false,
  });

  /// The target number to count up to.
  final num target;

  /// Optional prefix (e.g., '£', '$').
  final String prefix;

  /// Optional suffix (e.g., '%', ' orders').
  final String suffix;

  /// Duration of the count-up animation.
  final Duration duration;

  /// Text style for the number. Defaults to displayXl.
  final TextStyle? style;

  /// If true, only displays integer part.
  final bool intOnly;

  @override
  State<DSAnimatedCounter> createState() => _DSAnimatedCounterState();
}

class _DSAnimatedCounterState extends State<DSAnimatedCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);

    _animation = Tween<double>(
      begin: 0,
      end: widget.target.toDouble(),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatNumber(double value) {
    if (widget.intOnly) {
      return value.toInt().toString();
    }

    // Format with thousand separators
    final isDecimal =
        !value.toString().endsWith('.0') && value != value.toInt();
    if (isDecimal) {
      return value.toStringAsFixed(2);
    }
    return value.toInt().toString();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final value = _animation.value;
        return Text(
          '${widget.prefix}${_formatNumber(value)}${widget.suffix}',
          style: widget.style,
        );
      },
    );
  }
}

