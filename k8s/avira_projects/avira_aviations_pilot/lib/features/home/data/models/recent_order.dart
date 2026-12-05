import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/core/utils/utils.dart';

class RecentOrder {
  final String id;
  final String referenceCode;
  final String airportIata;
  final String? _resolvedAirportName;
  final String? supplierAtAirportId;
  final String supplierName;
  final String status;
  final String fuelType;
  final int quantity;
  final double totalAmount;
  final DateTime requestedDate;
  final String requestedTime;
  final String? supplierMessage;
  final String? infoRequestMessage;
  final String? infoRequestResponse;
  final DateTime? infoRequestRespondedAt;
  final String? terminal;
  final String? trustapTransactionId;
  final String? escrowStatus;
  final DateTime? pilotConfirmedAt;
  final DateTime? supplierConfirmedAt;

  const RecentOrder({
    required this.id,
    required this.referenceCode,
    required this.airportIata,
    String? airportName,
    this.supplierAtAirportId,
    required this.supplierName,
    required this.status,
    required this.fuelType,
    required this.quantity,
    required this.totalAmount,
    required this.requestedDate,
    required this.requestedTime,
    this.supplierMessage,
    this.infoRequestMessage,
    this.infoRequestResponse,
    this.infoRequestRespondedAt,
    this.terminal,
    this.trustapTransactionId,
    this.escrowStatus,
    this.pilotConfirmedAt,
    this.supplierConfirmedAt,
  }) : _resolvedAirportName = airportName;

  factory RecentOrder.fromJson(Map<String, dynamic> json) {
    // supplier name may come from a join (future), a view field (stream), or be absent
    final supplierData = json['supplier_hq_profiles'];
    final supplierName =
        json['supplier_name'] as String? ??
        (supplierData is Map
            ? (supplierData['company_name'] as String?)
            : null) ??
        'Supplier';

    return RecentOrder(
      id: json['id'] as String,
      referenceCode: json['reference_code'] as String? ?? '...',
      airportIata: json['airport_iata'] as String,
      airportName: json['airport_name'] as String?,
      supplierAtAirportId: json['supplier_at_airport_id'] as String?,
      supplierName: supplierName,
      status: json['status'] as String,
      fuelType: normaliseFuelTypeLabel(json['fuel_type'] as String),
      quantity: (json['quantity_litres'] as num).toInt(),
      totalAmount: (json['total_gbp'] as num?)?.toDouble() ?? 0.0,
      requestedDate: DateTime.parse(json['requested_date'] as String),
      requestedTime: json['requested_time'] as String,
      supplierMessage:
          (json['supplier_response_notes'] as String?)?.isNotEmpty == true
          ? json['supplier_response_notes'] as String
          : json['info_request_message'] as String?,
      infoRequestMessage: json['info_request_message'] as String?,
      infoRequestResponse: json['info_request_response'] as String?,
      infoRequestRespondedAt: json['info_request_responded_at'] != null
          ? DateTime.parse(json['info_request_responded_at'] as String)
          : null,
      terminal: json['terminal'] as String?,
      trustapTransactionId: json['trustap_transaction_id'] as String?,
      escrowStatus: json['trustap_escrow_status'] as String?,
      pilotConfirmedAt: json['pilot_confirmed_at'] != null
          ? DateTime.parse(json['pilot_confirmed_at'] as String)
          : null,
      supplierConfirmedAt: json['supplier_confirmed_at'] != null
          ? DateTime.parse(json['supplier_confirmed_at'] as String)
          : null,
    );
  }

  Color get statusColor {
    switch (status) {
      case 'pending':
      case 'payment_pending':
      case 'payment_held':
      case 'supplier_notified':
        return AppColors.warning;
      case 'accepted':
      case 'completed':
        return AppColors.success;
      case 'rejected':
      case 'cancelled':
        return AppColors.error;
      case 'in_progress':
        return AppColors.info;
      default:
        return AppColors.inkMuted;
    }
  }

  Color get statusBackgroundColor {
    switch (status) {
      case 'pending':
      case 'payment_pending':
      case 'payment_held':
      case 'supplier_notified':
        return AppColors.warningTint;
      case 'accepted':
      case 'completed':
        return AppColors.successTint;
      case 'rejected':
      case 'cancelled':
        return AppColors.errorTint;
      case 'in_progress':
        return AppColors.infoTint;
      default:
        return AppColors.surfaceDim;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'in_progress':
        return 'Fueling';
      case 'info_requested':
        return 'Info Requested';
      case 'payment_pending':
        return 'Payment Pending';
      case 'payment_held':
        return 'Payment Held';
      case 'supplier_notified':
        return 'Awaiting Review';
      case 'accepted':
        return 'Accepted';
      case 'rejected':
        return 'Rejected';
      case 'cancelled':
        return 'Cancelled';
      case 'completed':
        return 'Completed';
      case 'pending':
        return 'Pending';
      default:
        return status
            .split('_')
            .map(
              (w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}',
            )
            .join(' ');
    }
  }

  String get amountLabel => '£${totalAmount.toStringAsFixed(2)}';

  String get airportName => _resolvedAirportName ?? airportIata;

  String get requestDate {
    return '${requestedDate.day}/${requestedDate.month}/${requestedDate.year}';
  }
}
