import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// A slide-in side panel drawer that overlays from the right.
///
/// Backdrop tap and the close button both invoke [onClose]. Wrap the drawer
/// in a [Stack] at the screen level and toggle [isOpen] with setState.
///
/// Usage:
/// ```dart
/// DSDrawer(
///   isOpen: _detailOpen,
///   onClose: () => setState(() => _detailOpen = false),
///   title: 'Order Details',
///   width: 480,
///   actions: [
///     DSButton(label: 'Accept', onPressed: _accept),
///   ],
///   child: OrderDetailContent(order: _selected),
/// )
/// ```
class DSDrawer extends StatelessWidget {
  const DSDrawer({
    super.key,
    required this.isOpen,
    required this.onClose,
    required this.title,
    required this.child,
    this.width = 480,
    this.actions,
  });

  final bool isOpen;
  final VoidCallback onClose;
  final String title;
  final Widget child;
  final double width;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    if (!isOpen) return const SizedBox.shrink();

    return Stack(
      children: [
        // ----- Backdrop -----
        Positioned.fill(
          child: GestureDetector(
            onTap: onClose,
            child: const ColoredBox(color: AppColors.overlayScrim),
          ).animate().fadeIn(duration: 200.ms),
        ),

        // ----- Drawer panel -----
        Positioned(
          top: 0,
          right: 0,
          bottom: 0,
          width: width,
          child:
              Material(
                color: Colors.transparent,
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceElevated,
                    border: Border(
                      left: BorderSide(color: AppColors.border, width: 1),
                    ),
                    boxShadow: AppShadows.modal,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ----- Header -----
                      _DrawerHeader(
                        title: title,
                        onClose: onClose,
                        actions: actions,
                      ),

                      // ----- Body -----
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate().slideX(
                begin: 1,
                end: 0,
                duration: 280.ms,
                curve: Curves.easeOutCubic,
              ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Drawer header
// -----------------------------------------------------------------------------
class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({
    required this.title,
    required this.onClose,
    this.actions,
  });

  final String title;
  final VoidCallback onClose;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Row(
        children: [
          // Close button
          GestureDetector(
            onTap: onClose,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.tag),
                border: Border.all(color: AppColors.border, width: 1),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 16,
                color: AppColors.inkMuted,
              ),
            ),
          ),

          const SizedBox(width: AppSpacing.sm),

          // Title
          Expanded(child: Text(title, style: AppTypography.subheading)),

          // Actions
          if (actions != null && actions!.isNotEmpty)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < actions!.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.xs),
                  actions![i],
                ],
              ],
            ),
        ],
      ),
    );
  }
}
