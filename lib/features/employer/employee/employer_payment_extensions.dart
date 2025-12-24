import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:talent/core/config/payment_config.dart';
import 'package:talent/features/employer/employee/employer_app_state.dart';

extension EmployerPaymentExtensions on EmployerAppState {
  Future<String> createRazorpayOrder({
    required double amount,
    required String currency,
    required String jobId,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Not authenticated');
    }

    final response = await http.post(
      Uri.parse(PaymentConfig.razorpayCreateOrderEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${_requireAccessToken()}',
      },
      body: jsonEncode({
        'amount': (amount * 100).toInt(),
        'currency': currency,
        'jobId': jobId,
        'receipt': 'job_post_${DateTime.now().millisecondsSinceEpoch}',
        'notes': {'job_id': jobId, 'type': 'job_posting'},
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to create order: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if ((data['status'] as String?)?.toLowerCase() != 'success') {
      throw Exception(data['message'] ?? 'Order creation failed');
    }

    final order = (data['data'] as Map?)?['order'] as Map?;
    final orderId = order?['id']?.toString();
    if (orderId == null) {
      throw Exception('No order ID received from server');
    }
    return orderId;
  }

  Future<void> verifyJobPostingPayment({
    required String jobId,
    required double amount,
    required String currency,
    required String orderId,
    required String paymentId,
    required String signature,
    bool publishAfterPayment = false,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Not authenticated');
    }

    final response = await http.post(
      Uri.parse(PaymentConfig.razorpayVerifyEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${_requireAccessToken()}',
      },
      body: jsonEncode({
        'jobId': jobId,
        'amount': (amount * 100).toInt(),
        'currency': currency,
        'orderId': orderId,
        'paymentId': paymentId,
        'signature': signature,
        'status': 'completed',
        if (publishAfterPayment) 'publishAfterPayment': true,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Payment verification failed: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if ((data['status'] as String?)?.toLowerCase() != 'success') {
      throw Exception(data['message'] ?? 'Payment verification failed');
    }
  }

  Future<String> getUserPhone() async {
    final user = currentUser;
    if (user == null) throw Exception('User not logged in');
    return user.phone ?? '';
  }

  Future<String> getUserEmail() async {
    final user = currentUser;
    if (user == null) throw Exception('User not logged in');
    return user.email;
  }

  String _requireAccessToken() {
    final token = service.auth.authToken;
    if (token == null || token.isEmpty) {
      throw Exception('No auth token available');
    }
    return token;
  }
}
