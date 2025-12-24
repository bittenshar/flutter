# Token Storage Issue - Visual Guide

## The Problem (Before Fix)

```
┌─────────────────────────────────────────────────────────────────┐
│  USER LOGIN                                                      │
└─────────────────────────────────────────────────────────────────┘
                            ↓
                   ┌─────────────────────┐
                   │  ApiAuthService     │
                   │  .login()           │
                   └─────────────────────┘
                            ↓
                   API responds with token
                            ↓
    ┌──────────────────────────────────────────────────────┐
    │ Token stored in:                                      │
    │ 1. ApiAuthService._authToken ✅                      │
    │ 2. SharedPreferences ✅                              │
    │ 3. ServiceLocator._authToken ❌ (NOT UPDATED!)       │
    └──────────────────────────────────────────────────────┘
                            ↓
              ┌──────────────────────────┐
              │  CommonAppState.login()  │
              │  Tries to get token      │
              └──────────────────────────┘
                            ↓
        ServiceLocator.instance.authToken = null ❌
                            ↓
    ┌────────────────────────────────────────────────┐
    │ API Service asks for token:                     │
    │ String? token = ServiceLocator.authToken;       │
    │ Result: token = null ❌                         │
    └────────────────────────────────────────────────┘
                            ↓
    ┌────────────────────────────────────────────────┐
    │ API Request sent WITHOUT Authorization header   │
    │ No: Authorization: Bearer <token>              │
    │ Backend returns: 401 Unauthorized              │
    └────────────────────────────────────────────────┘
                            ↓
        ┌──────────────────────────────────┐
        │  Empty App / No Data Displayed   │
        └──────────────────────────────────┘
```

## The Solution (After Fix)

```
┌─────────────────────────────────────────────────────────────────┐
│  USER LOGIN                                                      │
└─────────────────────────────────────────────────────────────────┘
                            ↓
                   ┌─────────────────────┐
                   │  ApiAuthService     │
                   │  .login()           │
                   └─────────────────────┘
                            ↓
                   API responds with token
                            ↓
    ┌──────────────────────────────────────────────────────┐
    │ Token stored in:                                      │
    │ 1. ApiAuthService._authToken ✅                      │
    │ 2. SharedPreferences ✅                              │
    │ 3. CommonAppState logs: "Token exists" ✅            │
    └──────────────────────────────────────────────────────┘
                            ↓
              ┌──────────────────────────┐
              │  CommonAppState.login()  │
              │  Gets token from auth    │
              │  service (exists) ✅     │
              └──────────────────────────┘
                            ↓
        ┌──────────────────────────────────────────┐
        │ await ServiceLocator.updateAuthToken()   │
        │ Sets: ServiceLocator._authToken ✅       │
        │ Logs: "Token in ServiceLocator: EXISTS"  │
        └──────────────────────────────────────────┘
                            ↓
    ┌────────────────────────────────────────────────┐
    │ API Service asks for token:                     │
    │ String? token = ServiceLocator.authToken;       │
    │ Result: token = "eyJhbGc..." ✅               │
    └────────────────────────────────────────────────┘
                            ↓
    ┌────────────────────────────────────────────────┐
    │ API Request sent WITH Authorization header     │
    │ Yes: Authorization: Bearer eyJhbGc... ✅       │
    │ Backend validates and returns: 200 OK          │
    │ Response includes user data ✅                 │
    └────────────────────────────────────────────────┘
                            ↓
        ┌──────────────────────────────────────────┐
        │  Dashboard Loads with Data ✅            │
        │  - User profile visible                 │
        │  - Jobs/Workers list visible            │
        │  - All data populated                   │
        └──────────────────────────────────────────┘
```

## Token Flow Comparison

### BEFORE (Broken)
```
SharedPreferences
  ├─ auth_token: "eyJhbGc..."
  ├─ worker_auth_token: "eyJhbGc..."
  └─ employee_auth_token: "eyJhbGc..."

ServiceLocator._authToken: null ❌ ← Problem is here!
ApiAuthService._authToken: "eyJhbGc..."

Result: APIs can't get token → 401 errors → Empty app
```

### AFTER (Fixed)
```
SharedPreferences
  ├─ auth_token: "eyJhbGc..."
  ├─ worker_auth_token: "eyJhbGc..."
  └─ employee_auth_token: "eyJhbGc..."

ServiceLocator._authToken: "eyJhbGc..." ✅ ← Now updated!
ApiAuthService._authToken: "eyJhbGc..."

Result: APIs get token → 200 OK → Data loads → Dashboard works
```

## Debug Logs - What to Look For

