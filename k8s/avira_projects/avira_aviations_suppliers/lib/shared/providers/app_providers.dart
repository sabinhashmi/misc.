import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations_suppliers/shared/models/models.dart';

// ---------------------------------------------------------------------------
// Supabase client convenience getter
// ---------------------------------------------------------------------------

SupabaseClient get _supabase => Supabase.instance.client;

// ---------------------------------------------------------------------------
// Auth state monitor for cross-tab synchronization
// ---------------------------------------------------------------------------

/// True while user is in a password-recovery session (deep link from reset email).
class _PasswordRecoveryNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void update(bool value) => state = value;
}

final isPasswordRecoveryProvider =
    NotifierProvider<_PasswordRecoveryNotifier, bool>(
      _PasswordRecoveryNotifier.new,
    );

/// Monitors auth state changes for cross-tab synchronization and to drive
/// session-scoped cleanup. Reactions:
///  - signedOut: nuke all realtime channels so the next user does not inherit
///    the previous user's stream subscriptions; also clears recovery flag.
///  - tokenRefreshed: no-op — supabase_flutter swaps the bearer transparently.
///  - userUpdated: clears recovery flag once the new password is set.
///  - passwordRecovery: flips the recovery flag so the router can route to the
///    set-password screen instead of the dashboard.
final authStateMonitorProvider = Provider<void>((ref) {
  final subscription = _supabase.auth.onAuthStateChange.listen((data) {
    switch (data.event) {
      case AuthChangeEvent.passwordRecovery:
        ref.read(isPasswordRecoveryProvider.notifier).update(true);
        break;
      case AuthChangeEvent.signedOut:
        // Realtime teardown is fire-and-forget — the auth listener is sync,
        // and we must not block subsequent events on the channel close.
        try {
          unawaited(_supabase.removeAllChannels());
        } catch (_) {
          // realtime client may already be disposed; safe to ignore.
        }
        ref.read(isPasswordRecoveryProvider.notifier).update(false);
        break;
      case AuthChangeEvent.userUpdated:
        ref.read(isPasswordRecoveryProvider.notifier).update(false);
        break;
      default:
        break;
    }
  });
  ref.onDispose(() => subscription.cancel());
});

// ---------------------------------------------------------------------------
// Auth
// ---------------------------------------------------------------------------

/// Emits the current Supabase [User] or null when signed out.
final authStateProvider = StreamProvider<User?>((ref) {
  return _supabase.auth.onAuthStateChange.map((event) => event.session?.user);
});

/// Convenience boolean derived from [authStateProvider].
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider).whenOrNull(data: (u) => u != null) ??
      false;
});

/// Provider to track the initial loading state of authentication.
/// If true, the app is still waiting for the first auth state from Supabase.
final isAuthLoadingProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.isLoading;
});

// ---------------------------------------------------------------------------
// Dashboard KPIs
// ---------------------------------------------------------------------------

/// Derived synchronously from [ordersProvider] so KPIs update in real-time
/// whenever the order stream emits.
final dashboardKpisProvider = Provider<AsyncValue<DashboardKpis>>((ref) {
  final ordersAsync = ref.watch(ordersProvider);
  return ordersAsync.whenData((orders) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    return DashboardKpis(
      awaitingPaymentOrders: orders
          .where(
            (o) =>
                o.status == OrderStatus.pending ||
                o.status == OrderStatus.paymentPending,
          )
          .length,
      needsActionOrders: orders
          .where((o) => o.status == OrderStatus.supplierNotified)
          .length,
      inProgressOrders: orders
          .where(
            (o) =>
                o.status == OrderStatus.accepted ||
                o.status == OrderStatus.inProgress,
          )
          .length,
      completedToday: orders
          .where(
            (o) =>
                o.status == OrderStatus.completed &&
                o.updatedAt != null &&
                o.updatedAt!.isAfter(todayStart),
          )
          .length,
      revenueToday: orders
          .where(
            (o) =>
                o.status == OrderStatus.completed &&
                o.updatedAt != null &&
                o.updatedAt!.isAfter(todayStart),
          )
          .fold(0.0, (sum, o) => sum + o.totalGbp),
      pendingTrend: 0.0, // TODO: implement trends
      inProgressTrend: 0.0,
      completedTrend: 0.0,
      revenueTrend: 0.0,
    );
  });
});

