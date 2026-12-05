// ignore_for_file: constant_identifier_names

// =============================================================================
// ORDER STATUS
// =============================================================================

enum OrderStatus {
  pending,
  paymentPending,
  paymentHeld,
  supplierNotified,
  accepted,
  rejected,
  infoRequested,
  inProgress,
  completed,
  cancelled,
}

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
    OrderStatus.pending => 'Pending',
    OrderStatus.paymentPending => 'Payment Pending',
    OrderStatus.paymentHeld => 'Payment Held',
    OrderStatus.supplierNotified => 'Supplier Notified',
    OrderStatus.accepted => 'Accepted',
    OrderStatus.rejected => 'Rejected',
    OrderStatus.infoRequested => 'Info Requested',
    OrderStatus.inProgress => 'In Progress',
    OrderStatus.completed => 'Completed',
    OrderStatus.cancelled => 'Cancelled',
  };

  /// Returns a badge variant string compatible with DSBadge.
  String get badgeVariant => switch (this) {
    OrderStatus.pending ||
    OrderStatus.paymentPending ||
    OrderStatus.supplierNotified => 'pending',
    OrderStatus.paymentHeld ||
    OrderStatus.accepted ||
    OrderStatus.inProgress => 'inProgress',
    OrderStatus.infoRequested => 'warning',
    OrderStatus.completed => 'completed',
    OrderStatus.rejected || OrderStatus.cancelled => 'cancelled',
    // Dart exhaustive switch doesn't need a default here, but the
    // wildcard below satisfies older SDK analysis rules.
    // ignore: unreachable_switch_case
    _ => 'neutral',
  };

  static OrderStatus fromLabel(String label) {
    return OrderStatus.values.firstWhere(
      (s) => s.label == label,
      orElse: () => OrderStatus.pending,
    );
  }
}

// =============================================================================
// FUEL TYPE
// =============================================================================

enum FuelType { jetA, avgas100LL, saf }

extension FuelTypeX on FuelType {
  String get label => switch (this) {
    FuelType.jetA => 'Jet-A',
    FuelType.avgas100LL => 'Avgas 100LL',
    FuelType.saf => 'SAF',
  };

  static FuelType fromLabel(String label) {
    final normalized = label
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll('-', '');
    return FuelType.values.firstWhere((f) {
      final fLabel = f.label
          .toLowerCase()
          .replaceAll('_', '')
          .replaceAll('-', '');
      return fLabel == normalized ||
          (f == FuelType.jetA && normalized == 'jeta1');
    }, orElse: () => FuelType.jetA);
  }
}

// =============================================================================
// STATUS HISTORY ENTRY
// =============================================================================

class StatusHistoryEntry {
  final OrderStatus status;
  final DateTime timestamp;
  final String? note;

  const StatusHistoryEntry({
    required this.status,
    required this.timestamp,
    this.note,
  });
}

// =============================================================================
// ORDER MODEL
// =============================================================================

class OrderModel {
  final String id;
  final String referenceCode;
  final String pilotName;
  final String pilotEmail;
  final String aircraftReg;
  final String aircraftType;
  final String airportIata;
  final String airportName;
  final FuelType fuelType;
  final double quantityLitres;
  final double pricePerLitre;
  final double totalGbp;
  final OrderStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? supplierResponseNotes;
  final String? infoRequestMessage;
  final List<StatusHistoryEntry> statusHistory;

  const OrderModel({
    required this.id,
    required this.referenceCode,
    required this.pilotName,
    required this.pilotEmail,
    required this.aircraftReg,
    required this.aircraftType,
    required this.airportIata,
    required this.airportName,
    required this.fuelType,
    required this.quantityLitres,
    required this.pricePerLitre,
    required this.totalGbp,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.supplierResponseNotes,
    this.infoRequestMessage,
    this.statusHistory = const [],
  });

