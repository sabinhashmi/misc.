import 'dart:async';

import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/profile/data/providers/profile_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';

class FuelRequestDetailsScreen extends ConsumerStatefulWidget {
  final Airport airport;
  final Supplier supplier;

  const FuelRequestDetailsScreen({
    super.key,
    required this.airport,
    required this.supplier,
  });

  @override
  ConsumerState<FuelRequestDetailsScreen> createState() =>
      _FuelRequestDetailsScreenState();
}

class _FuelRequestDetailsScreenState
    extends ConsumerState<FuelRequestDetailsScreen> {
  final _formKey = GlobalKey<FormState>();

  // ── Controllers (all kept; some hidden from UI but wired into submit) ──────
  final _aircraftRegistrationController = TextEditingController();
  final _quantityController = TextEditingController();
  final _fuelTypeController = TextEditingController();
  final _flightNumberController = TextEditingController();
  final _parkingLocationController = TextEditingController();
  final _requestedFuelingTimeController = TextEditingController();
  final _destinationController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _selectedDateTime;
  double _totalPrice = 0.0;
  String _selectedFuelType = '';
  bool _isSubmitting = false;
  Timer? _priceDebounce;

  @override
  void initState() {
    super.initState();
    // Pre-populate fuel type from supplier
    if (widget.supplier.fuelTypesAvailable.isNotEmpty) {
      _selectedFuelType = widget.supplier.fuelTypesAvailable.first;
      _fuelTypeController.text = _selectedFuelType;
    }
    _quantityController.addListener(_onQuantityChanged);
    // Pre-populate aircraft registration from pilotProfileProvider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profileAsync = ref.read(pilotProfileProvider);
      profileAsync.when(
        data: (profile) {
          if (profile?.aircraftRegistration != null &&
              profile!.aircraftRegistration!.isNotEmpty &&
              _aircraftRegistrationController.text.isEmpty) {
            _aircraftRegistrationController.text =
                profile.aircraftRegistration!;
          }
        },
        loading: () {},
        error: (e, _) {
          // Non-fatal: aircraft reg won't be pre-filled; user can enter manually.
        },
      );
    });
  }

  void _onQuantityChanged() {
    // Coalesce rapid keystrokes — recalcing per character causes a setState
    // storm (~500 frames if user types "5000"). 200ms is short enough to
    // feel instant but long enough to coalesce multi-key entry.
    _priceDebounce?.cancel();
    _priceDebounce = Timer(const Duration(milliseconds: 200), _calculatePrice);
  }

  void _calculatePrice() {
    // Quantity column is INTEGER in the schema and the field is digits-only.
    // Parse as int and snap GBP arithmetic to 2 dp so the figure shown to
    // the pilot matches what the DB-generated total_gbp will compute.
    final quantity = int.tryParse(_quantityController.text) ?? 0;
    final pricePerLitre = widget.supplier.priceForFuel(_fuelTypeController.text);
    if (!mounted) return;
    setState(() {
      _totalPrice = double.parse(
        (quantity * pricePerLitre).toStringAsFixed(2),
      );
    });
  }

  @override
  void dispose() {
    _priceDebounce?.cancel();
    _aircraftRegistrationController.dispose();
    _quantityController.dispose();
    _fuelTypeController.dispose();
    _flightNumberController.dispose();
    _parkingLocationController.dispose();
    _requestedFuelingTimeController.dispose();
    _destinationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool _isWithinOperatingHours(TimeOfDay time) {
    // DB returns TIME as 'HH:mm:ss'; split and take first two parts only.
    final start = widget.supplier.operatingHoursStart
        .split(':')
        .take(2)
        .toList();
    final end = widget.supplier.operatingHoursEnd.split(':').take(2).toList();
    final startTime = TimeOfDay(
      hour: int.parse(start[0]),
      minute: int.parse(start[1]),
    );
    final endTime = TimeOfDay(
      hour: int.parse(end[0]),
      minute: int.parse(end[1]),
    );

    final now = DateTime.now();
    final startDt = DateTime(
      now.year,
      now.month,
      now.day,
      startTime.hour,
      startTime.minute,
    );
    var endDt = DateTime(
      now.year,
      now.month,
      now.day,
      endTime.hour,
      endTime.minute,
    );
    if (endDt.isBefore(startDt)) endDt = endDt.add(const Duration(days: 1));

    final testDt = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    return (testDt.isAtSameMomentAs(startDt) || testDt.isAfter(startDt)) &&
        (testDt.isAtSameMomentAs(endDt) || testDt.isBefore(endDt));
  }

  bool get _isFormValid {
    final qty = int.tryParse(_quantityController.text) ?? 0;
    final minOk = qty >= widget.supplier.minimumOrderLitres;
    final maxOk =
        widget.supplier.maximumOrderLitres <= 0 ||
        qty <= widget.supplier.maximumOrderLitres;
    // Safety-critical: pilot must not submit a fuel type the supplier does
    // not stock at this airport. The pills UI usually constrains this, but
    // an empty supplier list or a stale form state could otherwise slip
    // through and reach the DB CHECK constraint as a generic error.
    final fuelOk = _selectedFuelType.isNotEmpty &&
        widget.supplier.fuelTypesAvailable.contains(_selectedFuelType);
    return _aircraftRegistrationController.text.isNotEmpty &&
        qty > 0 &&
        minOk &&
        maxOk &&
        fuelOk &&
        _selectedDateTime != null;
  }

  void _submitRequest() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a fueling date & time'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    // Build pilot_notes from hidden optional fields + visible notes field.
    final hiddenNotes = [
      if (_flightNumberController.text.isNotEmpty)
        'Flight: ${_flightNumberController.text}',
      if (_destinationController.text.isNotEmpty)
        'Destination: ${_destinationController.text}',
    ].join(' | ');
    final combinedNotes = [
      if (hiddenNotes.isNotEmpty) hiddenNotes,
      if (_notesController.text.isNotEmpty) _notesController.text,
    ].join('\n');

    context.push(
      NavigationConstants.requestFuelPayment,
      extra: {
        'airport': widget.airport,
        'supplier': widget.supplier,
        'quantity': _quantityController.text,
        'fuelType': _fuelTypeController.text,
        'terminal': _parkingLocationController.text,
        'pilotNotes': combinedNotes,
        'requestedDate': _selectedDateTime!.toIso8601String().split('T')[0],
        'requestedTime':
            '${_selectedDateTime!.hour.toString().padLeft(2, '0')}:${_selectedDateTime!.minute.toString().padLeft(2, '0')}',
        'totalAmount': _totalPrice,
      },
    );

    // Reset submitting flag in case user navigates back.
    if (mounted) setState(() => _isSubmitting = false);
  }

  // ── Quantity stepper helpers ────────────────────────────────────────────────

  void _incrementQuantity() {
    final current = int.tryParse(_quantityController.text) ?? 0;
    final step = _quantityStep;
    _quantityController.text = (current + step).toString();
  }

  void _decrementQuantity() {
    final current = int.tryParse(_quantityController.text) ?? 0;
    final step = _quantityStep;
    final next = (current - step).clamp(0, double.infinity).toInt();
    _quantityController.text = next > 0 ? next.toString() : '';
  }

  int get _quantityStep {
    // Sensible step: 100 L increments.
    return 100;
  }

  // ── Date/time picker ───────────────────────────────────────────────────────

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (time != null) {
        if (!_isWithinOperatingHours(time)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Outside operating hours '
                  '(${widget.supplier.operatingHoursStart} – '
                  '${widget.supplier.operatingHoursEnd})',
                ),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }
        setState(() {
          _selectedDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
          _requestedFuelingTimeController.text =
              '${date.toIso8601String().split('T')[0]} ${time.format(context)}';
        });
      }
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Scaffold(
          backgroundColor: AppColors.canvas,
          body: Column(
            children: [
              // 1. Header
              _buildHeader(),

              // 2. Scrollable form body
              Expanded(
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Supplier Info Card
                        _buildSupplierCard(),

                        // Fuel Type section
                        _buildSectionLabel('Fuel Type', topPad: AppSpacing.md),
                        _buildFuelTypePills(),

                        // Quantity section
                        _buildSectionLabel(
                          'Quantity (Litres)',
                          topPad: AppSpacing.sm,
                        ),
                        _buildQuantityRow(),

                        // Aircraft Registration section
                        _buildSectionLabel(
                          'Aircraft Registration',
                          topPad: AppSpacing.sm,
                        ),
                        _buildAircraftRegField(),

                        // Schedule section
                        _buildSectionLabel(
                          'Fueling Time',
                          topPad: AppSpacing.sm,
                        ),
                        _buildScheduleField(),

                        // Notes section
                        _buildSectionLabel(
                          'Notes (optional)',
                          topPad: AppSpacing.sm,
                        ),
                        _buildNotesField(),

                        // Price Summary Card
                        _buildPriceSummaryCard(),
                      ],
                    ),
                  ),
                ),
              ),

              // 3. Sticky bottom button
              _buildStickyButton(),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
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
                onTap: () => context.pop(),
                semanticsLabel: 'Back',
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${widget.airport.name} (${widget.airport.iataCode})',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.subheading.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    // Step indicator
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Step 1 of 3',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 48), // Balance back button
            ],
          ),
        ],
      ),
    );
  }

  // ── Supplier Info Card ─────────────────────────────────────────────────────

  Widget _buildSupplierCard() {
    final pricePerLitre = widget.supplier.priceForFuel(
      _fuelTypeController.text,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Supplier logo circle
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  LucideIcons.plane,
                  color: AppColors.white,
                  size: AppDimensions.iconMd,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Company name + airport
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.supplier.companyName,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.airport.name,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.inkMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            // Price per litre
            Text(
              '£${pricePerLitre.toStringAsFixed(2)}/L',
              style: AppTextStyles.body.copyWith(
                color: AppColors.coral,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Section Label ──────────────────────────────────────────────────────────

  Widget _buildSectionLabel(String text, {required double topPad}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        topPad,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Text(
        text,
        style: AppTextStyles.body.copyWith(
          color: AppColors.ink,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    );
  }

  // ── Fuel Type Pills ────────────────────────────────────────────────────────

  Widget _buildFuelTypePills() {
    final fuelTypes = widget.supplier.fuelTypesAvailable;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: fuelTypes.map((type) {
            final isSelected = _selectedFuelType == type;
            return Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedFuelType = type;
                    _fuelTypeController.text = type;
                  });
                  _calculatePrice();
                },
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.coral : AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    type,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isSelected ? AppColors.white : AppColors.inkMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Quantity Row ───────────────────────────────────────────────────────────

  Widget _buildQuantityRow() {
    final minLitres = widget.supplier.minimumOrderLitres;
    final maxLitres = widget.supplier.maximumOrderLitres;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Minus button
              _StepperButton(
                icon: LucideIcons.minus,
                onTap: _decrementQuantity,
              ),
              const SizedBox(width: AppSpacing.xs),
              // Quantity input
              Expanded(
                child: TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter litres',
                    hintStyle: AppTextStyles.body.copyWith(
                      color: AppColors.inkSubtle,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceLow,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.sm,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                      borderSide: const BorderSide(color: AppColors.error),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.5,
                      ),
                    ),
                  ),
                  validator: (v) {
                    final qty = int.tryParse(v ?? '');
                    if (qty == null || qty <= 0) {
                      return 'Enter a valid quantity';
                    }
                    if (qty < minLitres) return 'Min order is ${minLitres}L';
                    if (maxLitres > 0 && qty > maxLitres) {
                      return 'Max order is ${maxLitres}L';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              // Plus button
              _StepperButton(icon: LucideIcons.plus, onTap: _incrementQuantity),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            _formatMinMax(minLitres, maxLitres),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.inkMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  String _formatMinMax(int min, int max) {
    final minStr = _formatLitres(min);
    if (max <= 0) return 'Min: $minStr L';
    return 'Min: $minStr L · Max: ${_formatLitres(max)} L';
  }

  String _formatLitres(int litres) {
    // e.g. 500 → "500", 1000 → "1,000", 10000 → "10,000"
    final s = litres.toString();
    if (s.length <= 3) return s;
    final buffer = StringBuffer();
    var count = 0;
    for (var i = s.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
      count++;
    }
    return buffer.toString().split('').reversed.join();
  }

  // ── Aircraft Registration ──────────────────────────────────────────────────

  Widget _buildAircraftRegField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: _FigmaStyledField(
        controller: _aircraftRegistrationController,
        hintText: 'Enter tail number (e.g., A6-AVR)',
        validator: (v) => v == null || v.isEmpty ? 'Required' : null,
      ),
    );
  }

  // ── Schedule / DateTime ───────────────────────────────────────────────────

  Widget _buildScheduleField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: GestureDetector(
        onTap: _pickDateTime,
        child: AbsorbPointer(
          child: _FigmaStyledField(
            controller: _requestedFuelingTimeController,
            hintText: 'Select date & time',
            readOnly: true,
            suffixIcon: const Icon(
              LucideIcons.clock,
              color: AppColors.inkMuted,
              size: AppDimensions.iconSm,
            ),
            validator: (v) => v == null || v.isEmpty ? 'Required' : null,
          ),
        ),
      ),
    );
  }

  // ── Notes ──────────────────────────────────────────────────────────────────

  Widget _buildNotesField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: _FigmaStyledField(
        controller: _notesController,
        hintText: 'Any additional information for the supplier…',
        maxLines: 3,
      ),
    );
  }

  // ── Price Summary Card ─────────────────────────────────────────────────────

  Widget _buildPriceSummaryCard() {
    final quantity = int.tryParse(_quantityController.text) ?? 0;
    final pricePerLitre = widget.supplier.priceForFuel(
      _fuelTypeController.text,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Estimated Total',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.ink,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '£${_totalPrice.toStringAsFixed(2)}',
                  style: AppTextStyles.subheading.copyWith(
                    color: AppColors.coral,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (quantity > 0) ...[
              const SizedBox(height: AppSpacing.xxs),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${_formatLitres(quantity)} L × £${pricePerLitre.toStringAsFixed(2)}/L',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.inkMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Sticky Bottom Button ───────────────────────────────────────────────────

  Widget _buildStickyButton() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: AppButton.primary(
          text: 'Review Order',
          onPressed: (_isSubmitting || !_isFormValid) ? null : _submitRequest,
          isLoading: _isSubmitting,
          isFullWidth: true,
        ),
      ),
    );
  }
}

// ── Shared Figma-styled input field ──────────────────────────────────────────

/// Plain TextFormField styled to Figma spec:
/// fill = 0xFFF5F7FA, no border at rest, navy 1.5px when focused.
class _FigmaStyledField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool readOnly;
  final int? maxLines;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  const _FigmaStyledField({
    required this.controller,
    required this.hintText,
    this.readOnly = false,
    this.maxLines = 1,
    this.suffixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      maxLines: maxLines,
      validator: validator,
      style: AppTextStyles.body.copyWith(color: AppColors.ink),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: AppTextStyles.body.copyWith(color: AppColors.inkSubtle),
        filled: true,
        fillColor: AppColors.surfaceLow,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );
  }
}

// ── Stepper Button ─────────────────────────────────────────────────────────

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepperButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
          color: AppColors.surface,
        ),
        child: Center(
          child: Icon(
            icon,
            size: AppDimensions.iconSm,
            color: AppColors.inkMuted,
          ),
        ),
      ),
    );
  }
}