// ---------------------------------------------------------------------------
// Orders — real-time stream via Supabase Realtime
// ---------------------------------------------------------------------------

final ordersProvider = StreamProvider<List<OrderModel>>((ref) {
  ref.watch(authStateProvider);
  final user = _supabase.auth.currentUser;
  if (user == null) return const Stream.empty();

  // v_supplier_orders enforces supplier isolation via
  // owner_profile_id = auth.uid() in the view definition.
  return _supabase
      .from('v_supplier_orders')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((data) => data.map(_orderFromJson).toList());
});

// ---------------------------------------------------------------------------
// Order filters
// ---------------------------------------------------------------------------

class OrderFilters {
  final List<OrderStatus> statuses;
  final String? airportIata;
  final String? searchQuery;

  const OrderFilters({
    this.statuses = const [],
    this.airportIata,
    this.searchQuery,
  });

  OrderFilters copyWith({
    List<OrderStatus>? statuses,
    String? airportIata,
    String? searchQuery,
  }) {
    return OrderFilters(
      statuses: statuses ?? this.statuses,
      airportIata: airportIata ?? this.airportIata,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

final orderFiltersProvider = StateProvider<OrderFilters>(
  (ref) => const OrderFilters(),
);

final filteredOrdersProvider = Provider<AsyncValue<List<OrderModel>>>((ref) {
  final ordersAsync = ref.watch(ordersProvider);
  final filters = ref.watch(orderFiltersProvider);

  return ordersAsync.whenData((orders) {
    var result = orders;

    if (filters.statuses.isNotEmpty) {
      result = result
          .where((o) => filters.statuses.contains(o.status))
          .toList();
    }

    if (filters.airportIata != null && filters.airportIata!.isNotEmpty) {
      result = result
          .where((o) => o.airportIata == filters.airportIata)
          .toList();
    }

    if (filters.searchQuery != null && filters.searchQuery!.isNotEmpty) {
      final q = filters.searchQuery!.toLowerCase();
      result = result
          .where(
            (o) =>
                o.id.toLowerCase().contains(q) ||
                o.pilotName.toLowerCase().contains(q) ||
                o.aircraftReg.toLowerCase().contains(q) ||
                o.airportName.toLowerCase().contains(q),
          )
          .toList();
    }

    return result;
  });
});

// ---------------------------------------------------------------------------
// Selected order (for detail drawer/sheet)
// ---------------------------------------------------------------------------

final selectedOrderProvider = StateProvider<OrderModel?>((ref) => null);

// ---------------------------------------------------------------------------
// Authoritative per-order status timeline — sourced from order_status_history.
// RLS allows suppliers to read history rows for orders owned by their HQ.
// ---------------------------------------------------------------------------

final orderStatusHistoryProvider = FutureProvider.autoDispose
    .family<List<StatusHistoryEntry>, String>((ref, orderId) async {
      final rows = await _supabase
          .from('order_status_history')
          .select('to_status, note, created_at')
          .eq('fuel_request_id', orderId)
          .order('created_at', ascending: true);
      return (rows as List)
          .cast<Map<String, dynamic>>()
          .map(
            (r) => StatusHistoryEntry(
              status: _parseOrderStatus(r['to_status'] as String? ?? 'pending'),
              timestamp: DateTime.parse(r['created_at'] as String),
              note: r['note'] as String?,
            ),
          )
          .toList();
    });

// ---------------------------------------------------------------------------
// Current HQ ID — resolves for both L0 (owner) and L1 (agent) users
// ---------------------------------------------------------------------------

final currentHqIdProvider = FutureProvider.autoDispose<String?>((ref) async {
  ref.watch(authStateProvider);
  final user = _supabase.auth.currentUser;
  if (user == null) return null;

  // User metadata carries hq_id for both roles when set at signup.
  final metaHqId = user.userMetadata?['hq_id'] as String?;
  if (metaHqId != null) return metaHqId;

  // Fallback for L0 accounts that may not have hq_id in metadata.
  // Surface DB errors instead of swallowing — caller decides how to recover.
  final result = await _supabase
      .from('supplier_hq_profiles')
      .select('id')
      .eq('owner_profile_id', user.id)
      .maybeSingle();
  return result?['id'] as String?;
});

// ---------------------------------------------------------------------------
// Airports — this supplier's operating airports (from suppliers_at_airport)
// ---------------------------------------------------------------------------

final airportsProvider = FutureProvider.autoDispose<List<AirportModel>>((
  ref,
) async {
  final hqId = await ref.watch(currentHqIdProvider.future);
  if (hqId == null) return [];

  try {
    final saaRows = await _supabase
        .from('suppliers_at_airport')
        .select()
        .eq('supplier_hq_id', hqId);

    final saaList = (saaRows as List).cast<Map<String, dynamic>>();
    if (saaList.isEmpty) return [];

    final saaIds = saaList.map((r) => r['id'] as String).toList();
    final iataCodes = saaList.map((r) => r['airport_iata'] as String).toList();

    // Fetch airport details and fuel prices in parallel
    final results = await Future.wait([
      _supabase.from('airports').select().inFilter('iata_code', iataCodes),
      _supabase
          .from('supplier_airport_fuel_prices')
          .select()
          .inFilter('supplier_airport_id', saaIds),
    ]);

    final airportMap = <String, Map<String, dynamic>>{
      for (final row in (results[0] as List).cast<Map<String, dynamic>>())
        row['iata_code'] as String: row,
    };

    // Group price rows by supplier_airport_id
    final priceMap = <String, List<Map<String, dynamic>>>{};
    for (final row in (results[1] as List).cast<Map<String, dynamic>>()) {
      final sid = row['supplier_airport_id'] as String;
      (priceMap[sid] ??= []).add(row);
    }

    return saaList
        .map((saa) {
          final airport = airportMap[saa['airport_iata'] as String];
          if (airport == null) return null;
          final prices = priceMap[saa['id'] as String] ?? [];
          return _airportFromJoinedJson(saa, airport, prices);
        })
        .whereType<AirportModel>()
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  } catch (e) {
    throw Exception('Failed to load airports: $e');
  }
});

/// All active airports in the global master list — used for the add-airport
/// picker so L0 can choose which airports they want to serve.
final allGlobalAirportsProvider =
    FutureProvider.autoDispose<List<AirportModel>>((ref) async {
      try {
        final response = await _supabase
            .from('airports')
            .select()
            .eq('is_active', true)
            .order('name');
        return (response as List)
            .map((json) => _airportFromJson(json as Map<String, dynamic>))
            .toList();
      } catch (e) {
        throw Exception('Failed to load global airports: $e');
      }
    });

final selectedAirportProvider = StateProvider<AirportModel?>((ref) => null);

// ---------------------------------------------------------------------------
// Notifications
// ---------------------------------------------------------------------------

final notificationsProvider = StreamProvider<List<NotificationModel>>((ref) {
  ref.watch(authStateProvider);
  final user = _supabase.auth.currentUser;
  if (user == null) return const Stream.empty();

  return _supabase
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('recipient_profile_id', user.id)
      .order('created_at', ascending: false)
      .limit(50)
      .map((data) => data.map(_notificationFromJson).toList());
});

final unreadCountProvider = Provider<int>((ref) {
  return ref
          .watch(notificationsProvider)
          .whenOrNull(data: (notes) => notes.where((n) => !n.isRead).length) ??
      0;
});

// ---------------------------------------------------------------------------
// Activity feed — refreshes whenever the orders stream emits
// ---------------------------------------------------------------------------

/// Derived from [ordersProvider] (already RLS-scoped to the current supplier)
/// so the activity feed only shows this supplier's own order history.
final activityFeedProvider = Provider<AsyncValue<List<StatusHistoryEntry>>>((
  ref,
) {
  final ordersAsync = ref.watch(ordersProvider);
  return ordersAsync.whenData((orders) {
    final allHistory = orders.expand((o) => o.statusHistory).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return allHistory.take(20).toList();
  });
});

// ---------------------------------------------------------------------------
// Available HQs — for the agent sign-up dropdown
// ---------------------------------------------------------------------------

/// Fetches all active supplier HQs (id + company_name only — no access_token).
final availableHqsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  try {
    final response = await _supabase
        .from('supplier_hq_profiles')
        .select('id, company_name')
        .eq('is_active', true)
        .order('company_name');
    return (response as List).cast<Map<String, dynamic>>();
  } catch (e) {
    throw Exception('Failed to load supplier HQs: $e');
  }
});

// ---------------------------------------------------------------------------
// User role — fetched from profiles table
// ---------------------------------------------------------------------------

/// Returns the role string ('supplier_hq' or 'supplier_agent') for the
/// currently signed-in user.  Emits null while loading.
final userRoleProvider = FutureProvider.autoDispose<String?>((ref) async {
  // Re-evaluate whenever auth state changes.
  ref.watch(authStateProvider);
  final user = _supabase.auth.currentUser;
  if (user == null) return null;

  // Surface errors — callers gate access on this; silent null = silent grant denial.
  final profile = await _supabase
      .from('profiles')
      .select('role, is_active')
      .eq('id', user.id)
      .maybeSingle();
  // Suspended agents must not retain a role-bearing session.
  if (profile != null && profile['is_active'] == false) {
    await _supabase.auth.signOut();
    return null;
  }
  return profile?['role'] as String?;
});

/// Convenience boolean — true when the signed-in user is an HQ owner (L0).
final isHQUserProvider = Provider<bool>((ref) {
  return ref
          .watch(userRoleProvider)
          .whenOrNull(data: (r) => r == 'supplier_hq') ??
      false;
});

// ---------------------------------------------------------------------------
// Org profile — HQ settings for the current L0 user
// ---------------------------------------------------------------------------

final orgProfileProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((
  ref,
) async {
  ref.watch(authStateProvider);
  final user = _supabase.auth.currentUser;
  if (user == null) return null;

  // L0 path: fetch by owner_profile_id
  var result = await _supabase
      .from('supplier_hq_profiles')
      .select('id, company_name, owner_profile_id')
      .eq('owner_profile_id', user.id)
      .maybeSingle();

  // L1 fallback via hq_id metadata
  if (result == null) {
    final metaHqId = user.userMetadata?['hq_id'] as String?;
    if (metaHqId != null) {
      result = await _supabase
          .from('supplier_hq_profiles')
          .select('id, company_name, owner_profile_id')
          .eq('id', metaHqId)
          .maybeSingle();
    }
  }
  return result;
});

// ---------------------------------------------------------------------------
// HQ Agents — L1 accounts registered under the current L0's HQ
// ---------------------------------------------------------------------------

/// Fetches all supplier_agent profiles belonging to the current HQ.
/// Only resolves when the caller is the HQ owner (enforced by the RPC).
final hqAgentsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) async {
    ref.watch(authStateProvider);
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    // Use currentHqIdProvider for proper L0 fallback resolution
    final hqId = await ref.watch(currentHqIdProvider.future);
    if (hqId == null) return [];

    try {
      final result = await _supabase.rpc(
        'get_hq_agents',
        params: {'p_hq_id': hqId},
      );
      return (result as List).cast<Map<String, dynamic>>();
    } catch (e) {
      throw Exception('Failed to load agents: $e');
    }
  },
);

