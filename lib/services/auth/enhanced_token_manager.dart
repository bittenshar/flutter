// ignore_for_file: avoid_print

import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talent/services/auth_token_manager.dart' as legacy_auth_manager;

enum UserType { worker, employee }

class EnhancedTokenManager {
  static const String _workerTokenKey = 'worker_auth_token';
  static const String _employeeTokenKey = 'employee_auth_token';
  static const String _workerTokenExpiryKey = 'worker_token_expiry';
  static const String _employeeTokenExpiryKey = 'employee_token_expiry';
  static const String _lastUserTypeKey = 'last_user_type';

  // In-memory cache
  String? _cachedWorkerToken;
  String? _cachedEmployeeToken;
  DateTime? _cachedWorkerTokenExpiry;
  DateTime? _cachedEmployeeTokenExpiry;
  UserType? _lastUserType;

  static EnhancedTokenManager? _instance;
  static EnhancedTokenManager get instance {
    _instance ??= EnhancedTokenManager();
    return _instance!;
  }

  final legacy_auth_manager.AuthTokenManager _legacyManager =
      legacy_auth_manager.AuthTokenManager.instance;

  // Store auth token based on user type
  Future<void> storeAuthToken({
    required Map<String, dynamic> loginResponse,
    required UserType userType,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Extract and cache token
      final token = loginResponse['token'] as String?;
      if (token != null) {
        final tokenKey =
            userType == UserType.worker ? _workerTokenKey : _employeeTokenKey;
        await prefs.setString(tokenKey, token);
        print('💾 Token saved to SharedPreferences with key: $tokenKey');

        // Verify it was actually saved
        final saved = prefs.getString(tokenKey);
        if (saved != null) {
          print('✅ Token verification: Successfully saved to storage');
        } else {
          print('❌ Token verification FAILED: Token not in storage after save');
        }

        if (userType == UserType.worker) {
          _cachedWorkerToken = token;
        } else {
          _cachedEmployeeToken = token;
        }

        // Store the last user type
        _lastUserType = userType;
        await prefs.setString(_lastUserTypeKey, userType.toString());

        debugPrint(
            '🔑 Token stored for ${userType.name}: ${token.substring(0, math.min(20, token.length))}...');

        // Handle token expiry if provided
        final tokenExpiry = loginResponse['tokenExpiry'] as int?;
        if (tokenExpiry != null) {
          final expiryDateTime =
              DateTime.fromMillisecondsSinceEpoch(tokenExpiry);
          final expiryKey = userType == UserType.worker
              ? _workerTokenExpiryKey
              : _employeeTokenExpiryKey;

          await prefs.setInt(expiryKey, tokenExpiry);
          if (userType == UserType.worker) {
            _cachedWorkerTokenExpiry = expiryDateTime;
          } else {
            _cachedEmployeeTokenExpiry = expiryDateTime;
          }

          debugPrint('⏰ Token expiry for ${userType.name}: $expiryDateTime');
        }
      } else {
        print('❌ Token is NULL in loginResponse!');
        print('LoginResponse keys: ${loginResponse.keys}');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Error storing auth token: $e');
      debugPrint(stackTrace.toString());
      rethrow;
    }
  }

  // Get stored auth token for specific user type
  Future<String?> getAuthToken(UserType userType) async {
    try {
      // Return cached token if available and not expired
      final cachedToken = userType == UserType.worker
          ? _cachedWorkerToken
          : _cachedEmployeeToken;

      if (cachedToken != null) {
        if (await _isTokenValid(userType)) {
          debugPrint(
              '🔑 Using cached ${userType.name} token: ${cachedToken.substring(0, math.min(20, cachedToken.length))}...');
          return cachedToken;
        }
        debugPrint('⚠️ Cached ${userType.name} token expired, clearing cache');
      }

      // If no cached token or expired, get from storage
      final prefs = await SharedPreferences.getInstance();
      final tokenKey =
          userType == UserType.worker ? _workerTokenKey : _employeeTokenKey;
      final token = prefs.getString(tokenKey);

      if (token != null) {
        if (userType == UserType.worker) {
          _cachedWorkerToken = token;
        } else {
          _cachedEmployeeToken = token;
        }
        return token;
      }

      // Legacy fallback - pull from AuthTokenManager if new storage is empty
      final legacyToken = await _legacyManager.getToken(
          forEmployer: userType == UserType.employee);
      if (legacyToken != null) {
        await _persistToken(userType, legacyToken);
        return legacyToken;
      }

      return null;
    } catch (e) {
      debugPrint('❌ Error getting auth token: $e');
      return null;
    }
  }

  // Check if token is valid (not expired)
  Future<bool> _isTokenValid(UserType userType) async {
    try {
      // First check cached expiry
      final cachedExpiry = userType == UserType.worker
          ? _cachedWorkerTokenExpiry
          : _cachedEmployeeTokenExpiry;

      if (cachedExpiry != null) {
        final isValid = cachedExpiry.isAfter(DateTime.now());
        if (!isValid) {
          // Clear expired token
          await clearTokens(userType);
        }
        return isValid;
      }

      // If no cached expiry, check storage
      final prefs = await SharedPreferences.getInstance();
      final expiryKey = userType == UserType.worker
          ? _workerTokenExpiryKey
          : _employeeTokenExpiryKey;
      final tokenExpiry = prefs.getInt(expiryKey);

      if (tokenExpiry == null) {
        return true; // No expiry set, assume valid
      }

      final expiryDate = DateTime.fromMillisecondsSinceEpoch(tokenExpiry);
      return DateTime.now().isBefore(expiryDate);
    } catch (e) {
      debugPrint('❌ Error checking token validity: $e');
      return false;
    }
  }

  // Clear tokens for specific user type
  Future<void> clearTokens(UserType userType) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (userType == UserType.worker) {
        await prefs.remove(_workerTokenKey);
        await prefs.remove(_workerTokenExpiryKey);
        _cachedWorkerToken = null;
        _cachedWorkerTokenExpiry = null;
      } else {
        await prefs.remove(_employeeTokenKey);
        await prefs.remove(_employeeTokenExpiryKey);
        _cachedEmployeeToken = null;
        _cachedEmployeeTokenExpiry = null;
      }

      debugPrint('🗑️ Cleared tokens for ${userType.name}');
    } catch (e) {
      debugPrint('❌ Error clearing tokens: $e');
    }
  }

  // Clear all tokens
  Future<void> clearAllTokens() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_workerTokenKey);
      await prefs.remove(_employeeTokenKey);
      await prefs.remove(_workerTokenExpiryKey);
      await prefs.remove(_employeeTokenExpiryKey);
      await prefs.remove(_lastUserTypeKey);

      _cachedWorkerToken = null;
      _cachedEmployeeToken = null;
      _lastUserType = null;

      debugPrint('🗑️ Cleared all tokens');
    } catch (e) {
      debugPrint('❌ Error clearing all tokens: $e');
    }
  }

  // Get the last logged in user type
  Future<UserType?> getLastUserType() async {
    try {
      if (_lastUserType != null) {
        return _lastUserType;
      }

      final prefs = await SharedPreferences.getInstance();
      final userTypeStr = prefs.getString(_lastUserTypeKey);

      if (userTypeStr != null) {
        if (userTypeStr.contains('worker')) {
          _lastUserType = UserType.worker;
        } else if (userTypeStr.contains('employee')) {
          _lastUserType = UserType.employee;
        }
      }

      return _lastUserType;
    } catch (e) {
      debugPrint('❌ Error getting last user type: $e');
      return null;
    }
  }

  Future<void> _persistToken(UserType userType, String token) async {
    final prefs = await SharedPreferences.getInstance();
    final tokenKey =
        userType == UserType.worker ? _workerTokenKey : _employeeTokenKey;

    await prefs.setString(tokenKey, token);
    if (userType == UserType.worker) {
      _cachedWorkerToken = token;
    } else {
      _cachedEmployeeToken = token;
    }

    _lastUserType = userType;
    await prefs.setString(_lastUserTypeKey, userType.toString());
  }
}
