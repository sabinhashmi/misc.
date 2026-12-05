import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';

/// Favorite suppliers, persisted to shared_preferences and scoped to the
/// signed-in user so user A's favorites do not leak to user B on logout.
/// State holds supplier ids — UI screens dereference against the live
/// suppliers list.
class FavoriteSuppliersNotifier extends Notifier<List<String>> {
  static String _keyForUser(String userId) => 'favorite_supplier_ids_$userId';

  String? get _userId => Supabase.instance.client.auth.currentUser?.id;

  @override
  List<String> build() {
    // Fire-and-forget: kick off the disk read; state will update when it
    // resolves. Caller code reads `state.contains(id)` which is safe with
    // the empty initial value.
    _load();
    return const <String>[];
  }

  Future<void> _load() async {
    final uid = _userId;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getStringList(_keyForUser(uid)) ?? const <String>[];
  }

  Future<void> _persist() async {
    final uid = _userId;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyForUser(uid), state);
  }

  void addFavorite(Supplier supplier) {
    if (state.contains(supplier.id)) return;
    state = [...state, supplier.id];
    _persist();
  }

  void removeFavorite(String supplierId) {
    if (!state.contains(supplierId)) return;
    state = state.where((s) => s != supplierId).toList();
    _persist();
  }

  bool isFavorite(String supplierId) => state.contains(supplierId);
}

final favoriteSuppliersProvider =
    NotifierProvider<FavoriteSuppliersNotifier, List<String>>(
      FavoriteSuppliersNotifier.new,
    );
