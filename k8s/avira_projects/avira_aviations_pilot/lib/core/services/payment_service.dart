import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class PaymentService {
  static const _timeout = Duration(seconds: 30);

  static String get baseUrl {
    const fromDefine = String.fromEnvironment('PAYMENT_SERVER_URL');
    if (fromDefine.isNotEmpty) return fromDefine;
    // Release builds must be configured via --dart-define=PAYMENT_SERVER_URL.
    // A localhost fallback in production silently breaks payments and would
    // ship plaintext HTTP traffic, which iOS ATS blocks anyway.
    if (kReleaseMode) {
      throw StateError(
        'PAYMENT_SERVER_URL is not set. '
        'Build with --dart-define=PAYMENT_SERVER_URL=https://...',
      );
    }
    return 'http://localhost:3000';
  }

  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
  };

  /// Creates a TrustAp escrow transaction for [orderId] and returns the
  /// hosted payment URL. Idempotent — safe to call multiple times.
  static Future<String> createTransaction(String orderId) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/trustap/create-transaction'),
          headers: _headers,
          body: jsonEncode({'order_id': orderId}),
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final paymentUrl = data['payment_url'] as String?;
      if (paymentUrl == null || paymentUrl.isEmpty) {
        throw Exception('Payment server returned no payment URL');
      }
      return paymentUrl;
    }
    throw Exception(
      'Failed to create TrustAp transaction (${response.statusCode}): ${response.body}',
    );
  }

  /// Returns the current payment and order status, querying Supabase directly
  /// so it works even when the payment server is unreachable.
  static Future<Map<String, String>> syncPaymentStatus(String orderId) async {
    try {
      final row = await Supabase.instance.client
          .from('fuel_requests')
          .select('payment_status, status')
          .eq('id', orderId)
          .single();
      return {
        'payment_status': row['payment_status'] as String? ?? 'processing',
        'status': row['status'] as String? ?? '',
      };
    } catch (_) {
      return {'payment_status': 'processing', 'status': ''};
    }
  }

  /// Explicitly cancels a payment_pending order through the server.
  static Future<void> cancelTransaction(String orderId) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/trustap/cancel-transaction'),
          headers: _headers,
          body: jsonEncode({'order_id': orderId}),
        )
        .timeout(_timeout);

    if (response.statusCode == 200) return;
    throw Exception(
      'Failed to cancel transaction (${response.statusCode}): ${response.body}',
    );
  }

  /// Confirms fuel delivery for [orderId], releasing escrow funds to the supplier.
  static Future<void> confirmDelivery(String orderId) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/trustap/confirm-delivery'),
          headers: _headers,
          body: jsonEncode({'order_id': orderId}),
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to confirm delivery (${response.statusCode}): ${response.body}',
      );
    }
  }
}
