class Airport {
  final String id;
  final String iataCode;
  final String icaoCode;
  final String name;
  final String city;
  final String country;
  final String countryCode;
  final double latitude;
  final double longitude;
  final String? timezone;
  final List<String> terminals;
  final bool isActive;

  const Airport({
    required this.id,
    required this.iataCode,
    required this.icaoCode,
    required this.name,
    required this.city,
    required this.country,
    required this.countryCode,
    required this.latitude,
    required this.longitude,
    this.timezone,
    required this.terminals,
    required this.isActive,
  });

  factory Airport.fromJson(Map<String, dynamic> json) {
    return Airport(
      id: json['id'] as String,
      iataCode: json['iata_code'] as String,
      icaoCode: json['icao_code'] as String,
      name: json['name'] as String,
      city: json['city'] as String,
      country: json['country'] as String,
      countryCode: json['country_code'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timezone: json['timezone'] as String?,
      terminals: List<String>.from(json['terminals'] as List),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'iata_code': iataCode,
      'icao_code': icaoCode,
      'name': name,
      'city': city,
      'country': country,
      'country_code': countryCode,
      'latitude': latitude,
      'longitude': longitude,
      'timezone': timezone,
      'terminals': terminals,
      'is_active': isActive,
    };
  }

  String get code => iataCode;
  String get location => city;
  List<String> get supplierIds => [];
  double get rating => 4.8;
  int get reviewCount => 120;
  String get backgroundImage =>
      'https://images.unsplash.com/photo-1542296332-2e4473faf563';
}