// ---------------------------------------------------------------------------
// Alert banner dismissed state — keyed by banner ID so each banner
// can be dismissed independently within the session.
// ---------------------------------------------------------------------------

final alertBannerDismissedProvider = StateProvider<Set<String>>(
  (ref) => const {},
);

// Analytics date range filter
enum DateRange { last7Days, last30Days, last90Days, allTime }

extension DateRangeExt on DateRange {
  String get label => switch (this) {
    DateRange.last7Days => 'Last 7 days',
    DateRange.last30Days => 'Last 30 days',
    DateRange.last90Days => 'Last 90 days',
    DateRange.allTime => 'All time',
  };

  DateTime? get startDate => switch (this) {
    DateRange.last7Days => DateTime.now().subtract(const Duration(days: 7)),
    DateRange.last30Days => DateTime.now().subtract(const Duration(days: 30)),
    DateRange.last90Days => DateTime.now().subtract(const Duration(days: 90)),
    DateRange.allTime => null,
  };
}

final analyticsDateRangeProvider = StateProvider<DateRange>(
  (ref) => DateRange.last30Days,
);

// ---------------------------------------------------------------------------
// Order actions — all transitions go through SECURITY DEFINER RPCs.
// The RPCs enforce:
//   - caller owns the order (via fn_caller_owns_order)
//   - legal prior status (SELECT ... FOR UPDATE concurrency guard)
//   - audit log + pilot notification fire from triggers automatically
// Never write fuel_requests.status directly from the client.
// ---------------------------------------------------------------------------

