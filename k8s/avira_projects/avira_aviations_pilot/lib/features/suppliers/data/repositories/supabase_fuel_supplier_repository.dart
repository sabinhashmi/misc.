import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/suppliers/data/models/review.dart';
import 'package:avira_aviations/features/home/data/models/recent_order.dart';
import 'package:avira_aviations/features/suppliers/data/repositories/fuel_supplier_repository.dart';

class SupabaseFuelSupplierRepository implements FuelSupplierRepository {
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Future<List<Airport>> getAirports() async {
    final response = await _client
        .from('airports')
        .select()
        .eq('is_active', true);
    return (response as List).map((json) => Airport.fromJson(json)).toList();
  }

  @override
  Future<List<Supplier>> getSuppliers() async {
    final response = await _client
        .from('suppliers_at_airport')
        .select('*, supplier_hq_profiles(*)');

    return (response as List).map((json) {
      final hq = json['supplier_hq_profiles'] as Map<String, dynamic>;
      final flatJson = Map<String, dynamic>.from(json);
      flatJson['company_name'] = hq['company_name'];
      flatJson['logo_url'] = hq['logo_url'];
      flatJson['brand_color_primary'] = hq['brand_color_primary'];
      flatJson['brand_color_secondary'] = hq['brand_color_secondary'];
      return Supplier.fromJson(flatJson);
    }).toList();
  }

  @override
  Future<List<Supplier>> getSuppliersForAirport(String airportIata) async {
    final response = await _client
        .from('suppliers_at_airport')
        .select('*, supplier_hq_profiles(*)')
        .eq('airport_iata', airportIata)
        .eq('is_available', true);

    final rawList = (response as List).cast<Map<String, dynamic>>();
    if (rawList.isEmpty) return [];

    final saaIds = rawList.map((r) => r['id'] as String).toList();
    final priceRows = await _client
        .from('supplier_airport_fuel_prices')
        .select()
        .inFilter('supplier_airport_id', saaIds);

    final priceMap = <String, Map<String, double>>{};
    for (final row in (priceRows as List).cast<Map<String, dynamic>>()) {
      final sid = row['supplier_airport_id'] as String;
      final fuel = row['fuel_type'] as String;
      final price = (row['price_per_litre_gbp'] as num).toDouble();
      (priceMap[sid] ??= {})[fuel] = price;
    }

    return rawList.map((json) {
      final hq = json['supplier_hq_profiles'] as Map<String, dynamic>;
      final flatJson = Map<String, dynamic>.from(json);
      flatJson['company_name'] = hq['company_name'];
      flatJson['logo_url'] = hq['logo_url'];
      flatJson['brand_color_primary'] = hq['brand_color_primary'];
      flatJson['brand_color_secondary'] = hq['brand_color_secondary'];
      flatJson['fuel_price_map'] = priceMap[json['id'] as String] ?? {};
      return Supplier.fromJson(flatJson);
    }).toList();
  }

  @override
  Future<Airport?> getAirportByCode(String iataCode) async {
    final response = await _client
        .from('airports')
        .select()
        .eq('iata_code', iataCode)
        .maybeSingle();

    if (response == null) return null;
    return Airport.fromJson(response);
  }

  @override
  Future<Supplier?> getSupplierById(String id) async {
    final response = await _client
        .from('suppliers_at_airport')
        .select('*, supplier_hq_profiles(*)')
        .eq('id', id)
        .maybeSingle();

    if (response == null) return null;

    final priceRows = await _client
        .from('supplier_airport_fuel_prices')
        .select()
        .eq('supplier_airport_id', id);

    final fuelPriceMap = <String, double>{
      for (final row in (priceRows as List).cast<Map<String, dynamic>>())
        row['fuel_type'] as String: (row['price_per_litre_gbp'] as num)
            .toDouble(),
    };

    final hq = response['supplier_hq_profiles'] as Map<String, dynamic>;
    final flatJson = Map<String, dynamic>.from(response);
    flatJson['company_name'] = hq['company_name'];
    flatJson['logo_url'] = hq['logo_url'];
    flatJson['brand_color_primary'] = hq['brand_color_primary'];
    flatJson['brand_color_secondary'] = hq['brand_color_secondary'];
    flatJson['fuel_price_map'] = fuelPriceMap;
    return Supplier.fromJson(flatJson);
  }

  @override
  Future<List<RecentOrder>> getRecentOrders() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    // Use v_pilot_orders to stay consistent with ordersStreamProvider
    // and get airport_name from the view's join.
    final response = await _client
        .from('v_pilot_orders')
        .select()
        .eq('pilot_id', user.id)
        .order('created_at', ascending: false)
        .limit(10);

    return (response as List)
        .map((json) => RecentOrder.fromJson(json))
        .toList();
  }

  @override
  Future<List<RecentOrder>> getOrdersByStatus(List<String> statuses) async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final response = await _client
        .from('v_pilot_orders')
        .select()
        .eq('pilot_id', user.id)
        .inFilter('status', statuses)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => RecentOrder.fromJson(json))
        .toList();
  }

  @override
  Future<List<Review>> getReviewsForSupplier(String supplierId) async {
    // Reviews are not priority for this sprint, returning empty
    return [];
  }

  @override
  Future<List<Airport>> getAirportsForSupplier(String hqId) async {
    final response = await _client
        .from('suppliers_at_airport')
        .select('airports(*)')
        .eq('supplier_hq_id', hqId);

    return (response as List)
        .map((json) => Airport.fromJson(json['airports']))
        .toList();
  }

  @override
  Future<List<Airport>> searchAirports(String query) async {
    if (query.isEmpty) return getAirports();

    final response = await _client
        .from('airports')
        .select()
        .eq('is_active', true)
        .or(
          'name.ilike.%$query%,iata_code.ilike.%$query%,city.ilike.%$query%,country.ilike.%$query%',
        );

    return (response as List).map((json) => Airport.fromJson(json)).toList();
  }
}
