import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';

// ─── Profile Data Model ───────────────────────────────────────────────────────

class PilotProfile {
  final String id;
  final String fullName;
  final String? email;
  final String? phone;
  final String? companyName;
  final String? avatarUrl;
  final String? licenseNumber;
  final String? aircraftRegistration;
  final String? aircraftType;
  final String? homeAirportIata;
  final String? preferredFuelType;
  final DateTime? memberSince;

  const PilotProfile({
    required this.id,
    required this.fullName,
    this.email,
    this.phone,
    this.companyName,
    this.avatarUrl,
    this.licenseNumber,
    this.aircraftRegistration,
    this.aircraftType,
    this.homeAirportIata,
    this.preferredFuelType,
    this.memberSince,
  });
}

// ─── Computed Stats Model ─────────────────────────────────────────────────────

class PilotStats {
  final double totalSpend;
  final int orderCount;
  final int uniqueAirports;
  final int completedOrders;

  const PilotStats({
    required this.totalSpend,
    required this.orderCount,
    required this.uniqueAirports,
    required this.completedOrders,
  });

  String get totalSpendLabel {
    if (totalSpend >= 1000) {
      return '£${(totalSpend / 1000).toStringAsFixed(1)}k';
    }
    return '£${totalSpend.toStringAsFixed(0)}';
  }

  String get orderCountLabel => orderCount.toString();
  String get uniqueAirportsLabel => uniqueAirports.toString();
}

// ─── Profile Row Provider ─────────────────────────────────────────────────────

/// Fetches the full profiles row for the current authenticated user.
/// autoDispose so the cache drops the moment no screen is watching it —
/// prevents user A's profile from bleeding into user B's session if the
/// signOut invalidate ever races the next sign-in.
final pilotProfileProvider = FutureProvider.autoDispose<PilotProfile?>((ref) async {
  final client = Supabase.instance.client;
  final user = client.auth.currentUser;
  if (user == null) return null;

  try {
    final row = await client
        .from('profiles')
        .select(
          'id, full_name, phone, avatar_url, created_at, pilot_profiles(license_number, aircraft_registration, aircraft_type, home_airport_iata, preferred_fuel_type)',
        )
        .eq('id', user.id)
        .maybeSingle();

    if (row == null) {
      // Graceful fallback: build from auth metadata only
      return PilotProfile(
        id: user.id,
        fullName: user.userMetadata?['full_name'] as String? ?? 'Pilot',
        email: user.email,
        phone: user.userMetadata?['phone'] as String?,
        companyName: user.userMetadata?['company_name'] as String?,
        avatarUrl: null,
        licenseNumber: null,
        aircraftRegistration:
            user.userMetadata?['aircraft_registration'] as String?,
        memberSince: DateTime.tryParse(user.createdAt),
      );
    }

    final pilotProfileData = row['pilot_profiles'] as Map<String, dynamic>?;

    return PilotProfile(
      id: user.id,
      fullName:
          row['full_name'] as String? ??
          user.userMetadata?['full_name'] as String? ??
          'Pilot',
      email: user.email,
      phone: row['phone'] as String?,
      avatarUrl: row['avatar_url'] as String?,
      licenseNumber: pilotProfileData?['license_number'] as String?,
      aircraftRegistration:
          pilotProfileData?['aircraft_registration'] as String? ??
          user.userMetadata?['aircraft_registration'] as String?,
      aircraftType: pilotProfileData?['aircraft_type'] as String?,
      homeAirportIata: pilotProfileData?['home_airport_iata'] as String?,
      preferredFuelType: pilotProfileData?['preferred_fuel_type'] as String?,
      memberSince: row['created_at'] != null
          ? DateTime.tryParse(row['created_at'] as String)
          : null,
    );
  } catch (_) {
    // Network / column-missing fallback — never crash the screen
    return PilotProfile(
      id: user.id,
      fullName: user.userMetadata?['full_name'] as String? ?? 'Pilot',
      email: user.email,
      aircraftRegistration:
          user.userMetadata?['aircraft_registration'] as String?,
      memberSince: null,
    );
  }
});

// ─── Live Stats Provider ──────────────────────────────────────────────────────

/// Derives real-time pilot statistics from the existing ordersStreamProvider.
/// Automatically updates whenever orders change (reactive to Supabase changes).
final pilotStatsProvider = Provider<AsyncValue<PilotStats>>((ref) {
  final ordersAsync = ref.watch(ordersStreamProvider);

  return ordersAsync.whenData((orders) {
    final totalSpend = orders
        .where((o) => o.status == 'completed')
        .fold<double>(0.0, (sum, o) => sum + o.totalAmount);

    final uniqueAirports = orders.map((o) => o.airportIata).toSet().length;

    final completedOrders = orders.where((o) => o.status == 'completed').length;

    return PilotStats(
      totalSpend: totalSpend,
      orderCount: orders.length,
      uniqueAirports: uniqueAirports,
      completedOrders: completedOrders,
    );
  });
});