Future<void> acceptOrder(String orderId) async {
  await _supabase.rpc(
    'supplier_accept_order',
    params: {'p_order_id': orderId},
  );
}

Future<void> rejectOrder(String orderId, {required String notes}) async {
  if (notes.trim().isEmpty) {
    throw ArgumentError('Rejection requires a reason');
  }
  await _supabase.rpc(
    'supplier_reject_order',
    params: {'p_order_id': orderId, 'p_notes': notes.trim()},
  );
}

Future<void> requestInfoOrder(String orderId, {required String message}) async {
  if (message.trim().isEmpty) {
    throw ArgumentError('Info request requires a message');
  }
  await _supabase.rpc(
    'supplier_request_info',
    params: {'p_order_id': orderId, 'p_message': message.trim()},
  );
}

Future<void> markOrderInProgress(String orderId) async {
  await _supabase.rpc(
    'supplier_mark_in_progress',
    params: {'p_order_id': orderId},
  );
}

Future<void> markOrderCompleted(String orderId) async {
  await _supabase.rpc(
    'supplier_mark_completed',
    params: {'p_order_id': orderId},
  );
}

/// Scrubs caller's PII via RPC. Caller MUST signOut after this resolves —
/// the auth.users row is purged out-of-band by a service-role job.
Future<void> requestAccountDeletion() async {
  await _supabase.rpc('request_account_deletion');
}

