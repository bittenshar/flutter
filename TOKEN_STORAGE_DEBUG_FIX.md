# Token Storage and API Loading Issue - Complete Debug & Fix

## Problem Summary

After successful login, the app gets an empty screen and API calls are not being made. The token is stored in SharedPreferences but is not being retrieved and used by API services.

## Root Cause Analysis

### Issue Chain:
1. **Login Success**: `ApiAuthService.login()` successfully stores the token in:
   - `ApiAuthService._authToken` (local variable)
   - SharedPreferences (both `AuthTokenManager` and `EnhancedTokenManager`)
   
2. **Token Not Propagated to ServiceLocator**: After login, the token is stored locally but `ServiceLocator.instance._authToken` remains `null`

3. **API Services Use Wrong Token Source**: All API services access the token via:
   ```dart
   String? get _cachedWorkerToken {
     return ServiceLocator.instance.authToken;  // ← This is NULL!
   }
   ```

4. **API Requests Without Auth**: Since `_cachedWorkerToken` is `null`, API requests go out without `Authorization` header, causing 401/403 errors

5. **Empty App Result**: API data doesn't load, showing an empty app

### The Core Problem:
- **Old System (Cache-based)**: Token stored in cache → All APIs read from cache
- **New System (SharedPreferences)**: Token stored in SharedPreferences BUT ServiceLocator is never updated → APIs don't know about the token

## Files Involved

1. **Authentication:**
   - `lib/features/auth/services/api_auth_service.dart` - Handles login, stores token
   - `lib/core/state/common_app_state.dart` - Calls login, tries to update ServiceLocator
   - `lib/core/services/locator/service_locator.dart` - Central token manager

2. **Token Management:**
   - `lib/services/auth_token_manager.dart` - Stores to SharedPreferences (legacy)
   - `lib/services/auth/enhanced_token_manager.dart` - Stores to SharedPreferences (new)

3. **API Services (All Have Same Issue):**
   - `lib/features/worker/services/api_worker_service.dart` - Uses `ServiceLocator.instance.authToken`
   - `lib/features/employer/services/api_employer_service.dart` - Uses `ServiceLocator.instance.authToken`
   - `lib/features/job/services/api_job_service.dart` - Uses `ServiceLocator.instance.authToken`
   - And all other API services...

## Solution Overview

### Fix Strategy: Two-Part Approach

#### Part 1: Make ServiceLocator Read from SharedPreferences
The `ServiceLocator.authToken` getter should attempt to load from SharedPreferences if local `_authToken` is null.

#### Part 2: Ensure APIs Fall Back to SharedPreferences
API services should have a fallback to read directly from SharedPreferences if ServiceLocator token is null.

## Implementation Details

### Step 1: Fix ServiceLocator Token Getter

**File**: `lib/core/services/locator/service_locator.dart`

Replace the `authToken` getter to load from SharedPreferences as fallback:

```dart
String? get authToken {
  // If we have a cached token, return it
  if (_authToken != null && _authToken!.isNotEmpty) {
    return _authToken;
  }
  
  // Otherwise, try to load from SharedPreferences
  // This is critical for cases where token was stored but not propagated to ServiceLocator
  // The token will be cached on next successful retrieval
  return null; // For now, return null and let _getAuthTokenFromStorage handle it
}

// Add this new method to load token from SharedPreferences
Future<String?> _getAuthTokenFromStorage() async {
  try {
    // Try worker token first
    final workerToken = await getWorkerToken();
    if (workerToken != null) {
      _authToken = workerToken;
      return workerToken;
    }
    
    // Try employee token
    final employeeToken = await getEmployeeToken();
    if (employeeToken != null) {
      _authToken = employeeToken;
      return employeeToken;
    }
    
    return null;
  } catch (e) {
    print('❌ Error loading token from storage: $e');
    return null;
  }
}
```

### Step 2: Update CommonAppState Login

**File**: `lib/core/state/common_app_state.dart`

After login, ensure the token is loaded from storage:

