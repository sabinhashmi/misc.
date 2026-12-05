import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations/features/suppliers/data/repositories/fuel_supplier_repository.dart';
import 'package:avira_aviations/features/suppliers/data/repositories/supabase_fuel_supplier_repository.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/suppliers/data/models/review.dart';
import 'package:avira_aviations/features/home/data/models/recent_order.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';

/// Provider for the fuel supplier repository
final fuelSupplierRepositoryProvider = Provider<FuelSupplierRepository>((ref) {
  return SupabaseFuelSupplierRepository();
});

/// Future provider to fetch all airports
final airportsProvider = FutureProvider((ref) async {
  final repository = ref.watch(fuelSupplierRepositoryProvider);
  return repository.getAirports();
});

/// Future provider to fetch all suppliers
final suppliersProvider = FutureProvider((ref) async {
  final repository = ref.watch(fuelSupplierRepositoryProvider);
  return repository.getSuppliers();
});

/// Future provider to fetch recent orders.
/// autoDispose so a stale list never survives a logout/login boundary.
final recentOrdersProvider =
    FutureProvider.autoDispose<List<RecentOrder>>((ref) async {
  final repository = ref.watch(fuelSupplierRepositoryProvider);
  return repository.getRecentOrders();
});

/// Future provider to fetch suppliers for a specific airport
final suppliersForAirportProvider =
    FutureProvider.family<List<Supplier>, String>((ref, code) async {
      final repository = ref.watch(fuelSupplierRepositoryProvider);
      return repository.getSuppliersForAirport(code);
    });

/// Future provider to fetch a specific airport by code
final airportByCodeProvider = FutureProvider.family<Airport?, String>((
  ref,
  code,
) async {
  final repository = ref.watch(fuelSupplierRepositoryProvider);
  return repository.getAirportByCode(code);
});

/// Future provider to fetch reviews for a specific supplier
final reviewsForSupplierProvider = FutureProvider.family<List<Review>, String>((
  ref,
  id,
) async {
  final repository = ref.watch(fuelSupplierRepositoryProvider);
  return repository.getReviewsForSupplier(id);
});

/// Future provider to fetch airports for a specific supplier
final airportsForSupplierProvider =
    FutureProvider.family<List<Airport>, String>((ref, id) async {
      final repository = ref.watch(fuelSupplierRepositoryProvider);
      return repository.getAirportsForSupplier(id);
    });

/// Future provider to fetch orders by status.
/// Key is a comma-joined string (e.g. "pending,accepted") to get value equality
/// and proper provider caching across identical status sets.
final ordersByStatusProvider = FutureProvider.family<List<RecentOrder>, String>(
  (ref, statusKey) async {
    final statuses = statusKey.split(',');
    final repository = ref.watch(fuelSupplierRepositoryProvider);
    return repository.getOrdersByStatus(statuses);
  },
);

/// Stream provider for real-time order updates.
/// Directly streams from v_pilot_orders filtered by pilot_id for efficiency.
final ordersStreamProvider = StreamProvider.autoDispose<List<RecentOrder>>((
  ref,
) {
  ref.watch(authStateProvider);

  final client = Supabase.instance.client;
  final user = client.auth.currentUser;
  if (user == null) return const Stream.empty();

  return client
      .from('v_pilot_orders')
      .stream(primaryKey: ['id'])
      .eq('pilot_id', user.id)
      .order('created_at', ascending: false)
      .map((data) => data.map((json) => RecentOrder.fromJson(json)).toList());
});
