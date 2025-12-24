// ignore_for_file: directives_ordering, avoid_print

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:talent/core/models/jwt_payload.dart';
import 'package:talent/core/models/user.dart';
import 'package:talent/core/services/base/base_api_service.dart';
import 'package:talent/core/utils/performance_monitor.dart';

import 'package:talent/features/auth/services/api_auth_service.dart';
import 'package:talent/features/business/services/api_business_service.dart';
import 'package:talent/features/employer/services/api_employer_service.dart';
import 'package:talent/features/employer/services/attendance_api_service.dart';
import 'package:talent/features/job/services/api_job_service.dart';
import 'package:talent/features/messaging/services/api_messaging_service.dart';
import 'package:talent/features/shift/services/api_shift_service.dart';
import 'package:talent/features/worker/services/api_worker_service.dart';
import 'package:talent/features/worker/services/api_worker_preferences_service.dart';

import 'package:talent/services/auth/enhanced_token_manager.dart'
    as auth_manager;
import 'package:talent/services/auth/enhanced_token_manager.dart'
    show EnhancedTokenManager;

class ServiceLocator {
  // ==========================
  // SINGLETON
  // ==========================
  static ServiceLocator? _instance;

  static ServiceLocator get instance {
    if (_instance == null) {
      throw Exception(
        'ServiceLocator not initialized! Call ServiceLocator.create() first.',
      );
    }
    return _instance!;
  }

  static Future<ServiceLocator> create({
    required String baseUrl,
    String? authToken,
    bool enableLogging = false,
  }) async {
    PerformanceMonitor.startTiming('ServiceLocator Create');

    _instance = ServiceLocator._internal(
      baseUrl: baseUrl,
      initialAuthToken: authToken,
      enableLogging: enableLogging,
    );

    _instance!._initializeServices();

    PerformanceMonitor.endTiming('ServiceLocator Create');
    return _instance!;
  }

  // ==========================
  // CORE STATE
  // ==========================
  final String _baseUrl;
  final bool _enableLogging;

  final EnhancedTokenManager _tokenManager = EnhancedTokenManager.instance;

  String? _authToken;
  User? _currentUser;
  String? _cachedBusinessId;

  late final BaseApiService _api;

  // ==========================
  // API SERVICES (PUBLIC)
  // ==========================
  late ApiAuthService auth;
  late ApiWorkerService worker;
  late ApiWorkerPreferencesService workerPreferences;
  late ApiEmployerService employer;
  late ApiBusinessService business;
  late ApiJobService job;
  late ApiShiftService shift;
  late ApiMessagingService messaging;
  late AttendanceApiService attendance;

  // ==========================
  // PRIVATE CONSTRUCTOR
  // ==========================
  ServiceLocator._internal({
    required String baseUrl,
    String? initialAuthToken,
    bool enableLogging = false,
  })  : _baseUrl = BaseApiService.normalizeBaseUrl(baseUrl),
        _authToken = initialAuthToken,
        _enableLogging = enableLogging {
    _api = BaseApiService(
      baseUrl: _baseUrl,
      enableLogging: _enableLogging,
      tokenProvider: () => _authToken,
    );
  }

  // ==========================
  // SERVICE INITIALIZATION
  // ==========================
  void _initializeServices() {
    auth = ApiAuthService(
      baseUrl: _baseUrl,
      initialAuthToken: _authToken,
      enableLogging: _enableLogging,
    );
    worker = ApiWorkerService(_api);
    workerPreferences = ApiWorkerPreferencesService(this);
    employer = ApiEmployerService(
      _api,
      baseUrl: _baseUrl,
      enableLogging: _enableLogging,
    );
    business = ApiBusinessService(_api);
    job = ApiJobService(_api);
    shift = ApiShiftService(
      _api,
      baseUrl: _baseUrl,
      enableLogging: _enableLogging,
    );
    messaging = ApiMessagingService(
      _api,
      baseUrl: _baseUrl,
      enableLogging: _enableLogging,
    );

    // Attendance still needs baseUrl internally
    attendance = AttendanceApiService(baseUrl: _baseUrl);
  }

  // ==========================
  // TOKEN MANAGEMENT
  // ==========================
  String? get authToken => _authToken;

