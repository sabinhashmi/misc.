import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/suppliers/data/models/review.dart';
import 'package:avira_aviations/features/home/data/models/recent_order.dart';

/// Abstract interface for fuel supplier data operations
abstract class FuelSupplierRepository {
  /// Fetch all airports
  Future<List<Airport>> getAirports();

  /// Fetch all suppliers
  Future<List<Supplier>> getSuppliers();

  /// Fetch suppliers for a specific airport code
  Future<List<Supplier>> getSuppliersForAirport(String airportCode);

  /// Fetch a specific airport by its code
  Future<Airport?> getAirportByCode(String code);

  /// Fetch a specific supplier by its ID
  Future<Supplier?> getSupplierById(String id);

  /// Fetch recent orders
  Future<List<RecentOrder>> getRecentOrders();

  /// Fetch orders by status
  Future<List<RecentOrder>> getOrdersByStatus(List<String> statuses);

  /// Fetch reviews for a specific supplier
  Future<List<Review>> getReviewsForSupplier(String supplierId);

  /// Fetch airports where a supplier operates
  Future<List<Airport>> getAirportsForSupplier(String supplierId);

  /// Search airports by query
  Future<List<Airport>> searchAirports(String query);
}