// ---------------------------------------------------------------------------
// Notification actions
// ---------------------------------------------------------------------------

Future<void> markNotificationRead(String notifId) async {
  await _supabase
      .from('notifications')
      .update({'is_read': true})
      .eq('id', notifId);
}

Future<void> markAllNotificationsRead(String userId) async {
  await _supabase
      .from('notifications')
      .update({'is_read': true})
      .eq('recipient_profile_id', userId)
      .eq('is_read', false);
}

// ---------------------------------------------------------------------------
// Profile actions
// ---------------------------------------------------------------------------

Future<void> saveProfile({
  required String userId,
  required String fullName,
  String? phone,
}) async {
  await _supabase
      .from('profiles')
      .update({
        'full_name': fullName.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      })
      .eq('id', userId);
}

// ---------------------------------------------------------------------------
// Org settings actions
// ---------------------------------------------------------------------------

Future<void> saveOrgSettings({
  required String hqId,
  required String companyName,
}) async {
  await _supabase
      .from('supplier_hq_profiles')
      .update({'company_name': companyName.trim()})
      .eq('id', hqId);
}

// ---------------------------------------------------------------------------
// Airport actions (operate on suppliers_at_airport, not the global airports)
// ---------------------------------------------------------------------------

/// Adds an airport to this supplier's operating network.
Future<void> addSupplierAirport({
  required String hqId,
  required String iataCode,
  required Map<FuelType, double> fuelPrices,
}) async {
  // Insert the supplier-airport link and get the new row id
  final result = await _supabase
      .from('suppliers_at_airport')
      .insert({
        'supplier_hq_id': hqId,
        'airport_iata': iataCode,
        'branch_name': '$iataCode Branch',
        'available_terminals': <String>[],
        'fuel_types_available': fuelPrices.keys.map((f) => f.label).toList(),
        'price_per_litre_gbp': fuelPrices.values.isNotEmpty
            ? fuelPrices.values.first
            : 0.0,
      })
      .select('id')
      .single();

  final supplierAirportId = result['id'] as String;

  // Insert per-fuel prices — if this fails, remove the orphaned SAA row
  if (fuelPrices.isNotEmpty) {
    try {
      await _supabase.from('supplier_airport_fuel_prices').insert([
        for (final entry in fuelPrices.entries)
          {
            'supplier_airport_id': supplierAirportId,
            'fuel_type': entry.key.label,
            'price_per_litre_gbp': entry.value,
          },
      ]);
    } catch (e) {
      // Best-effort compensating delete — keeps DB consistent
      await _supabase
          .from('suppliers_at_airport')
          .delete()
          .eq('id', supplierAirportId);
      rethrow;
    }
  }
}