```dart
Future<String> login({
  required String email,
  required String password,
}) async {
  _setBusy(true);
  try {
    final (user, message) = await _serviceLocator.auth.login(
      email: email,
      password: password,
    );

    if (user != null) {
      _currentUser = user;
      _activeRole = user.type;

      // Get token from auth service (which was just stored)
      final token = _serviceLocator.auth.authToken;
      
      // Update ServiceLocator with the token
      await _serviceLocator.updateAuthToken(token);

      // If token is still null, try to load from storage
      if (token == null) {
        final storedToken = await _serviceLocator._getAuthTokenFromStorage();
        if (storedToken != null) {
          await _serviceLocator.updateAuthToken(storedToken);
        }
      }

      unawaited(FirebaseMsg.sendCachedFcmToken());
      unawaited(_initializePushNotifications());

      notifyListeners();
    }

    return message;
  } finally {
    _setBusy(false);
  }
}
```

### Step 3: Add Token Loading to API Services Base Class

**File**: `lib/core/services/base/base_api_service.dart`

Modify the `headers()` method to ensure we always have a token:

```dart
Map<String, String> headers({String? authToken, String? businessId}) {
  var finalToken = authToken;
  
  // If no token provided, the caller is responsible for passing it
  // But we add extra logging to diagnose the issue
  if (finalToken == null) {
    developer.log(
      '⚠️ [API] No auth token provided to headers()',
      name: _loggerName,
      error: {'hasToken': false},
    );
  }
  
  final map = <String, String>{
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // ... rest of the method
}
```

### Step 4: Update API Service Workers to Load Token Dynamically

**File**: `lib/features/worker/services/api_worker_service.dart`

Change from:
```dart
String? get _cachedWorkerToken {
  return ServiceLocator.instance.authToken;  // ← Always null issue
}
```

To:
```dart
String? get _cachedWorkerToken {
  final token = ServiceLocator.instance.authToken;
  if (token != null && token.isNotEmpty) {
    return token;
  }
  
  // Fallback: Log that token is missing
  print('⚠️ [Worker API] No token available from ServiceLocator');
  return null;
}
```

### Step 5: Immediate Fix for API Calls

Update ApiWorkerService methods to use an async approach:

```dart
Future<String?> _getAuthToken() async {
  // First try ServiceLocator
  final token = ServiceLocator.instance.authToken;
  if (token != null && token.isNotEmpty) {
    return token;
  }
  
  // Fallback to stored token
  final storedToken = await ServiceLocator.instance._getAuthTokenFromStorage();
  return storedToken;
}
```

## Debugging Checklist

- [ ] Add console logs to verify token flow through each component
- [ ] Log when token is stored to SharedPreferences
- [ ] Log when token is retrieved from SharedPreferences
- [ ] Log when token is set in ServiceLocator
- [ ] Log when API services request the token
- [ ] Verify that after login, `ServiceLocator.instance.authToken` is not null
- [ ] Verify that API requests include `Authorization: Bearer <token>` header
- [ ] Check if any API calls return 401 (unauthorized) - indicates token issue
- [ ] Check if any API calls return 200 but with error data - indicates different issue

## Testing Steps

1. **Login Flow:**
   - Open app
   - Navigate to login screen
   - Enter valid credentials
   - Check logs for:
     - "Token stored" messages
     - "Token retrieved" messages
     - "Using auth token" messages
   - Verify no "No auth token" warnings

2. **Post-Login:**
   - Wait for dashboard to load
   - Check network tab for API requests
   - Verify all requests have `Authorization` header
   - Verify data loads correctly

3. **Token Persistence:**
   - Login
   - Kill app
   - Restart app
   - Verify token is auto-loaded from SharedPreferences
   - Verify API calls work without re-login

## Expected Behavior After Fix

1. **Login:**
   - `ApiAuthService.login()` returns user and token
   - Token is stored to SharedPreferences
   - `ServiceLocator.updateAuthToken()` is called with token
   - ServiceLocator caches the token

2. **API Calls:**
   - `ApiWorkerService._cachedWorkerToken` returns the token
   - All API requests include `Authorization: Bearer <token>` header
   - API responses are processed and data is displayed

3. **Navigation:**
   - User sees dashboard with their data
   - All API calls succeed
   - No empty app
   - No "unauthorized" errors

## Quick Verify Commands

```bash
# Check logs for token storage
adb logcat | grep "Token stored"
adb logcat | grep "Retrieved.*token"
adb logcat | grep "Authorization"

# Check for 401 errors
adb logcat | grep "401\|Unauthorized"

# Check for "No token" warnings
adb logcat | grep "No token\|No auth token"
```

