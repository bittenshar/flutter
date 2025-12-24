import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:talent/core/config/payment_config.dart';
import 'package:talent/features/worker/worker/worker_app_state.dart';

extension WorkerPaymentExtensions on WorkerAppState {
  Future<String> createPremiumPlanOrder({
    required double amount,
    required String currency,
    required String planType,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Not authenticated');
    }

    final response = await http.post(
      Uri.parse('${PaymentConfig.paymentApiBaseUrl}/payments/premium/order'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${_requireAccessToken()}',
      },
      body: jsonEncode({
        'amount': (amount * 100).toInt(),
        'currency': currency,
        'planType': planType,
        'receipt': 'premium_${planType}_${DateTime.now().millisecondsSinceEpoch}',
        'notes': {
          'plan_type': planType,
          'type': 'premium_subscription',
          'user_id': user.id,
        },
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to create premium order: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if ((data['status'] as String?)?.toLowerCase() != 'success') {
      throw Exception(data['message'] ?? 'Premium order creation failed');
    }

    final order = (data['data'] as Map?)?['order'] as Map?;
    final orderId = order?['id']?.toString();
    if (orderId == null) {
      throw Exception('No order ID received from server');
    }

    return orderId;
  }

  Future<void> verifyPremiumPlanPayment({
    required String orderId,
    required String paymentId,
    required String signature,
    required String planType,
    required double amount,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Not authenticated');
    }

    final response = await http.post(
      Uri.parse('${PaymentConfig.paymentApiBaseUrl}/payments/premium/verify'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${_requireAccessToken()}',
      },
      body: jsonEncode({
        'orderId': orderId,
        'paymentId': paymentId,
        'signature': signature,
        'planType': planType,
        'amount': (amount * 100).toInt(),
        'status': 'completed',
        'userId': user.id,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Premium payment verification failed: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if ((data['status'] as String?)?.toLowerCase() != 'success') {
      throw Exception(data['message'] ?? 'Premium payment verification failed');
    }

    // Reload worker data so premium status applies immediately.
    await refreshActiveRole();
  }

  String _requireAccessToken() {
    final token = service.auth.authToken;
    if (token == null || token.isEmpty) {
      throw Exception('No auth token available');
    }
    return token;
  }
}
