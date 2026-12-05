import 'package:avira_aviations/core/utils/utils.dart';

class Supplier {
  final String id;
  final String hqId;
  final String companyName;
  final String? logoUrl;
  final String brandColorPrimary;
  final String brandColorSecondary;
  final String branchName;
  final String airportIata;
  final List<String> availableTerminals;
  final List<String> fuelTypesAvailable;
  final double pricePerLitreGbp;
  final int minimumOrderLitres;
  final int maximumOrderLitres;
  final String operatingHoursStart;
  final String operatingHoursEnd;
  final int turnaroundMinutes;
  final bool isAvailable;
  final double rating;
  final String? notes;
  // Per-fuel-type prices from supplier_airport_fuel_prices.
  // Keys are canonical labels (e.g. 'Jet-A', 'SAF', 'Avgas 100LL').
  final Map<String, double> fuelPriceMap;

  const Supplier({
    required this.id,
    required this.hqId,
    required this.companyName,
    this.logoUrl,
    required this.brandColorPrimary,
    required this.brandColorSecondary,
    required this.branchName,
    required this.airportIata,
    required this.availableTerminals,
    required this.fuelTypesAvailable,
    required this.pricePerLitreGbp,
    required this.minimumOrderLitres,
    required this.maximumOrderLitres,
    required this.operatingHoursStart,
    required this.operatingHoursEnd,
    required this.turnaroundMinutes,
    required this.isAvailable,
    required this.rating,
    this.notes,
    this.fuelPriceMap = const {},
  });

  /// Returns the price for a specific fuel type label.
  /// Falls back to [pricePerLitreGbp] if no per-fuel price exists.
  double priceForFuel(String fuelTypeLabel) {
    final key = normaliseFuelTypeLabel(fuelTypeLabel);
    return fuelPriceMap[key] ?? pricePerLitreGbp;
  }

  factory Supplier.fromJson(Map<String, dynamic> json) {
    // This expects a joined result from suppliers_at_airport and supplier_hq_profiles
    final rawPriceMap = (json['fuel_price_map'] as Map<String, dynamic>? ?? {});
    final fuelPriceMap = rawPriceMap.map(
      (k, v) => MapEntry(normaliseFuelTypeLabel(k), (v as num).toDouble()),
    );
    return Supplier(
      id: json['id'] as String,
      hqId: json['supplier_hq_id'] as String,
      companyName: json['company_name'] as String,
      logoUrl: json['logo_url'] as String?,
      brandColorPrimary: json['brand_color_primary'] as String? ?? '#FF6B35',
      brandColorSecondary:
          json['brand_color_secondary'] as String? ?? '#1A1A2E',
      branchName: json['branch_name'] as String,
      airportIata: json['airport_iata'] as String,
      availableTerminals: List<String>.from(
        json['available_terminals'] as List,
      ),
      fuelTypesAvailable: List<String>.from(
        json['fuel_types_available'] as List,
      ).map((f) => normaliseFuelTypeLabel(f)).toList(),
      pricePerLitreGbp: (json['price_per_litre_gbp'] as num).toDouble(),
      minimumOrderLitres: json['minimum_order_litres'] as int,
      maximumOrderLitres: json['maximum_order_litres'] as int,
      operatingHoursStart: json['operating_hours_start'] as String,
      operatingHoursEnd: json['operating_hours_end'] as String,
      turnaroundMinutes: json['turnaround_minutes'] as int,
      isAvailable: json['is_available'] as bool? ?? true,
      rating: (json['rating'] as num).toDouble(),
      notes: json['notes'] as String?,
      fuelPriceMap: fuelPriceMap,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'supplier_hq_id': hqId,
      'company_name': companyName,
      'logo_url': logoUrl,
      'brand_color_primary': brandColorPrimary,
      'brand_color_secondary': brandColorSecondary,
      'branch_name': branchName,
      'airport_iata': airportIata,
      'available_terminals': availableTerminals,
      'fuel_types_available': fuelTypesAvailable,
      'price_per_litre_gbp': pricePerLitreGbp,
      'minimum_order_litres': minimumOrderLitres,
      'maximum_order_litres': maximumOrderLitres,
      'operating_hours_start': operatingHoursStart,
      'operating_hours_end': operatingHoursEnd,
      'turnaround_minutes': turnaroundMinutes,
      'is_available': isAvailable,
      'rating': rating,
      'notes': notes,
    };
  }

  String get name => companyName;
  String get avgResponseTime => '15 mins';
  String get typicalDelivery => '45 mins';
  bool get acceptsInstant => true;
  List<String> get paymentMethods => ['Credit Card', 'Corporate Account'];
  String get about =>
      'Leading aviation fuel supplier providing high-quality service.';
  List<String> get serviceAreas => [airportIata];
  int get minimumOrderSize => minimumOrderLitres;
  Map<String, String> get pricing => {'GBP': '£$pricePerLitreGbp'};
  String? get imageUrl => logoUrl;
  String get kycStatus => 'verified';
  int get reviewCount => 85;
  double get fees => 50.00;
  double get estimatedTotal => 1250.00;
}
