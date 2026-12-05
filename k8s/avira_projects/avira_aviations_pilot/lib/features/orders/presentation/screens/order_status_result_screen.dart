import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

class OrderStatusResultScreen extends StatelessWidget {
  final String status; // 'accepted', 'rejected', 'completed'
  final String? supplierName;
  final String? orderId;

  const OrderStatusResultScreen({
    super.key,
    required this.status,
    this.supplierName,
    this.orderId,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAccepted = status == 'accepted';
    final bool isRejected = status == 'rejected';
    final bool isCompleted = status == 'completed';

    final Color primaryColor = isAccepted
        ? AppColors.primary
        : isRejected
        ? AppColors.error
        : AppColors.success;

    final IconData icon = isRejected ? LucideIcons.x : LucideIcons.check;

    final String title = isAccepted
        ? 'Order Accepted'
        : isRejected
        ? 'Order Rejected'
        : 'Fueling Complete';

    final String message = isAccepted
        ? 'Your fuel request has been accepted by ${supplierName ?? 'the supplier'}. Fueling will begin shortly.'
        : isRejected
        ? "We're sorry, your order has been rejected by ${supplierName ?? 'the supplier'}. Try another supplier."
        : 'Your aircraft has been successfully fueled. The escrow payment has been released.';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Column(
          children: [
            // ── Gradient Header ────────────────────────────────────────
            _StatusHeader(title: title, isCompleted: isCompleted),

            // ── Body ───────────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(),

                    // Animated icon circle
                    Center(
                      child:
                          Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 200,
                                    height: 200,
                                    decoration: BoxDecoration(
                                      color: primaryColor.withValues(
                                        alpha: 0.06,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Container(
                                    width: 160,
                                    height: 160,
                                    decoration: BoxDecoration(
                                      color: primaryColor.withValues(
                                        alpha: 0.12,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Container(
                                    width: 120,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      color: primaryColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      icon,
                                      color: Colors.white,
                                      size: 56,
                                    ),
                                  ),
                                ],
                              )
                              .animate()
                              .scale(
                                begin: const Offset(0.5, 0.5),
                                end: const Offset(1.0, 1.0),
                                duration: 500.ms,
                                curve: Curves.elasticOut,
                              )
                              .fadeIn(duration: 300.ms),
                    ),

                    const SizedBox(height: AppSpacing.xxl),

                    Text(
                          title,
                          style: AppTextStyles.h1.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        )
                        .animate(delay: 200.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0, duration: 300.ms),

                    const SizedBox(height: AppSpacing.md),

                    Text(
                          message,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.inkMuted,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        )
                        .animate(delay: 300.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0, duration: 300.ms),

                    const Spacer(),

                    // Buttons
                    Column(
                          children: [
                            if (isAccepted) ...[
                              AppButton.primary(
                                text: 'Track Order',
                                onPressed: () => context.go(
                                  NavigationConstants.trackOrder,
                                  extra: {'orderId': orderId ?? ''},
                                ),
                                isFullWidth: true,
                                size: AppButtonSize.large,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              AppButton.outline(
                                text: 'View Order Details',
                                onPressed: () => context.go(
                                  NavigationConstants.orderDetail,
                                  extra: {'orderId': orderId ?? ''},
                                ),
                                isFullWidth: true,
                                size: AppButtonSize.large,
                              ),
                            ],
                            if (isRejected) ...[
                              AppButton.primary(
                                text: 'Find Another Supplier',
                                onPressed: () =>
                                    context.go(NavigationConstants.airports),
                                isFullWidth: true,
                                size: AppButtonSize.large,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              AppButton.outline(
                                text: 'Back to Home',
                                onPressed: () =>
                                    context.go(NavigationConstants.home),
                                isFullWidth: true,
                                size: AppButtonSize.large,
                              ),
                            ],
                            if (isCompleted) ...[
                              AppButton.primary(
                                text: 'Download Invoice',
                                onPressed: () {},
                                isFullWidth: true,
                                size: AppButtonSize.large,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              AppButton.outline(
                                text: 'Back to Home',
                                onPressed: () =>
                                    context.go(NavigationConstants.home),
                                isFullWidth: true,
                                size: AppButtonSize.large,
                              ),
                            ],
                          ],
                        )
                        .animate(delay: 400.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.15, end: 0, duration: 300.ms),

                    const SizedBox(height: AppSpacing.xxl),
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

// ─── Header ───────────────────────────────────────────────────────────────────

class _StatusHeader extends StatelessWidget {
  final String title;
  final bool isCompleted;

  const _StatusHeader({required this.title, required this.isCompleted});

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
      child: Row(
        children: [
          AppGlassButton(
            icon: LucideIcons.arrowLeft,
            onTap: context.canPop() ? () => context.pop() : null,
            semanticsLabel: 'Back',
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}
