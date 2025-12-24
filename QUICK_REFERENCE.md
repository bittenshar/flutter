# 🚀 Auth Token Storage - Quick Reference

## What Changed?
Optimized auth token storage in `common_app_state.dart` to use **SharedPreferences** with a dual-manager system.

## Key Points

### Storage Location
✅ **SharedPreferences** (native Flutter persistent storage)

### Token Managers
1. **EnhancedTokenManager** → Handles JWT tokens
2. **AuthTokenManager** → Handles user/business data

### How It Works
```
User Login
  ↓
Store token (EnhancedTokenManager) + user data (AuthTokenManager)
  ↓
App Closed & Reopened
  ↓
Load token + validate expiry (EnhancedTokenManager)
  ↓
Load user data (AuthTokenManager)
  ↓
Restore session ✅
```

## Storage Keys

| Purpose | Key | Manager |
|---------|-----|---------|
| Worker token | `worker_auth_token` | Enhanced |
| Employer token | `employee_auth_token` | Enhanced |
| Worker expiry | `worker_token_expiry` | Enhanced |
| Employer expiry | `employee_token_expiry` | Enhanced |
| User info | `user_data` | Auth |
| Businesses | `business_data` | Auth |

## Code Reference

### Check Token Status
```dart
final token = await enhanced_tokens.EnhancedTokenManager.instance
    .getAuthToken(enhanced_tokens.UserType.worker);
```

### Get User Data
```dart
final userData = await AuthTokenManager.instance.getUserData();
```

### Logout (Clears Everything)
```dart
await enhanced_tokens.EnhancedTokenManager.instance.clearAllTokens();
await AuthTokenManager.instance.clearAll();
```

## Testing

| Test | How | Expected Result |
|------|-----|-----------------|
| Session restore | Login → Close app → Reopen | Logged in (no login screen) |
| Logout | Logout → Reopen | Login screen shown |
| Expired token | Set expiry to past → Reopen | Login screen shown |
| Clear data | Uninstall app → Reinstall | Login screen shown |

## Troubleshooting

### Issue: Login screen on every restart
**Solution:** 
- Clear app cache: Settings → Apps → [App] → Storage → Clear Cache
- Reinstall app
- Try login again

### Issue: User data not showing
**Solution:**
- Check user data stored: `await AuthTokenManager.instance.getUserData()`
- Verify token valid: Check token expiry
- Clear all and login again

### Issue: Token validation error
**Solution:**
- Token may be expired (check timestamp)
- Backend may have revoked token
- Login again with fresh token

## Files Modified
✅ `lib/core/state/common_app_state.dart`

## No User Action Required
✅ Existing users can upgrade seamlessly
✅ No breaking changes
✅ First login will use new storage format

## Security Level
🔒 Good for:
- Local caching
- JWT validation
- Session restoration

🔐 Could improve:
- Token encryption
- Biometric auth
- Secure storage option

---

**Status:** ✅ Complete & Working
**Date:** December 21, 2025
