import 'dart:async';
import 'dart:developer' as developer;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/core/services/payment_service.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';

enum _PaymentState { launching, awaiting, checking, confirmed, failed }

/// Shown after a TrustAp transaction is created.
///
/// Opens the browser immediately, listens for the payment webhook via
/// Supabase real-time, and transitions to success only when funds are
/// confirmed held in escrow.
///
/// The screen never auto-cancels. Cancellation is always an explicit
/// user action and is routed through the payment server (which cancels
/// on TrustAp first, then updates the DB).
class PaymentAwaitingScreen extends ConsumerStatefulWidget {
  final String orderId;
  final String? referenceCode;
  final String paymentUrl;
  final String supplierName;
  final String airportName;
  final String airportCode;

  const PaymentAwaitingScreen({
    super.key,
    required this.orderId,
    this.referenceCode,
    required this.paymentUrl,
    required this.supplierName,
    required this.airportName,
    required this.airportCode,
  });

  @override
  ConsumerState<PaymentAwaitingScreen> createState() =>
      _PaymentAwaitingScreenState();
}

class _PaymentAwaitingScreenState extends ConsumerState<PaymentAwaitingScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  _PaymentState _state = _PaymentState.launching;
  StreamSubscription? _dbSubscription;
  bool _finalized = false;

  // Poll every 15 seconds as a backup for missed webhooks.
  static const _pollInterval = Duration(seconds: 15);
  Timer? _pollTimer;

  // Elapsed time displayed to the user — purely informational, no cutoff.
  int _elapsedSeconds = 0;
  Timer? _elapsedTimer;

  bool _isCancelling = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _startListening();
    WidgetsBinding.instance.addPostFrameCallback((_) => _launchPayment());
  }

  // ── Real-time DB subscription ────────────────────────────────────────────

  void _startListening() {
    _dbSubscription = Supabase.instance.client
        .from('fuel_requests')
        .stream(primaryKey: ['id'])
        .eq('id', widget.orderId)
        .listen((data) {
          if (!mounted || data.isEmpty) return;
          final paymentStatus = data[0]['payment_status'] as String?;
          if (paymentStatus == 'held_escrow') {
            _onPaymentConfirmed();
          } else if (paymentStatus == 'failed') {
            _onPaymentFailed();
          }
        });
  }

  // ── Browser launch ───────────────────────────────────────────────────────

  Future<void> _launchPayment() async {
    if (!mounted) return;
    setState(() => _state = _PaymentState.awaiting);
    try {
      final uri = Uri.parse(widget.paymentUrl);
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        setState(() => _state = _PaymentState.failed);
        return;
      }
    } catch (e, st) {
      developer.log('Failed to launch payment URL', error: e, stackTrace: st);
      if (mounted) setState(() => _state = _PaymentState.failed);
      return;
    }
    _startPolling();
    _startElapsedTimer();
  }

  // ── Elapsed timer (informational only) ───────────────────────────────────

  void _startElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedSeconds = 0;
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  String get _elapsedLabel {
    if (_elapsedSeconds < 60) return '${_elapsedSeconds}s';
    final m = _elapsedSeconds ~/ 60;
    final s = _elapsedSeconds % 60;
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }

  // ── Polling (backup for missed webhooks) ─────────────────────────────────

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) {
      if (_state == _PaymentState.awaiting ||
          _state == _PaymentState.checking) {
        _pollPaymentStatus();
      }
    });
  }

  Future<void> _pollPaymentStatus() async {
    try {
      final result = await PaymentService.syncPaymentStatus(widget.orderId);
      final paymentStatus = result['payment_status'];
      if (paymentStatus == 'held_escrow') {
        _onPaymentConfirmed();
      } else if (paymentStatus == 'failed') {
        _onPaymentFailed();
      }
    } catch (e, st) {
      developer.log('Payment status poll failed', error: e, stackTrace: st);
    }
  }

  // ── State transitions ────────────────────────────────────────────────────

  void _onPaymentConfirmed() {
    if (_finalized || !mounted) return;
    _finalized = true;
    _stopTimers();
    _pulseController.stop();
    ref.invalidate(ordersStreamProvider);
    setState(() => _state = _PaymentState.confirmed);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        context.go(
          NavigationConstants.requestFuelSent,
          extra: {
            'referenceCode': widget.referenceCode ?? '',
            'orderId': widget.orderId,
            'supplierName': widget.supplierName,
            'airportName': '${widget.airportName} (${widget.airportCode})',
          },
        );
      }
    });
  }

  void _onPaymentFailed() {
    if (_finalized || !mounted) return;
    _finalized = true;
    _stopTimers();
    setState(() => _state = _PaymentState.failed);
  }

  void _stopTimers() {
    _pollTimer?.cancel();
    _elapsedTimer?.cancel();
  }

  // ── Explicit user-driven cancellation ────────────────────────────────────

  Future<void> _cancelOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: Text('Cancel Payment', style: AppTextStyles.h3),
        content: Text(
          'Are you sure you want to cancel this payment? '
          'The order will be cancelled and cannot be restarted.',
          style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Waiting'),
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

    setState(() => _isCancelling = true);
    try {
      await PaymentService.cancelTransaction(widget.orderId);
      ref.invalidate(ordersStreamProvider);
      _onPaymentFailed();
    } catch (e) {
      developer.log('Cancel transaction failed', error: e);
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
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // When user returns from the TrustAp browser, switch to checking state
    // and do an immediate poll. The periodic timer is already running.
    if (state == AppLifecycleState.resumed &&
        _state == _PaymentState.awaiting) {
      if (mounted) setState(() => _state = _PaymentState.checking);
      _pollPaymentStatus();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dbSubscription?.cancel();
    _stopTimers();
    _pulseController.dispose();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  static const Color _headingColor = AppColors.ink;
  static const Color _primaryColor = AppColors.accent;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Prevent accidental back-navigation while payment is in-flight.
      canPop:
          _state == _PaymentState.confirmed || _state == _PaymentState.failed,
      child: Column(
        children: [
          _buildAppBar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildStatusHeader(),
                  const SizedBox(height: AppSpacing.xl),
                  _buildOrderCard(),
                  const SizedBox(height: AppSpacing.xxl),
                  _buildActions(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    final title = switch (_state) {
      _PaymentState.confirmed => 'Payment Confirmed',
      _PaymentState.failed => 'Payment Failed',
      _ => 'Request Accepted',
    };
    return AviAppBar(title: title);
  }

  /// Full-width status banner with icon, title and subtitle.
  Widget _buildStatusHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: _resolveHeaderBg(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: _resolveHeaderBorderColor()),
      ),
      child: Column(
        children: [
          _buildIcon(),
          const SizedBox(height: AppSpacing.md),
          Text(
            _buildTitleText(),
            style: AppTextStyles.h2.copyWith(
              fontWeight: FontWeight.w700,
              color: _resolveTitleColor(),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _buildSubtitleText(),
            style: AppTextStyles.body.copyWith(
              color: AppColors.inkMuted,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Color _resolveHeaderBg() {
    return switch (_state) {
      _PaymentState.confirmed => AppColors.successTint,
      _PaymentState.failed => AppColors.errorTint,
      _ => AppColors.brandTint,
    };
  }

  Color _resolveHeaderBorderColor() {
    return switch (_state) {
      _PaymentState.confirmed => AppColors.success.withValues(alpha: 0.2),
      _PaymentState.failed => AppColors.error.withValues(alpha: 0.2),
      _ => _primaryColor.withValues(alpha: 0.12),
    };
  }

  Color _resolveTitleColor() {
    return switch (_state) {
      _PaymentState.confirmed => AppColors.success,
      _PaymentState.failed => AppColors.error,
      _ => _headingColor,
    };
  }

  Widget _buildIcon() {
    switch (_state) {
      case _PaymentState.confirmed:
        return Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.success,
            shape: BoxShape.circle,
          ),
          child: const Icon(LucideIcons.check, color: Colors.white, size: 36),
        );

      case _PaymentState.failed:
        return Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            LucideIcons.alertCircle,
            color: AppColors.error,
            size: 36,
          ),
        );

      case _PaymentState.checking:
        return const SizedBox(
          width: 64,
          height: 64,
          child: Center(child: AppLoadingIndicator()),
        );

      default:
        // awaiting / launching — pulsing shield icon
        return ScaleTransition(
          scale: _pulseAnimation,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(
                color: _primaryColor.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            child: const Icon(
              LucideIcons.shieldCheck,
              color: _primaryColor,
              size: AppIconSize.xl,
            ),
          ),
        );
    }
  }

  String _buildTitleText() {
    return switch (_state) {
      _PaymentState.launching => 'Opening Payment Page…',
      _PaymentState.awaiting => 'Request Accepted',
      _PaymentState.checking => 'Confirming Payment…',
      _PaymentState.confirmed => 'Payment Confirmed',
      _PaymentState.failed => 'Payment Not Completed',
    };
  }

  String _buildSubtitleText() {
    return switch (_state) {
      _PaymentState.launching => 'Please wait…',
      _PaymentState.awaiting =>
        'Order accepted. Please confirm and hold payment to proceed.\n'
            'Waiting for confirmation… ($_elapsedLabel elapsed)',
      _PaymentState.checking =>
        'Verifying your payment with TrustAp…\n'
            'This may take a moment. ($_elapsedLabel elapsed)',
      _PaymentState.confirmed =>
        'Funds are held securely in escrow.\nRedirecting to your orders…',
      _PaymentState.failed =>
        'The payment was not completed or was cancelled.\n'
            'Your order has been cancelled.',
    };
  }

  Widget _buildOrderCard() {
    return Container(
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
        children: [
          // Card header row
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: AppSpacing.lg,
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    LucideIcons.receipt,
                    size: 18,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Order Summary',
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                _InfoRow(
                  icon: LucideIcons.planeLanding,
                  label: 'Location',
                  value: '${widget.airportName} (${widget.airportCode})',
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                _InfoRow(
                  icon: LucideIcons.fuel,
                  label: 'Provider',
                  value: widget.supplierName,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                const _InfoRow(
                  icon: LucideIcons.shieldCheck,
                  label: 'Protection',
                  value: 'TrustAp Escrow',
                  valueColor: AppColors.success,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    switch (_state) {
      case _PaymentState.confirmed:
        return AppButton.primary(
          text: 'View Order Confirmation',
          onPressed: () => context.go(
            NavigationConstants.requestFuelSent,
            extra: {
              'referenceCode': widget.referenceCode ?? '',
              'orderId': widget.orderId,
              'supplierName': widget.supplierName,
              'airportName': '${widget.airportName} (${widget.airportCode})',
            },
          ),
          isFullWidth: true,
          size: AppButtonSize.large,
        );

      case _PaymentState.launching:
        return const SizedBox.shrink();

      case _PaymentState.failed:
        return Column(
          children: [
            AppButton.primary(
              text: 'Retry Payment',
              onPressed: _launchPayment,
              isFullWidth: true,
              size: AppButtonSize.large,
              icon: const Icon(LucideIcons.refreshCw, size: 18),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.outline(
              text: 'View My Orders',
              onPressed: () => context.go(NavigationConstants.orders),
              isFullWidth: true,
              size: AppButtonSize.large,
            ),
          ],
        );

      case _PaymentState.awaiting:
      case _PaymentState.checking:
        return Column(
          children: [
            AppButton.primary(
              text: 'Re-open Payment Browser',
              onPressed: _launchPayment,
              isFullWidth: true,
              size: AppButtonSize.large,
              icon: const Icon(LucideIcons.externalLink, size: 18),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.outline(
              text: _isCancelling ? 'Cancelling…' : 'Cancel Order',
              onPressed: _isCancelling ? null : _cancelOrder,
              isFullWidth: true,
              size: AppButtonSize.large,
              icon: const Icon(LucideIcons.x, size: 18),
            ),
          ],
        );
    }
  }
}

// ─── Info Row ─────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: AppSpacing.md,
          decoration: BoxDecoration(
            color: AppColors.surfaceDim,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 14, color: AppColors.inkMuted),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          label,
          style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
        ),
        const Spacer(),
        Text(
          value,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.ink,
          ),
        ),
      ],
    );
  }
}