/// Removes an airport from this supplier's operating network.
Future<void> removeSupplierAirport(String supplierAirportId) async {
  await _supabase
      .from('suppliers_at_airport')
      .delete()
      .eq('id', supplierAirportId);
}

/// Updates fuel types and pricing for a supplier's airport entry.
Future<void> updateSupplierAirportFuel({
  required String supplierAirportId,
  required Map<FuelType, double> fuelPrices,
}) async {
  // Update legacy arrays for backward compat
  await _supabase
      .from('suppliers_at_airport')
      .update({
        'fuel_types_available': fuelPrices.keys.map((f) => f.label).toList(),
        'price_per_litre_gbp': fuelPrices.values.isNotEmpty
            ? fuelPrices.values.first
            : 0.0,
      })
      .eq('id', supplierAirportId);

  final keepTypes = fuelPrices.keys.map((f) => f.label).toList();

  if (fuelPrices.isNotEmpty) {
    // Upsert new rows (insert or update on conflict) — old prices survive if this fails
    await _supabase.from('supplier_airport_fuel_prices').upsert([
      for (final entry in fuelPrices.entries)
        {
          'supplier_airport_id': supplierAirportId,
          'fuel_type': entry.key.label,
          'price_per_litre_gbp': entry.value,
        },
    ], onConflict: 'supplier_airport_id,fuel_type');
    // Delete fuel types that are no longer offered
    await _supabase
        .from('supplier_airport_fuel_prices')
        .delete()
        .eq('supplier_airport_id', supplierAirportId)
        .not('fuel_type', 'in', keepTypes);
  } else {
    // No fuel types selected — remove all
    await _supabase
        .from('supplier_airport_fuel_prices')
        .delete()
        .eq('supplier_airport_id', supplierAirportId);
  }
}

// ---------------------------------------------------------------------------
// Token management actions
// ---------------------------------------------------------------------------

/// Fetches the current token + expiry for [hqId].
/// Returns a map with keys: access_token, token_expires_at (ISO string), is_expired.
Future<Map<String, dynamic>> getHqTokenInfo(String hqId) async {
  final result = await _supabase.rpc(
    'get_hq_token_info',
    params: {'p_hq_id': hqId},
  );
  if (result == null) throw Exception('Not authorised or HQ not found');
  return Map<String, dynamic>.from(result as Map);
}

/// Rotates the access token and resets the 8-hour window.
/// Returns a map with keys: access_token, token_expires_at (ISO string).
Future<Map<String, dynamic>> refreshHqAccessToken(String hqId) async {
  final result = await _supabase.rpc(
    'refresh_hq_access_token',
    params: {'p_hq_id': hqId},
  );
  if (result == null) throw Exception('Not authorised or HQ not found');
  return Map<String, dynamic>.from(result as Map);
}

