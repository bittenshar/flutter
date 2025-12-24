// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AuthTokenManager {
  static const String _tokenKey = 'auth_token';
  static const String _employerTokenKey = 'employer_auth_token';
  static const String _userDataKey = 'user_data';
  static const String _employerProfileKey = 'employer_profile';
  static const String _workerProfileKey = 'worker_profile';
  static const String _businessDataKey = 'business_data';
  static const String _tokenExpiryKey = 'token_expiry';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userTypeKey = 'user_type';
  static const String _completeLoginResponseKey = 'complete_login_response';

  // In-memory cache for better performance
  String? _cachedToken;
  Map<String, dynamic>? _cachedUserData;
  List<Map<String, dynamic>>? _cachedBusinessData;
  DateTime? _cachedTokenExpiry;

  static AuthTokenManager? _instance;
  static AuthTokenManager get instance {
    _instance ??= AuthTokenManager();
    return _instance!;
  }

  // Get stored auth token based on context
  Future<String?> getToken({bool forEmployer = false}) async {
    if (_cachedToken != null) {
      // Check if the cached token matches the requested type
      final prefs = await SharedPreferences.getInstance();
      final storedType = prefs.getString(_userTypeKey)?.toLowerCase();
      final isEmployerToken = storedType == 'employer';

      if (forEmployer == isEmployerToken) {
        return _cachedToken;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final tokenKey = forEmployer ? _employerTokenKey : _tokenKey;
    _cachedToken = prefs.getString(tokenKey);
    return _cachedToken;
  }

  // Store auth token and user data from login response with caching
  Future<void> storeLoginResponse(Map<String, dynamic> loginResponse) async {
    final prefs = await SharedPreferences.getInstance();

    try {
      // Store COMPLETE login response to SharedPreferences
      await prefs.setString(
          _completeLoginResponseKey, jsonEncode(loginResponse));
      print('💾 Complete login response stored to SharedPreferences');

      // Extract and cache token
      final token = loginResponse['token'] as String?;
      if (token != null) {
        // Check user type from the response
        final userType = loginResponse['userType'] as String? ??
            (loginResponse['data'] as Map<String, dynamic>?)?['userType']
                as String? ??
            loginResponse['type'] as String?;

        print('🔍 Login Response - User Type: ${userType ?? "not specified"}');

        // Store token based on user type
        if (userType?.toLowerCase() == 'employer') {
          await prefs.setString(_employerTokenKey, token);
          print('💼 Storing employer token to SharedPreferences');
        } else {
          await prefs.setString(_tokenKey, token);
          print('👷 Storing worker token to SharedPreferences');
        }

        await prefs.setString(_userTypeKey, userType ?? 'worker');

        // Decode and log JWT payload
        try {
          final parts = token.split('.');
          if (parts.length == 3) {
            final payload = json.decode(
                utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
            print(
                '🎫 Token Payload - Role: ${payload['role'] ?? "not specified"}');
          }
        } catch (e) {
          print('⚠️ Could not decode token payload: $e');
        }

        print('🔑 Token stored: ${token.substring(0, 20)}...');
        print(
            '👥 User appears to be: ${userType == "employer" ? "EMPLOYER" : "WORKER"}');
      }

      // Extract and store user data
      final data = loginResponse['data'] as Map<String, dynamic>?;
      if (data != null) {
        // Store complete data object to SharedPreferences
        await prefs.setString(_userDataKey, jsonEncode(data));
        print('👤 Complete user data stored to SharedPreferences');

        // Extract and store user profile
        final user = data['user'] as Map<String, dynamic>?;
        if (user != null) {
          await prefs.setString('user_profile', jsonEncode(user));
          print('👤 User profile stored to SharedPreferences');
        }

        // Store employer profile separately if available
        final employerProfile =
            data['employerProfile'] as Map<String, dynamic>?;
        if (employerProfile != null) {
          await prefs.setString(
              _employerProfileKey, jsonEncode(employerProfile));
          print('💼 Employer profile stored to SharedPreferences');
        }

        // Store worker profile separately if available
        final workerProfile = data['workerProfile'] as Map<String, dynamic>?;
        if (workerProfile != null) {
          await prefs.setString(_workerProfileKey, jsonEncode(workerProfile));
          print('👷 Worker profile stored to SharedPreferences');
        }

        // Handle token expiry if provided
        final tokenExpiry = data['tokenExpiry'] as int?;
        if (tokenExpiry != null) {
          final expiryDateTime =
              DateTime.fromMillisecondsSinceEpoch(tokenExpiry);
          await prefs.setInt(_tokenExpiryKey, tokenExpiry);
          print('⏰ Token expires: $expiryDateTime');
        }

        // Extract owned businesses for easy access
        final ownedBusinesses = data['ownedBusinesses'] as List<dynamic>?;
        if (ownedBusinesses != null && ownedBusinesses.isNotEmpty) {
          final businessList = ownedBusinesses.cast<Map<String, dynamic>>();
          await prefs.setString(_businessDataKey, jsonEncode(businessList));
          print(
              '🏢 Stored ${ownedBusinesses.length} businesses to SharedPreferences');
        }

        // Also handle team businesses if available
        final teamBusinesses = data['teamBusinesses'] as List<dynamic>?;
        if (teamBusinesses != null && teamBusinesses.isNotEmpty) {
          await prefs.setString('team_businesses', jsonEncode(teamBusinesses));
          print(
              '👥 Found ${teamBusinesses.length} team businesses - stored to SharedPreferences');
        }

        // Store selected business if available
        final selectedBusiness = user?['selectedBusiness'] as String?;
        if (selectedBusiness != null) {
          await prefs.setString('selected_business_id', selectedBusiness);
          print('🏢 Selected business ID stored: $selectedBusiness');
        }

        // Store FCM tokens if available
        final fcmTokens = user?['fcmTokens'] as List<dynamic>?;
        if (fcmTokens != null && fcmTokens.isNotEmpty) {
          await prefs.setStringList('fcm_tokens', fcmTokens.cast<String>());
          print('🔔 FCM tokens stored: ${fcmTokens.length} tokens');
        }
      }

      print('✅ Complete login response stored to SharedPreferences (no cache)');
    } catch (e) {
      print('❌ Error storing login response: $e');
      rethrow;
    }
  }

  // Get stored auth token with caching and expiry check
  Future<String?> getAuthToken() async {
    try {
      // Return cached token if available and not expired
      if (_cachedToken != null) {
        if (await _isTokenValid()) {
          print('🔑 Using cached token: ${_cachedToken!.substring(0, 20)}...');
          return _cachedToken;
        } else {
          print('⚠️ Cached token expired, clearing cache');
          await _clearExpiredToken();
          return null;
        }
      }

      // Load token from persistent storage
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);

      if (token != null) {
        _cachedToken = token; // Cache for future use

        // Load expiry if not cached
        if (_cachedTokenExpiry == null) {
          final expiryTimestamp = prefs.getInt(_tokenExpiryKey);
          if (expiryTimestamp != null) {
            _cachedTokenExpiry =
                DateTime.fromMillisecondsSinceEpoch(expiryTimestamp);
          }
        }

        // Check if token is still valid
        if (await _isTokenValid()) {
          print('🔑 Retrieved and cached token: ${token.substring(0, 20)}...');
          return token;
        } else {
          print('⚠️ Stored token expired, clearing');
          await _clearExpiredToken();
          return null;
        }
      }

      print('❌ No token found in storage');
      return null;
    } catch (e) {
      print('❌ Error getting auth token: $e');
      return null;
    }
  }

  // Check if current token is still valid
  Future<bool> _isTokenValid() async {
    if (_cachedTokenExpiry != null) {
      final now = DateTime.now();
      final isValid = now.isBefore(_cachedTokenExpiry!);
      if (!isValid) {
        print('⏰ Token expired at $_cachedTokenExpiry');
      }
      return isValid;
    }

    // If no expiry info, assume token is valid
    // In production, you might want to validate with backend
    return true;
  }

  // Clear expired token from cache and storage
  Future<void> _clearExpiredToken() async {
    _cachedToken = null;
    _cachedTokenExpiry = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_tokenExpiryKey);
    print('🧹 Cleared expired token');
  }

  // Get user data
  Future<Map<String, dynamic>?> getUserData() async {
    // Return cached data if available
    if (_cachedUserData != null) {
      print('👤 Using cached user data');
      return _cachedUserData;
    }

    // Load from storage and cache
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString(_userDataKey);
    if (userDataString != null) {
      final userData = jsonDecode(userDataString) as Map<String, dynamic>;
      _cachedUserData = userData; // Cache for future use
      print('👤 Loaded user data from SharedPreferences');
      return userData;
    }
    return null;
  }

  // Get complete login response from SharedPreferences
  Future<Map<String, dynamic>?> getCompleteLoginResponse() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final completeResponseString = prefs.getString(_completeLoginResponseKey);
      if (completeResponseString != null) {
        final completeResponse =
            jsonDecode(completeResponseString) as Map<String, dynamic>;
        print('📦 Complete login response retrieved from SharedPreferences');
        return completeResponse;
      }
      return null;
    } catch (e) {
      print('❌ Error retrieving complete login response: $e');
      return null;
    }
  }

  // Get employer profile from SharedPreferences
  Future<Map<String, dynamic>?> getEmployerProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileString = prefs.getString(_employerProfileKey);
      if (profileString != null) {
        final profile = jsonDecode(profileString) as Map<String, dynamic>;
        print('💼 Employer profile retrieved from SharedPreferences');
        return profile;
      }
      return null;
    } catch (e) {
      print('❌ Error retrieving employer profile: $e');
      return null;
    }
  }

  // Get selected business ID
  Future<String?> getSelectedBusinessId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final businessId = prefs.getString('selected_business_id');
      if (businessId != null) {
        print('🏢 Selected business ID retrieved: $businessId');
        return businessId;
      }
      return null;
    } catch (e) {
      print('❌ Error retrieving selected business ID: $e');
      return null;
    }
  }

  // Get FCM tokens
  Future<List<String>?> getFcmTokens() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final fcmTokens = prefs.getStringList('fcm_tokens');
      if (fcmTokens != null && fcmTokens.isNotEmpty) {
        print('🔔 FCM tokens retrieved: ${fcmTokens.length} tokens');
        return fcmTokens;
      }
      return null;
    } catch (e) {
      print('❌ Error retrieving FCM tokens: $e');
      return null;
    }
  }

  // Get business data
  Future<List<Map<String, dynamic>>?> getBusinessData() async {
    // Return cached data if available
    if (_cachedBusinessData != null) {
      print('🏢 Using cached business data');
      return _cachedBusinessData;
    }

    // Load from storage and cache
    final prefs = await SharedPreferences.getInstance();
    final businessDataString = prefs.getString(_businessDataKey);
    if (businessDataString != null) {
      final businessList = jsonDecode(businessDataString) as List<dynamic>;
      final typedBusinessList = businessList.cast<Map<String, dynamic>>();
      _cachedBusinessData = typedBusinessList; // Cache for future use
      print('🏢 Loaded and cached business data');
      return typedBusinessList;
    }
    return null;
  }

  // Get first business ID (most common use case)
  Future<String?> getFirstBusinessId() async {
    final businesses = await getBusinessData();
    if (businesses != null && businesses.isNotEmpty) {
      final businessId = businesses.first['businessId'] as String?;
      print('🏢 Using business ID: $businessId');
      return businessId;
    }
    return null;
  }

  // Clear all stored data (for logout)
  Future<void> clearAll() async {
    // Clear memory cache
    _cachedToken = null;
    _cachedUserData = null;
    _cachedBusinessData = null;
    _cachedTokenExpiry = null;

    // Clear persistent storage
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_employerTokenKey);
    await prefs.remove(_userDataKey);
    await prefs.remove(_employerProfileKey);
    await prefs.remove(_workerProfileKey);
    await prefs.remove(_businessDataKey);
    await prefs.remove(_tokenExpiryKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userTypeKey);
    await prefs.remove(_completeLoginResponseKey);
    await prefs.remove('user_profile');
    await prefs.remove('team_businesses');
    await prefs.remove('selected_business_id');
    await prefs.remove('fcm_tokens');

    print('🧹 Cleared all auth data from SharedPreferences');
  }

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    final token = await getAuthToken();
    return token != null;
  }

  // Get user info for display
  Future<Map<String, String>> getUserInfo() async {
    final userData = await getUserData();
    if (userData != null) {
      final user = userData['user'] as Map<String, dynamic>?;
      if (user != null) {
        return {
          'email': user['email'] as String? ?? '',
          'fullName': user['fullName'] as String? ?? '',
          'userType': user['userType'] as String? ?? '',
        };
      }
    }
    return {};
  }

  // Manual token storage (for testing or manual input)
  Future<void> setManualToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _cachedToken = token; // Also cache it
    print('🔑 Manual token stored and cached');
  }

  // Store the specific token from your login output with improved caching
  Future<void> storeYourToken() async {
    // Updated token from the new login response
    const token =
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpZCI6IjY4ZTk5NDIxM2NiZTUzY2Y2OGY4MDhiMCIsInJvbGUiOiJlbXBsb3llciIsImlhdCI6MTc2MDE0MDgwNCwiZXhwIjoxNzYwNzQ1NjA0fQ.0P06vq3t4wlztYfdSlgNLY8PuWKg3Qy0Hgt1Tibup9g';

    // Store token with caching
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _cachedToken = token; // Cache in memory

    // Calculate and store token expiry (exp field * 1000 for milliseconds)
    const expiryTimestamp = 1760745604 * 1000; // Convert to milliseconds
    final expiryDateTime = DateTime.fromMillisecondsSinceEpoch(expiryTimestamp);
    await prefs.setInt(_tokenExpiryKey, expiryTimestamp);
    _cachedTokenExpiry = expiryDateTime;

    // Store the user data from login response with caching
    final userData = {
      'user': {
        '_id': '68e994213cbe53cf68f808b0',
        'email': 'y@y.com',
        'userType': 'employer',
        'firstName': 'yy',
        'lastName': 'uu',
        'fullName': 'yy uu',
        'id': '68e994213cbe53cf68f808b0'
      },
      'tokenExpiry': expiryTimestamp
    };

    await prefs.setString(_userDataKey, jsonEncode(userData));
    _cachedUserData = userData; // Cache in memory

    // Store business data with caching
    final businessData = [
      {
        'businessId': '68e8d6caaf91efc4cf7f223e',
        'businessName': 'WorkConnect Team Business',
        'industry': null,
        'createdAt': '2025-10-10T00:00:00.000Z'
      }
    ];

    await prefs.setString(_businessDataKey, jsonEncode(businessData));
    _cachedBusinessData = businessData; // Cache in memory

    print('🚀 Updated token and user data stored with caching!');
    print('📧 User: y@y.com (yy uu)');
    print('⏰ Token expires: $expiryDateTime');
    print('💾 All data cached in memory for fast access');
  }

  // Refresh token if needed (placeholder for future implementation)
  Future<String?> refreshToken() async {
    print('🔄 Token refresh not implemented yet');
    // This would typically make an API call to refresh the token
    // For now, return null to indicate refresh is not available
    return null;
  }

  // Force reload data from storage (clear cache)
  Future<void> reloadFromStorage() async {
    _cachedToken = null;
    _cachedUserData = null;
    _cachedBusinessData = null;
    _cachedTokenExpiry = null;
    print('🔄 Cache cleared, will reload from storage on next access');
  }

  // Get cache status for debugging
  Map<String, bool> getCacheStatus() {
    return {
      'tokenCached': _cachedToken != null,
      'userDataCached': _cachedUserData != null,
      'businessDataCached': _cachedBusinessData != null,
      'expiryTimeCached': _cachedTokenExpiry != null,
    };
  }
}