  OrderModel copyWith({
    String? id,
    String? referenceCode,
    String? pilotName,
    String? pilotEmail,
    String? aircraftReg,
    String? aircraftType,
    String? airportIata,
    String? airportName,
    FuelType? fuelType,
    double? quantityLitres,
    double? pricePerLitre,
    double? totalGbp,
    OrderStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? supplierResponseNotes,
    String? infoRequestMessage,
    List<StatusHistoryEntry>? statusHistory,
  }) {
    return OrderModel(
      id: id ?? this.id,
      referenceCode: referenceCode ?? this.referenceCode,
      pilotName: pilotName ?? this.pilotName,
      pilotEmail: pilotEmail ?? this.pilotEmail,
      aircraftReg: aircraftReg ?? this.aircraftReg,
      aircraftType: aircraftType ?? this.aircraftType,
      airportIata: airportIata ?? this.airportIata,
      airportName: airportName ?? this.airportName,
      fuelType: fuelType ?? this.fuelType,
      quantityLitres: quantityLitres ?? this.quantityLitres,
      pricePerLitre: pricePerLitre ?? this.pricePerLitre,
      totalGbp: totalGbp ?? this.totalGbp,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      supplierResponseNotes:
          supplierResponseNotes ?? this.supplierResponseNotes,
      infoRequestMessage: infoRequestMessage ?? this.infoRequestMessage,
      statusHistory: statusHistory ?? this.statusHistory,
    );
  }
}

// =============================================================================
// AIRPORT MODEL
// =============================================================================

class AirportModel {
  /// Non-null when the airport is one this supplier operates at
  /// (comes from `suppliers_at_airport.id`). Null for global airport listings.
  final String? supplierAirportId;
  final String iataCode;
  final String icaoCode;
  final String name;
  final String city;
  final String country;
  final String timezone;
  final double lat;
  final double lng;
  final bool isActive;

  /// Per-fuel-type prices. Key = FuelType, value = price per litre GBP.
  /// Empty for airports from the global list (no supplier relationship).
  final Map<FuelType, double> fuelPrices;
  final int totalOrders;
  final double totalVolumeLitres;
  final double totalRevenueGbp;

  const AirportModel({
    this.supplierAirportId,
    required this.iataCode,
    required this.icaoCode,
    required this.name,
    required this.city,
    required this.country,
    required this.timezone,
    required this.lat,
    required this.lng,
    required this.isActive,
    required this.fuelPrices,
    required this.totalOrders,
    required this.totalVolumeLitres,
    required this.totalRevenueGbp,
  });

  /// Fuel types offered — derived from which types have a price entry.
  List<FuelType> get fuelTypesAvailable => fuelPrices.keys.toList();

  /// Convenience: price for a specific fuel type, or 0 if not offered.
  double priceFor(FuelType type) => fuelPrices[type] ?? 0.0;
}

// =============================================================================
// NOTIFICATION MODEL
// =============================================================================

enum NotificationType {
  orderNew,
  orderAccepted,
  orderCompleted,
  orderCancelled,
  payment,
  system,
  alert,
}

class NotificationModel {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool isRead;
  final String? orderId;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.timestamp,
    required this.isRead,
    this.orderId,
  });

  NotificationModel copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? body,
    DateTime? timestamp,
    bool? isRead,
    String? orderId,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      orderId: orderId ?? this.orderId,
    );
  }
}

// =============================================================================
// ACTIVITY EVENT
// =============================================================================

enum ActivityEventType {
  orderCreated,
  statusChanged,
  paymentReceived,
  orderCompleted,
  orderCancelled,
  airportAdded,
  systemAlert,
}

class ActivityEvent {
  final String title;
  final String? subtitle;
  final DateTime timestamp;
  final ActivityEventType type;

  const ActivityEvent({
    required this.title,
    this.subtitle,
    required this.timestamp,
    required this.type,
  });
}

// =============================================================================
// DASHBOARD KPIS
// =============================================================================

class DashboardKpis {
  final int awaitingPaymentOrders;
  final int needsActionOrders;
  final int inProgressOrders;
  final int completedToday;
  final double revenueToday;
  final double pendingTrend;
  final double inProgressTrend;
  final double completedTrend;
  final double revenueTrend;

  // Backward compatibility
  int get pendingOrders => awaitingPaymentOrders + needsActionOrders;

  const DashboardKpis({
    required this.awaitingPaymentOrders,
    required this.needsActionOrders,
    required this.inProgressOrders,
    required this.completedToday,
    required this.revenueToday,
    required this.pendingTrend,
    required this.inProgressTrend,
    required this.completedTrend,
    required this.revenueTrend,
  });
}

// =============================================================================
// USER PROFILE
// =============================================================================

class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final String role;
  final String? avatarUrl;
  final String? companyName;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.avatarUrl,
    this.companyName,
  });

  UserProfile copyWith({
    String? id,
    String? fullName,
    String? email,
    String? role,
    String? avatarUrl,
    String? companyName,
  }) {
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      companyName: companyName ?? this.companyName,
    );
  }
}