// ---------------------------------------------------------------------------
// Agent management actions
// ---------------------------------------------------------------------------

/// Suspends or reinstates an agent account.
/// [active] = false → suspended; true → reinstated.
Future<void> setAgentActive(String agentId, {required bool active}) async {
  await _supabase.rpc(
    'set_agent_active',
    params: {'p_agent_id': agentId, 'p_active': active},
  );
}

// ---------------------------------------------------------------------------
// Private JSON parsers
// ---------------------------------------------------------------------------

OrderModel _orderFromJson(Map<String, dynamic> json) {
  return OrderModel(
    id: json['id'] as String,
    referenceCode: json['reference_code'] as String? ?? '—',
    pilotName: json['pilot_name'] as String? ?? 'Unknown Pilot',
    pilotEmail: json['pilot_email'] as String? ?? '—',
    aircraftReg: json['aircraft_registration'] as String? ?? '—',
    aircraftType: json['aircraft_type'] as String? ?? '—',
    airportIata: json['airport_iata'] as String? ?? '—',
    airportName: json['airport_name'] as String? ?? '—',
    fuelType: _parseFuelType(json['fuel_type'] as String? ?? ''),
    quantityLitres: (json['quantity_litres'] as num?)?.toDouble() ?? 0,
    pricePerLitre: (json['price_per_litre_gbp'] as num?)?.toDouble() ?? 0,
    totalGbp: (json['total_gbp'] as num?)?.toDouble() ?? 0,
    status: _parseOrderStatus(json['status'] as String? ?? 'pending'),
    createdAt: DateTime.parse(
      json['created_at'] as String? ?? DateTime.now().toIso8601String(),
    ),
    updatedAt: json['updated_at'] != null
        ? DateTime.parse(json['updated_at'] as String)
        : null,
    supplierResponseNotes: json['supplier_response_notes'] as String?,
    infoRequestMessage: json['info_request_message'] as String?,
    statusHistory: _buildStatusHistory(json),
  );
}

/// Coarse history derived from `v_supplier_orders` timestamp columns.
/// Used by the activity feed where per-order DB round-trips are too costly.
/// For the order-detail timeline use [orderStatusHistoryProvider] which
/// returns the authoritative `order_status_history` rows.
List<StatusHistoryEntry> _buildStatusHistory(Map<String, dynamic> json) {
  final history = <StatusHistoryEntry>[];
  if (json['created_at'] != null) {
    history.add(
      StatusHistoryEntry(
        status: OrderStatus.pending,
        timestamp: DateTime.parse(json['created_at'] as String),
      ),
    );
  }
  if (json['accepted_at'] != null) {
    history.add(
      StatusHistoryEntry(
        status: OrderStatus.accepted,
        timestamp: DateTime.parse(json['accepted_at'] as String),
      ),
    );
  }
  if (json['rejected_at'] != null) {
    history.add(
      StatusHistoryEntry(
        status: OrderStatus.rejected,
        timestamp: DateTime.parse(json['rejected_at'] as String),
      ),
    );
  }
  if (json['completed_at'] != null) {
    history.add(
      StatusHistoryEntry(
        status: OrderStatus.completed,
        timestamp: DateTime.parse(json['completed_at'] as String),
      ),
    );
  }
  if (json['info_request_responded_at'] != null) {
    history.add(
      StatusHistoryEntry(
        status: OrderStatus.infoRequested,
        timestamp: DateTime.parse(json['info_request_responded_at'] as String),
      ),
    );
  }
  history.sort((a, b) => a.timestamp.compareTo(b.timestamp));
  return history;
}

