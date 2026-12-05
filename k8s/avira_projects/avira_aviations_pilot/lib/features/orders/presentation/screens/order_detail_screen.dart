import 'dart:async';

import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/home/data/models/recent_order.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/features/orders/presentation/widgets/order_status_timeline.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations/core/services/payment_service.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

// Token aliases used frequently in this file.
const Color _kPrimary = AppColors.accent;
const Color _kFeatured = AppColors.warning;

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersStream = ref.watch(ordersStreamProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ordersStream.when(
        data: (orders) {
          final matches = orders.where((o) => o.id == orderId).toList();
          if (matches.isEmpty) {
            return _buildShell(
              context,
              child: const Center(child: Text('Order not found')),
            );
          }
          return _TrackingBody(order: matches.first);
        },
        loading: () => _buildShell(
          context,
          child: const Center(child: AppLoadingIndicator()),
        ),
        error: (err, _) => _buildShell(
          context,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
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
                  Text(
                    'Failed to load tracking',
                    style: AppTextStyles.h3.copyWith(color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton.primary(
                    text: 'Try again',
                    onPressed: () => ref.invalidate(ordersStreamProvider),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Wraps a fallback body with the gradient header so loading/error states
  /// still look consistent.
  Widget _buildShell(BuildContext context, {required Widget child}) {
    return Column(
      children: [
        AppGradientHeader(
          title: 'Order Details',
          onBack: () => context.pop(),
          showNotification: false,
        ),
        Expanded(child: child),
      ],
    );
  }
}

// ─── Tracking Body ────────────────────────────────────────────────────────────

class _TrackingBody extends StatelessWidget {
  final RecentOrder order;

  const _TrackingBody({required this.order});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppGradientHeader(title: 'Order Details', onBack: () => context.pop()),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.md),
                // Order summary card
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: _OrderSummaryCard(order: order),
                ),
                if (order.status == 'info_requested') ...[
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: _InfoRequestPanel(order: order),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                // Timeline
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: OrderStatusTimeline(order: order),
                ),
                const SizedBox(height: AppSpacing.xl),
                // Action buttons
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.xxl,
                  ),
                  child: _ActionButtons(order: order),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Info Request Panel ──────────────────────────────────────────────────────

class _InfoRequestPanel extends ConsumerStatefulWidget {
  final RecentOrder order;
  const _InfoRequestPanel({required this.order});

  @override
  ConsumerState<_InfoRequestPanel> createState() => _InfoRequestPanelState();
}

class _InfoRequestPanelState extends ConsumerState<_InfoRequestPanel> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Please enter a response.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.rpc(
        'respond_to_info_request',
        params: {'p_order_id': widget.order.id, 'p_response': text},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Response sent to supplier.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.order.infoRequestMessage ??
        widget.order.supplierMessage ??
        'The supplier needs more information about this request.';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningTint,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.messageCircle,
                  size: 18, color: AppColors.warning),
              const SizedBox(width: AppSpacing.xs),
              Text('Supplier needs more info',
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  )),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(question,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.inkMuted, height: 1.5)),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _controller,
            maxLines: 4,
            enabled: !_submitting,
            decoration: InputDecoration(
              hintText: 'Type your reply…',
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(AppDimensions.radiusSm),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(_error!,
                style:
                    AppTextStyles.caption.copyWith(color: AppColors.error)),
          ],
          const SizedBox(height: AppSpacing.sm),
          AppButton.primary(
            text: _submitting ? 'Sending…' : 'Send Response',
            onPressed: _submitting ? null : _submit,
            isLoading: _submitting,
            isFullWidth: true,
          ),
        ],
      ),
    );
  }
}

// ─── Order Summary Card ───────────────────────────────────────────────────────

class _OrderSummaryCard extends StatelessWidget {
  final RecentOrder order;