### Login Success Path
```
[ApiAuthService] 🔐 Login attempt - Type: worker
[ApiAuthService] 📤 Login payload: {email: ..., password: ...}
[ApiAuthService] ✅ Login successful
[CommonAppState] 🔐 Login Success - Token from auth service: eyJhbGc...
[CommonAppState] 🔐 After updateAuthToken - ServiceLocator token: eyJhbGc...
[FirebaseMsg] 🔔 Sending cached FCM token...
```
✅ If you see all these, login flow is working!

### API Call Success Path
```
[ServiceLocator] 🔑 Using cached in-memory token: eyJhbGc...
[API] 🌐 Making GET request
[API] ✓ hasAuth: true
[API] 📥 Received response
[API] ✓ status: 200
```
✅ If you see all these, APIs are authenticated!

### Failure Indicators
```
❌ [CommonAppState] Login Success - Token from auth service: NULL
   → Token was not stored properly by ApiAuthService

❌ [CommonAppState] ServiceLocator token: NULL
   → Token was not propagated to ServiceLocator

❌ [ApiWorkerService] No token available from ServiceLocator
   → APIs can't get token

❌ [API] ✗ hasAuth: false
   → Authorization header not included

❌ [API] ✗ status: 401
   → Backend rejected request (no valid token)
```

## Timeline: What Happens When

```
T0:    User taps "Login"
T1:    CommonAppState.login() called
T2:    ApiAuthService.login() sends credentials to backend
T3:    Backend validates and responds with token
T4:    ApiAuthService receives token and stores it:
       - _authToken set
       - SharedPreferences updated (AuthTokenManager)
       - SharedPreferences updated (EnhancedTokenManager)
T5:    CommonAppState.login() gets token from ApiAuthService ← (FIXED: was getting null here)
T6:    CommonAppState calls ServiceLocator.updateAuthToken(token) ← (FIXED: now actually works)
T7:    ServiceLocator caches token: _authToken = token
T8:    ServiceLocator rebuilds all API services
T9:    User navigates to dashboard
T10:   Dashboard fetches data via ApiWorkerService
T11:   ApiWorkerService gets token from ServiceLocator ← (NOW WORKS!)
T12:   API request includes Authorization header ← (NOW INCLUDED!)
T13:   Backend validates token and returns data
T14:   Dashboard displays user data ✅
```

## State Machine View

```
LOGIN SCREEN
    ↓
    ├─ Enter credentials
    ├─ Tap login
    ↓
AUTHENTICATION IN PROGRESS
    ├─ ApiAuthService.login()
    ├─ Wait for backend response
    ↓
TOKEN STORED (SharedPreferences)
    ├─ AuthTokenManager stores token
    ├─ EnhancedTokenManager stores token
    ↓
TOKEN PROPAGATED TO SERVICELOCATOR ← (FIXED!)
    ├─ CommonAppState gets token
    ├─ ServiceLocator.updateAuthToken()
    ├─ ServiceLocator caches token
    ↓
READY FOR API CALLS
    ├─ Dashboard can now call APIs
    ├─ Token automatically included
    ↓
DASHBOARD LOADS
    ├─ User data fetched ✅
    ├─ Jobs/Workers list loaded ✅
    ├─ All screens work normally ✅
    ↓
PERSISTENT LOGIN
    ├─ Token saved in SharedPreferences
    ├─ App restart loads token automatically
    ├─ User stays logged in ✅
```

## File Changes Summary

```
lib/core/state/
└─ common_app_state.dart
   └─ login() method: Added token logging and verification

lib/core/services/locator/
└─ service_locator.dart
   └─ getAuthToken() method: Now loads from SharedPreferences fallback

lib/features/worker/services/
└─ api_worker_service.dart
   └─ _cachedWorkerToken getter: Added diagnostic logging
```

## Quick Reference: Is My Token Working?

### Check 1: After Login
```dart
// Should print true
bool hasToken = ServiceLocator.instance.authToken != null;
print('ServiceLocator has token: $hasToken');
```

### Check 2: During API Call
```dart
// Should include Authorization header
final headers = {
  'Authorization': 'Bearer ${_cachedWorkerToken}',
  // ...
};
print('Has auth header: ${headers.containsKey('Authorization')}');
```

### Check 3: API Response
```dart
// Should be 200, not 401
if (response.statusCode == 200) {
  print('✅ API authenticated successfully');
} else if (response.statusCode == 401) {
  print('❌ API rejected request - auth failed');
}
```

### Check 4: Data Display
```dart
// Should show data, not empty
if (workerData != null && workerData.isNotEmpty) {
  print('✅ Dashboard shows data');
} else {
  print('❌ Dashboard is empty - data not loading');
}
```