  Future<String?> getAuthToken({bool forEmployerEndpoint = false}) async {
    // If we have a cached token, return it
    if (_authToken != null && _authToken!.isNotEmpty) {
      print(
          '✅ Using cached in-memory token: ${_authToken!.substring(0, 20)}...');
      return _authToken;
    }

    // Try to get token from storage - try employee first (employer users), then worker
    String? token;

    try {
      // Try employee token first (employer users)
      token = await _tokenManager.getAuthToken(auth_manager.UserType.employee);
      if (token != null && token.isNotEmpty) {
        print(
            '✅ Retrieved employee token from storage: ${token.substring(0, 20)}...');
        _authToken = token;
        return token;
      }
    } catch (e) {
      print('⚠️ Error retrieving employee token: $e');
    }

    try {
      // Try worker token if employee failed
      token = await _tokenManager.getAuthToken(auth_manager.UserType.worker);
      if (token != null && token.isNotEmpty) {
        print(
            '✅ Retrieved worker token from storage: ${token.substring(0, 20)}...');
        _authToken = token;
        return token;
      }
    } catch (e) {
      print('⚠️ Error retrieving worker token: $e');
    }

    print('❌ No token found in storage or cache');
    return null;
  }

  Future<void> updateAuthToken(
    String? token, {
    UserType? role,
  }) async {
    _authToken = token;

    debugPrint(
      '🔑 Auth token updated: '
      '${token != null ? token.substring(0, math.min(20, token.length)) : "NULL"}',
    );

    _refreshCachedBusinessId();

    if (token != null && token.isNotEmpty) {
      final resolvedRole = role ?? _currentUser?.type ?? auth.currentUser?.type;

      if (resolvedRole != null) {
        await _tokenManager.storeAuthToken(
          loginResponse: {'token': token},
          userType: _mapUserType(resolvedRole),
        );
      }
    }
  }

  Future<String?> getWorkerToken() =>
      _tokenManager.getAuthToken(auth_manager.UserType.worker);

  Future<String?> getEmployeeToken() =>
      _tokenManager.getAuthToken(auth_manager.UserType.employee);

  auth_manager.UserType _mapUserType(UserType userType) {
    return userType == UserType.employer
        ? auth_manager.UserType.employee
        : auth_manager.UserType.worker;
  }

  Future<void> clearAuthToken(auth_manager.UserType userType) async {
    final prefs = await SharedPreferences.getInstance();

    final tokenKey = userType == auth_manager.UserType.worker
        ? 'worker_auth_token'
        : 'employee_auth_token';

    final expiryKey = userType == auth_manager.UserType.worker
        ? 'worker_token_expiry'
        : 'employee_token_expiry';

    await prefs.remove(tokenKey);
    await prefs.remove(expiryKey);
  }

  // ==========================
  // USER MANAGEMENT
  // ==========================
  User? get currentUser => _currentUser;

  void updateCurrentUser(User? user) {
    _currentUser = user;
    _refreshCachedBusinessId();
  }

  // ==========================
  // BUSINESS CONTEXT
  // ==========================
  String? get currentUserBusinessId {
    final fromUser = _normalizeBusinessId(
      _currentUser?.selectedBusinessId ?? auth.currentUser?.selectedBusinessId,
    );

    if (fromUser != null) {
      _cachedBusinessId = fromUser;
      return fromUser;
    }

    final fromToken = _extractBusinessIdFromToken();
    if (fromToken != null) {
      _cachedBusinessId = fromToken;
      return fromToken;
    }

    return _cachedBusinessId;
  }

  void _refreshCachedBusinessId() {
    _cachedBusinessId =
        _normalizeBusinessId(_currentUser?.selectedBusinessId) ??
            _extractBusinessIdFromToken() ??
            _cachedBusinessId;
  }

  String? _extractBusinessIdFromToken() {
    final payload = JwtPayload.tryParse(_authToken);
    if (payload == null) return null;

    for (final key in [
      'selectedBusiness',
      'selectedBusinessId',
      'businessId',
      'business',
    ]) {
      final candidate = _normalizeBusinessId(payload[key]);
      if (candidate != null) return candidate;
    }

    return null;
  }

  String? _normalizeBusinessId(dynamic value) {
    if (value == null) return null;

    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    if (value is Map<String, dynamic>) {
      for (final key in [
        'businessId',
        'selectedBusiness',
        'selectedBusinessId',
        'id',
        '_id',
      ]) {
        final nested = _normalizeBusinessId(value[key]);
        if (nested != null) return nested;
      }
    }

    return null;
  }

  // ==========================
  // CONFIG
  // ==========================
  String get apiUrl => _baseUrl;
}
