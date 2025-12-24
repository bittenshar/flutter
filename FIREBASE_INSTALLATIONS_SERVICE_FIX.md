# 🔧 Firebase Installations Service Unavailability - Troubleshooting Guide

## Problem
When running the Flutter app on Android, you see this error:

```
E/FirebaseMessaging( 6305): Failed to get FIS auth token
E/FirebaseMessaging( 6305): Caused by: com.google.firebase.installations.FirebaseInstallationsException: 
Firebase Installations Service is unavailable. Please try again later.
E/flutter ( 6305): [ERROR:flutter/runtime/dart_vm_initializer.cc(40)] Unhandled Exception: 
[firebase_messaging/unknown] java.io.IOException: SERVICE_NOT_AVAILABLE
```

**This is NOT a critical error** - your app will continue to work normally. The app just won't be able to receive push notifications until the Firebase service recovers.

## Root Causes

1. **Firebase Installations Service Temporarily Unavailable** (most common)
   - Google's Firebase servers are temporarily having issues
   - Solution: Wait a few minutes and restart the app

2. **Google Play Services Outdated**
   - Your device's Google Play Services need updating
   - Solution: Update Google Play Services from Play Store

3. **Network Connectivity Issues**
   - Device can't reach Firebase servers
   - Solution: Check WiFi/mobile connection

4. **Incorrect google-services.json**
   - Configuration mismatch between Firebase Console and app
   - Solution: Re-download from Firebase Console

5. **Google Play Services Not Installed**
   - Some emulators or devices don't have it
   - Solution: Use a physical device or install Google Play Services

## Solutions (In Order)

### ✅ Solution 1: Just Wait (Usually Works)
The Firebase service often recovers automatically within minutes.

**Test**: Restart the app after 5 minutes
```bash
flutter run
```

### ✅ Solution 2: Update Google Play Services
On your Android device:
1. Open **Google Play Store**
2. Search for **"Google Play Services"**
3. Tap **Update** if available
4. Wait for update to complete
5. Restart your Flutter app

### ✅ Solution 3: Verify Firebase Configuration
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select **work-connect-1aace** project
3. Click ⚙️ **Project Settings**
4. Select **Android** app
5. Download **google-services.json**
6. Replace: `dhruvflutter Newwwwwwww/android/app/google-services.json`
7. Run: `flutter clean && flutter pub get`
8. Restart: `flutter run`

### ✅ Solution 4: Check Network Connection
```bash
# On your device, verify internet connection
# Test with: https://www.google.com or https://www.firebase.com
```

### ✅ Solution 5: Clear App Cache & Reinstall
```bash
# On your development machine
flutter clean
flutter pub get
flutter run --no-build-per-source
```

### ✅ Solution 6: Use Emulator with Play Services
If using Android Emulator, ensure you're using an image **with Google Play services**:
- ❌ Avoid: "API 35" (no Play Services)
- ✅ Use: "API 35 with Google Play Services" or "Google Play System Image"

## What The Fix Does

The fix in `firebase_msg.dart` wraps the `getToken()` call in a try-catch block:

**Before** (app crashes):
```dart
final token = await msgService.getToken();  // Throws unhandled exception
```

**After** (app continues gracefully):
```dart
try {
  final token = await msgService.getToken();
  // Process token...
} catch (e) {
  print('⚠️ [FCM] Failed to get Firebase token: $e');
  // App continues normally, just without push notifications
}
```

## How The App Works Now

1. **App starts** → Tries to get FCM token
2. **Firebase unavailable** → Logs warning, doesn't crash
3. **User can**:
   - ✅ Log in and use the app normally
   - ✅ View jobs, applications, messages
   - ❌ Won't receive push notifications until token registered
4. **Later when service recovers** → Token auto-registers on next login or restart

## Expected Behavior After Fix

### In Console Logs
```
⚠️ [FCM] Failed to get Firebase token: ...SERVICE_NOT_AVAILABLE
   This may happen if Firebase Installations Service is temporarily unavailable
   The app will continue to work normally
```

**Not**:
```
[ERROR:flutter/runtime/dart_vm_initializer.cc(40)] Unhandled Exception
```

### In App
- ✅ App loads normally
- ✅ Login works
- ✅ Can navigate all screens
- ⚠️ Won't receive push notifications (until service recovers)

## Permanent Fix Attempt

If the problem persists for hours/days:

### Option 1: Use Staging/Development Backend
```dart
// In app_config.dart or service_locator.dart
static const String baseUrl = 'http://10.0.2.2:3000/api';  // Local backend
```

### Option 2: Disable FCM During Development
```dart
// Temporarily comment out in firebase_msg.dart
// final token = await msgService.getToken();
```

### Option 3: Switch to Different Firebase Project
1. Create new Firebase project
2. Download new google-services.json
3. Update config
4. Test with fresh Firebase instance

## Monitoring

Add these logs to monitor FCM status:

```dart
// In app startup
final prefs = await SharedPreferences.getInstance();
final savedToken = prefs.getString('firebase_fcm_token');
print('📱 Saved FCM Token: $savedToken');
```

## Files Modified
- ✅ `lib/firebase_msg.dart` - Added try-catch error handling

## Contact Firebase Support

If problem persists for 24+ hours and affects production:
1. Visit [Firebase Console](https://console.firebase.google.com/)
2. Click **Support** (bottom left)
3. Create issue with:
   - Project ID: `work-connect-1aace`
   - Timestamp when error started
   - Device model and Android version
   - google-services.json (remove secrets first)

---

**Status**: ✅ ERROR HANDLING IMPLEMENTED  
**Date**: 2025-12-20  
**Version**: 1.0  
**Priority**: Low (non-critical)
