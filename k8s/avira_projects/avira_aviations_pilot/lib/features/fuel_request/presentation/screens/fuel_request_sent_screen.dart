import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

class FuelRequestSentScreen extends StatefulWidget {
  final String referenceCode;
  final String orderId;
  final String supplierName;
  final String airportName;

  const FuelRequestSentScreen({
    super.key,
    required this.referenceCode,
    required this.orderId,
    required this.supplierName,
    required this.airportName,
  });

  @override
  State<FuelRequestSentScreen> createState() => _FuelRequestSentScreenState();
}

class _FuelRequestSentScreenState extends State<FuelRequestSentScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _checkAnimation;
  late Animation<double> _contentAnimation;

  bool _codeCopied = false;

  static const Color _ctaColor = AppColors.success;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.55, curve: Curves.elasticOut),
      ),
    );

    _checkAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 0.75, curve: Curves.easeOut),
      ),
    );

    _contentAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
      ),
    );

    _controller.forward();
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _copyReferenceCode() {
    Clipboard.setData(ClipboardData(text: widget.referenceCode));
    setState(() => _codeCopied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _codeCopied = false);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reference code copied'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Column(
        children: [
          // Centred success content
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: [
                    const SizedBox(height: 80.0),

                    // Animated success indicator
                    Center(
                      child: ScaleTransition(
                        scale: _scaleAnimation,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 240,
                              height: 240,
                              decoration: BoxDecoration(
                                color: _ctaColor.withValues(alpha: 0.16),
                                shape: BoxShape.circle,
                              ),
                            ),
                            Container(
                              width: 170,
                              height: 170,
                              decoration: const BoxDecoration(
                                color: _ctaColor,
                                shape: BoxShape.circle,
                              ),
                              child: FadeTransition(
                                opacity: _checkAnimation,
                                child: const Icon(
                                  LucideIcons.check,
                                  color: Colors.white,
                                  size: 72,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    FadeTransition(
                      opacity: _contentAnimation,
                      child: Column(
                        children: [
                          Text(
                            'Request Sent!',
                            style: AppTextStyles.h2.copyWith(
                              fontSize: 32,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            child: Text(
                              'Your fuel request has been sent to '
                              '${widget.supplierName} at ${widget.airportName}. '
                              "You'll be notified once they accept.",
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.inkMuted,
                                height: 1.6,
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),

                          // Reference code box — only shown if we have a code
                          if (widget.referenceCode.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xl),
                            _ReferenceCodeBox(
                              referenceCode: widget.referenceCode,
                              copied: _codeCopied,
                              onCopy: _copyReferenceCode,
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 80.0),
                  ],
                ),
              ),
            ),
          ),

          // Bottom action buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              children: [
                AppButton.primary(
                  onPressed: () => context.go(
                    NavigationConstants.trackOrder,
                    extra: {'orderId': widget.orderId},
                  ),
                  icon: const Icon(LucideIcons.target, size: 18),
                  text: 'Track Order',
                  isFullWidth: true,
                  size: AppButtonSize.large,
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton.outline(
                  text: 'Back to Home',
                  onPressed: () => context.go(NavigationConstants.home),
                  isFullWidth: true,
                  size: AppButtonSize.large,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Reference Code Box ───────────────────────────────────────────────────────

class _ReferenceCodeBox extends StatelessWidget {
  final String referenceCode;
  final bool copied;
  final VoidCallback onCopy;

  const _ReferenceCodeBox({
    required this.referenceCode,
    required this.copied,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.brandTint,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            'ORDER REFERENCE',
            style: AppTextStyles.label.copyWith(
              fontSize: 10,
              letterSpacing: 1.2,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  referenceCode,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    letterSpacing: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              GestureDetector(
                onTap: onCopy,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    copied ? LucideIcons.checkCircle : LucideIcons.copy,
                    key: ValueKey(copied),
                    size: 20,
                    color: copied ? AppColors.success : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Save this for your records',
            style: AppTextStyles.caption.copyWith(color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}