  const _OrderSummaryCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Reference code | Status badge
          Row(
            children: [
              Expanded(
                child: Text(
                  order.referenceCode,
                  style: AppTextStyles.code.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
              AppBadge.fromOrderStatus(order.status),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.md),
          // Row 2: Airport IATA | Fuel type chip | Total amount
          Row(
            children: [
              Hero(
                tag: 'order-badge-${order.id}',
                child: Material(
                  color: Colors.transparent,
                  child: Text(
                    order.airportIata,
                    style: AppTextStyles.subheading.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.accentTint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.fuelType,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                order.amountLabel,
                style: AppTextStyles.subheading.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Row 3: Date | Supplier name
          Row(
            children: [
              Text(
                '${order.requestDate} · ${order.requestedTime}',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  order.supplierName,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.inkMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.md),
          // Meta row: fuel | time | quantity
          Row(
            children: [
              _MetaChip(icon: LucideIcons.fuel, label: order.fuelType),
              _VerticalDivider(),
              _MetaChip(
                icon: LucideIcons.clock,
                label: '${order.requestDate} ${order.requestedTime}',
              ),
              _VerticalDivider(),
              _MetaChip(
                icon: LucideIcons.droplet,
                label: '${order.quantity} L',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.md),
          // Contact supplier link
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Contact feature coming soon')),
              );
            },
            child: Text(
              'Contact Supplier',
              style: AppTextStyles.label.copyWith(
                color: AppColors.accent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: _kFeatured),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.inkMuted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 1,
      height: 16,
      child: ColoredBox(color: AppColors.border),
    );
  }
}

// ─── Action Buttons ───────────────────────────────────────────────────────────

class _ActionButtons extends ConsumerStatefulWidget {
  final RecentOrder order;

  const _ActionButtons({required this.order});

  @override
  ConsumerState<_ActionButtons> createState() => _ActionButtonsState();
}

class _ActionButtonsState extends ConsumerState<_ActionButtons> {
  bool _cancelling = false;

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: Text('Cancel Order', style: AppTextStyles.h3),
        content: Text(
          'Cancel this order? If a TrustAp transaction has already started '
          'it will be cancelled and any held deposit refunded.',
          style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Order'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancelling = true);
    try {
      await PaymentService.cancelTransaction(widget.order.id);
      ref.invalidate(ordersStreamProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order cancelled.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not cancel: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  Future<void> _reorder() async {
    final order = widget.order;
    if (order.supplierAtAirportId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot reorder: supplier reference missing.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final repo = ref.read(fuelSupplierRepositoryProvider);
    try {
      final results = await Future.wait([
        repo.getSupplierById(order.supplierAtAirportId!),
        repo.getAirportByCode(order.airportIata),
      ]);
      final supplier = results[0];
      final airport = results[1];
      if (!mounted) return;
      if (supplier == null || airport == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Supplier no longer available at this airport.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      unawaited(
        context.push(
          NavigationConstants.requestFuel,
          extra: {'airport': airport, 'supplier': supplier},
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not reorder: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final isCompleted = order.status == 'completed';
    final isCancellable =
        order.status == 'pending' || order.status == 'payment_pending';

    if (isCancellable) {
      return AppButton.outline(
        text: _cancelling ? 'Cancelling…' : 'Cancel Order',
        onPressed: _cancelling ? null : _cancel,
        isFullWidth: true,
        isLoading: _cancelling,
        icon: const Icon(LucideIcons.x, size: 18),
      );
    }

    if (isCompleted) {
      return Column(
        children: [
          AppButton.primary(
            text: 'Reorder',
            onPressed: _reorder,
            isFullWidth: true,
            icon: const Icon(LucideIcons.repeat, size: 18),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.outline(
            text: 'Write a Review',
            onPressed: () => _ReviewSheet.show(context, ref, order),
            isFullWidth: true,
            icon: const Icon(LucideIcons.star, size: 18),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: isCompleted
                ? () => AppDialog.showAlert(
                    context: context,
                    title: 'Coming Soon',
                    content: 'Invoice download is coming in a future update.',
                  )
                : null,
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: isCompleted ? AppColors.border : AppColors.surfaceDim,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: Center(
                child: Text(
                  'Download Invoice',
                  style: AppTextStyles.button.copyWith(
                    color: isCompleted
                        ? AppColors.inkMuted
                        : AppColors.inkSubtle,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: GestureDetector(
            onTap: () => AppDialog.showAlert(
              context: context,
              title: 'Coming Soon',
              content: 'Direct supplier chat is coming in a future update.',
            ),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: _kPrimary,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: Center(
                child: Text(
                  'Chat with Supplier',
                  style: AppTextStyles.button.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Review Sheet ─────────────────────────────────────────────────────────────

class _ReviewSheet extends StatefulWidget {
  final RecentOrder order;
  const _ReviewSheet({required this.order});

  static Future<void> show(
    BuildContext context,
    WidgetRef ref,
    RecentOrder order,
  ) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusLg)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _ReviewSheet(order: order),
      ),
    );
  }

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  int _rating = 5;
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.order.supplierAtAirportId == null) {
      setState(() => _error = 'Cannot submit: missing supplier reference.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception('Not signed in');
      await Supabase.instance.client.from('supplier_reviews').insert({
        'fuel_request_id': widget.order.id,
        'pilot_id': user.id,
        'supplier_at_airport_id': widget.order.supplierAtAirportId,
        'rating': _rating,
        if (_controller.text.trim().isNotEmpty)
          'comment': _controller.text.trim(),
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review submitted. Thanks!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rate your supplier', style: AppTextStyles.h3),
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.order.supplierName,
            style:
                AppTextStyles.bodySmall.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: List.generate(5, (i) {
              final filled = i < _rating;
              return IconButton(
                onPressed:
                    _submitting ? null : () => setState(() => _rating = i + 1),
                icon: Icon(
                  filled ? Icons.star : Icons.star_border,
                  color: filled ? AppColors.warning : AppColors.inkSubtle,
                  size: 32,
                ),
              );
            }),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _controller,
            maxLines: 4,
            enabled: !_submitting,
            decoration: InputDecoration(
              hintText: 'Tell other pilots about your experience…',
              filled: true,
              fillColor: AppColors.surfaceLow,
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(AppDimensions.radiusSm),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(_error!,
                style:
                    AppTextStyles.caption.copyWith(color: AppColors.error)),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton.primary(
            text: _submitting ? 'Submitting…' : 'Submit Review',
            isLoading: _submitting,
            onPressed: _submitting ? null : _submit,
            isFullWidth: true,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