/// Parses a row from the global `airports` table (no supplier-specific data).
AirportModel _airportFromJson(Map<String, dynamic> json) {
  return AirportModel(
    iataCode: json['iata_code'] as String,
    icaoCode: json['icao_code'] as String? ?? '—',
    name: json['name'] as String,
    city: json['city'] as String? ?? '—',
    country: json['country'] as String? ?? '—',
    timezone: json['timezone'] as String? ?? 'UTC',
    lat: (json['latitude'] as num?)?.toDouble() ?? 0,
    lng: (json['longitude'] as num?)?.toDouble() ?? 0,
    isActive: json['is_active'] as bool? ?? true,
    fuelPrices: const {},
    totalOrders: 0,
    totalVolumeLitres: 0,
    totalRevenueGbp: 0,
  );
}

/// Parses a `suppliers_at_airport` row joined with its `airports` entry.
AirportModel _airportFromJoinedJson(
  Map<String, dynamic> saa,
  Map<String, dynamic> airport,
  List<Map<String, dynamic>> priceRows,
) {
  final fuelPrices = <FuelType, double>{
    for (final row in priceRows)
      _parseFuelType(row['fuel_type'] as String? ?? ''):
          (row['price_per_litre_gbp'] as num?)?.toDouble() ?? 0.0,
  };

  return AirportModel(
    supplierAirportId: saa['id'] as String?,
    iataCode: airport['iata_code'] as String,
    icaoCode: airport['icao_code'] as String? ?? '—',
    name: airport['name'] as String,
    city: airport['city'] as String? ?? '—',
    country: airport['country'] as String? ?? '—',
    timezone: airport['timezone'] as String? ?? 'UTC',
    lat: (airport['latitude'] as num?)?.toDouble() ?? 0,
    lng: (airport['longitude'] as num?)?.toDouble() ?? 0,
    isActive: airport['is_active'] as bool? ?? true,
    fuelPrices: fuelPrices,
    totalOrders: (saa['total_orders_fulfilled'] as int?) ?? 0,
    totalVolumeLitres: 0,
    totalRevenueGbp: 0,
  );
}

NotificationModel _notificationFromJson(Map<String, dynamic> json) {
  return NotificationModel(
    id: json['id'] as String,
    type: _parseNotificationType(json['type'] as String? ?? 'system'),
    title: json['title'] as String? ?? 'Notification',
    body: json['body'] as String? ?? '',
    timestamp: DateTime.parse(
      json['created_at'] as String? ?? DateTime.now().toIso8601String(),
    ),
    isRead: json['is_read'] as bool? ?? false,
    orderId: json['fuel_request_id'] as String?,
  );
}

OrderStatus _parseOrderStatus(String value) {
  return switch (value) {
    'pending' => OrderStatus.pending,
    'payment_pending' => OrderStatus.paymentPending,
    'payment_held' => OrderStatus.paymentHeld,
    'supplier_notified' => OrderStatus.supplierNotified,
    'accepted' => OrderStatus.accepted,
    'rejected' => OrderStatus.rejected,
    'info_requested' => OrderStatus.infoRequested,
    'in_progress' => OrderStatus.inProgress,
    'completed' => OrderStatus.completed,
    'cancelled' => OrderStatus.cancelled,
    _ => OrderStatus.pending,
  };
}

FuelType _parseFuelType(String value) {
  return switch (value) {
    'Jet-A' || 'Jet-A1' || 'jet_a' || 'jet-a' || 'jet-a1' => FuelType.jetA,
    'Avgas 100LL' || 'avgas_100ll' => FuelType.avgas100LL,
    'SAF' || 'saf' => FuelType.saf,
    _ => FuelType.jetA,
  };
}

NotificationType _parseNotificationType(String value) {
  return switch (value) {
    'order_new' || 'new_request' => NotificationType.orderNew,
    'order_accepted' ||
    'accepted' ||
    'in_progress' ||
    'delivery_confirmed' => NotificationType.orderAccepted,
    'order_completed' || 'completed' => NotificationType.orderCompleted,
    'request_rejected' ||
    'rejected' ||
    'cancelled' => NotificationType.orderCancelled,
    'payment_held' || 'payment' => NotificationType.payment,
    'info_requested' || 'info_responded' => NotificationType.alert,
    _ => NotificationType.system,
  };
}
