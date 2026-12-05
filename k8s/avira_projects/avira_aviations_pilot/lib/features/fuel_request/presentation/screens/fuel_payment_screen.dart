import 'dart:async' show unawaited;
import 'dart:developer' as developer;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/core/services/payment_service.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Payment Summary — review & confirm screen before TrustAp escrow checkout.
class FuelPaymentScreen extends StatefulWidget {
  final Airport airport;
  final Supplier supplier;
  final String quantity;
  final String fuelType;
  final String requestedDate;
  final String requestedTime;
  final String terminal;
  final String pilotNotes;
  final double totalAmount;

  const FuelPaymentScreen({
    super.key,
    required this.airport,
    required this.supplier,
    required this.quantity,
    required this.fuelType,
    required this.requestedDate,
    required this.requestedTime,
    required this.terminal,
    this.pilotNotes = '',
    required this.totalAmount,
  });

  @override
  State<FuelPaymentScreen> createState() => _FuelPaymentScreenState();
}

class _FuelPaymentScreenState extends State<FuelPaymentScreen> {
  bool _isSubmitting = false;
  String? _orderId;

  String get _aircraftRegistration =>
      Supabase
              .instance
              .client
              .auth
              .currentUser
              ?.userMetadata?['aircraft_registration']
          as String? ??
      '—';

  Future<void> _submitRequest() async {
    if (_isSubmitting) return; // guard against double-tap
    unawaited(HapticFeedback.heavyImpact());
    setState(() => _isSubmitting = true);

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;

      if (user == null) throw Exception('User not logged in');

      // Insert is the authoritative dedup point — a partial unique index in
      // unified_schema.sql guarantees only one open order per
      // (pilot, supplier_at_airport, requested_date). On collision Postgres
      // raises 23505 and we fall back to selecting the existing row instead
      // of racing select-then-insert (which lets two concurrent submits
      // each see "no existing" and both insert).
      String? referenceCode;
      if (_orderId == null) {
        try {
          final response = await client
              .from('fuel_requests')
              .insert({
                'pilot_id': user.id,
                'supplier_hq_id': widget.supplier.hqId,
                'supplier_at_airport_id': widget.supplier.id,
                'airport_iata': widget.airport.iataCode,
                'terminal': widget.terminal,
                'fuel_type': widget.fuelType,
                'quantity_litres': int.tryParse(widget.quantity) ?? 0,
                'price_per_litre_gbp': widget.supplier.priceForFuel(
                  widget.fuelType,
                ),
                'requested_date': widget.requestedDate,
                'requested_time': widget.requestedTime,
                'aircraft_registration': _aircraftRegistration,
                if (widget.pilotNotes.isNotEmpty)
                  'pilot_notes': widget.pilotNotes,
                'status': 'pending',
                'payment_status': 'unpaid',
              })
              .select()
              .single();
          _orderId = response['id'] as String;
          referenceCode = response['reference_code'] as String?;
        } on PostgrestException catch (e) {
          // 23505 = unique_violation — there's already an open order for
          // this pilot/supplier/date. Reuse it instead of failing the flow.
          if (e.code == '23505') {
            final existing = await client
                .from('fuel_requests')
                .select('id, reference_code')
                .eq('pilot_id', user.id)
                .eq('supplier_at_airport_id', widget.supplier.id)
                .eq('requested_date', widget.requestedDate)
                .inFilter('status', ['pending', 'payment_pending'])
                .single();
            _orderId = existing['id'] as String;
            referenceCode = existing['reference_code'] as String?;
          } else {
            rethrow;
          }
        }
      }

      final currentOrderId = _orderId!;

      // 3. Create the TrustAp escrow transaction — returns the hosted payment URL
      final paymentUrl = await PaymentService.createTransaction(currentOrderId);

      // 4. Navigate to the awaiting screen which owns browser launch + confirmation
      if (mounted) {
        context.go(
          NavigationConstants.requestFuelAwaiting,
          extra: {
            'orderId': currentOrderId,
            'referenceCode': referenceCode,
            'paymentUrl': paymentUrl,
            'supplierName': widget.supplier.companyName,
            'airportName': widget.airport.name,
            'airportCode': widget.airport.iataCode,
          },
        );
      }
    } catch (e, st) {
      developer.log('Fuel request submission failed', error: e, stackTrace: st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pricePerLitre = widget.supplier.priceForFuel(widget.fuelType);
    final qty = int.tryParse(widget.quantity) ?? 0;
    final subtotal = qty * pricePerLitre;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────────────
          AppGradientHeader(
            title: 'Payment Summary',
            onBack: () => context.pop(),
            showNotification: false,
          ),

          // ── Scrollable body ──────────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Order Details Card ───────────────────────────────────────
                  _SummaryCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _CardSectionTitle(title: 'Order Details'),
                        const SizedBox(height: AppSpacing.sm),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: AppSpacing.sm),
                        _InfoRow(
                          label: 'Supplier',
                          value: widget.supplier.companyName,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _InfoRow(label: 'Airport', value: widget.airport.name),
                        const SizedBox(height: AppSpacing.xs),
                        _InfoRow(
                          label: 'IATA Code',
                          value: widget.airport.iataCode,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _InfoRow(label: 'Fuel Type', value: widget.fuelType),
                        const SizedBox(height: AppSpacing.xs),
                        _InfoRow(
                          label: 'Quantity',
                          value: '${widget.quantity} L',
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _InfoRow(
                          label: 'Requested Date',
                          value: widget.requestedDate,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  // ── Price Breakdown Card ─────────────────────────────────────
                  _SummaryCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _CardSectionTitle(title: 'Price Breakdown'),
                        const SizedBox(height: AppSpacing.sm),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: AppSpacing.sm),
                        _InfoRow(
                          label: 'Price per litre',
                          value: '£${pricePerLitre.toStringAsFixed(2)}',
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _InfoRow(
                          label: 'Quantity',
                          value: '${widget.quantity} L',
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _InfoRow(
                          label: 'Fuel Cost',
                          value: '£${subtotal.toStringAsFixed(2)}',
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        const _InfoRow(label: 'Service Fee', value: '£0.00'),
                        const SizedBox(height: AppSpacing.sm),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: AppSpacing.sm),
                        // Total row — larger, bold
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total',
                              style: AppTextStyles.subheading.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              '£${widget.totalAmount.toStringAsFixed(2)}',
                              style: AppTextStyles.subheading.copyWith(
                                color: AppColors.coral,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  // ── TrustAp Escrow Banner ────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              LucideIcons.shield,
                              color: AppColors.coral,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              'Protected by TrustAp Escrow',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Learn more',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.coral,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Funds are held in escrow and only released to the supplier after you confirm fueling.',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Sticky bottom bar ────────────────────────────────────────────────
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton.primary(
                    text: 'Confirm & Pay',
                    onPressed: _isSubmitting ? null : _submitRequest,
                    isLoading: _isSubmitting,
                    isFullWidth: true,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'By confirming, you agree to our Terms of Service. Payment is processed securely via TrustAp.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Shared card container ─────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final Widget child;
  const _SummaryCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ─── Card section title ────────────────────────────────────────────────────────

class _CardSectionTitle extends StatelessWidget {
  final String title;
  const _CardSectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: AppTextStyles.bodySmall.copyWith(
        color: AppColors.inkMuted,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.1,
      ),
    );
  }
}

// ─── Info row ──────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.inkMuted),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
