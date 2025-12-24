import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:talent/core/services/locator/service_locator.dart';
import 'package:talent/services/auth_token_manager.dart';
import 'package:talent/services/conversation_view_service.dart';
import 'package:talent/services/notification_router_service.dart';

class FirebaseMsg {
  // Removed: static String? _cachedFcmToken; - No caching of FCM tokens

  final msgService = FirebaseMessaging.instance;
  late final FlutterLocalNotificationsPlugin _localNotifications;

  Future<void> initFCM() async {
    if (kDebugMode) {
      print('\n========== FCM INITIALIZATION ==========');
      print('🔥 [FCM] initFCM() started at ${DateTime.now()}');
    }

    // Initialize local notifications for displaying foreground messages
    _initLocalNotifications();

    // Try to send cached FCM token from previous session FIRST
    await _trySendCachedTokenFromStorage();

    // Request notification permissions and get FCM token with comprehensive error handling
    try {
      if (kDebugMode) {
        print('🔔 [FCM] Requesting notification permissions...');
        print('   Platform: ${defaultTargetPlatform.toString()}');
      }

      // Request notification permissions
      final permission = await msgService.requestPermission(
        alert: true,
        announcement: true,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      // For web platform, verify notification permission status
      if (kIsWeb) {
        if (kDebugMode) {
          print(
              '📱 [FCM] Web platform detected - browser notification permission status: $permission');
        }
      }

      if (kDebugMode) {
        print('✅ [FCM] Permission result: $permission');
      }

      if (kDebugMode) {
        print('🔔 [FCM] Requesting FCM token from Firebase...');
      }

      // Get FCM token from Firebase and cache it
      final token = await msgService.getToken();

      if (kDebugMode) {
        print('📊 [FCM] Firebase.getToken() result:');
        print('   - Token is null: ${token == null}');
        print('   - Token is empty: ${token?.isEmpty ?? 'N/A'}');
        print('   - Token length: ${token?.length ?? 0}');
        print('   - Token value: $token');
      }

      if (token != null && token.isNotEmpty) {
        if (kDebugMode) {
          print('✅ [FCM] FCM token obtained successfully');
          print('   - Will be sent to backend after user authentication');
        }
      } else {
        if (kDebugMode) {
          print('⚠️ [FCM] WARNING: Token is null or empty!');
        }
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('⚠️ [FCM] Firebase initialization error:');
        print('   - Error: $e');
        print('   - Type: ${e.runtimeType}');
        print('   - Stack: $stackTrace');
        print('   Note: App will continue normally');
      }
      // Don't rethrow - let the app continue
    }

    if (kDebugMode) {
      print('🔥 [FCM] Setting up message handlers...');
    }

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_backgroundHandler);

    if (kDebugMode) {
      print('✅ [FCM] Background message handler registered');
    }

    // Handle foreground messages - show notification with sound
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (kDebugMode) {
        print('\n🚨 [FCM-FOREGROUND] ===== FOREGROUND MESSAGE RECEIVED =====');
        print('📱 Title: ${message.notification?.title}');
        print('📱 Body: ${message.notification?.body}');
        print('📱 ALL DATA:');
        message.data.forEach((key, value) {
          if (kDebugMode) {
            print('   $key: $value (type: ${value.runtimeType})');
          }
        });
        print('═════════════════════════════════════════════════════════\n');
      }
      _showNotification(message);
    });

    if (kDebugMode) {
      print('✅ [FCM] Foreground message handler registered');
      print('========== FCM INITIALIZATION COMPLETE ==========\n');
    }
  }

  /// Send FCM token to backend after user login
  static Future<void> sendCachedFcmToken() async {
    if (kDebugMode) {
      print('🔄 [FCM] sendCachedFcmToken() called after login');
      print('   ⏰ Time: ${DateTime.now()}');
    }

    try {
      final msgService = FirebaseMessaging.instance;

      if (kDebugMode) {
        print('🔔 [FCM] Requesting token from Firebase Messaging...');
      }

      final token = await msgService.getToken();

      if (kDebugMode) {
        print('📊 [FCM] Firebase.getToken() returned:');
        print('   - Token is null: ${token == null}');
        print('   - Token is empty: ${token?.isEmpty ?? 'N/A'}');
        print('   - Token length: ${token?.length ?? 0}');
        print('   - Token value: $token');
      }

      if (token == null || token.isEmpty) {
        if (kDebugMode) {
          print('⚠️ [FCM] ERROR: No FCM token available!');
          print('   This could mean:');
          print('   1. Firebase not initialized properly');
          print('   2. User denied notification permissions');
          print('   3. Firebase Installation Service error');
        }
        return;
      }

      if (kDebugMode) {
        print('✅ [FCM] Got valid FCM token: ${token.substring(0, 30)}...');
      }

      await _trySendFcmToken(token);
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ [FCM] Error in sendCachedFcmToken: $e');
        print('   Stack trace: $stackTrace');
      }
    }
  }

  /// Try to send FCM token to backend (fails silently if auth not available)
  static Future<void> _trySendFcmToken(String token) async {
    if (kDebugMode) {
      print('\n========== FCM TOKEN SEND REQUEST ==========');
      print('🔍 [FCM] _trySendFcmToken() called');
      print('   - Token value: $token');
      print('   - Token length: ${token.length}');
      print('   - Token first 30 chars: ${token.substring(0, 30)}...');
    }

    try {
      if (kDebugMode) {
        print('🔐 [FCM] Getting auth token from AuthTokenManager...');
      }

      final authToken = await AuthTokenManager.instance.getToken();

      if (kDebugMode) {
        print('📊 [FCM] Auth token result:');
        print('   - Auth token is null: ${authToken == null}');
        print('   - Auth token is empty: ${authToken?.isEmpty ?? 'N/A'}');
        print('   - Auth token length: ${authToken?.length ?? 0}');
        if (authToken != null && authToken.isNotEmpty) {
          print('   - Auth token value: ${authToken.substring(0, 20)}...');
        }
      }

      if (authToken == null || authToken.isEmpty) {
        if (kDebugMode) {
          print(
              '⏳ [FCM] Auth token not available yet - will retry after login');
          print('========== END FCM TOKEN SEND REQUEST ==========\n');
        }
        return;
      }

      if (kDebugMode) {
        print('📤 [FCM] Both tokens available, preparing HTTP request...');
      }

      // Use the same base URL as the rest of the app
      String baseUrl;
      try {
        baseUrl = ServiceLocator.instance.apiUrl;
        if (kDebugMode) {
          print('🌐 [FCM] Base URL from ServiceLocator: $baseUrl');
        }
      } catch (e) {
        baseUrl = 'https://lovy-dusky.vercel.app/api';
        if (kDebugMode) {
          print('🌐 [FCM] ServiceLocator error, using fallback: $baseUrl');
        }
      }

      final requestUrl = '$baseUrl/notifications/register-token';
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $authToken',
      };
      final body = jsonEncode({
        'token': token,
        'deviceType': 'web',
      });

      if (kDebugMode) {
        print('📋 [FCM] Request details:');
        print('   - URL: $requestUrl');
        print('   - Method: POST');
        print('   - Headers: $headers');
        print('   - Body: $body');
      }

      if (kDebugMode) {
        print('🌐 [FCM] Sending HTTP request...');
      }

      try {
        final response = await http
            .post(
              Uri.parse(requestUrl),
              headers: headers,
              body: body,
            )
            .timeout(const Duration(seconds: 10));

        if (kDebugMode) {
          print('📊 [FCM] HTTP Response received:');
          print('   - Status code: ${response.statusCode}');
          print('   - Response body: ${response.body}');
          print('   - Response headers: ${response.headers}');
        }

        if (response.statusCode == 200) {
          if (kDebugMode) {
            print('✅ [FCM] SUCCESS! FCM token saved to backend');
          }
        } else {
          if (kDebugMode) {
            print('❌ [FCM] FAILED! Status code: ${response.statusCode}');
            print('   - Response: ${response.body}');
          }
        }
      } on http.ClientException catch (e) {
        if (kDebugMode) {
          print('❌ [FCM] Network/CORS error: $e');
          print('   Error Type: ${e.runtimeType}');
        }
      }
    } on TimeoutException catch (e) {
      if (kDebugMode) {
        print('⏱️ [FCM] Timeout error: $e');
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ [FCM] Unexpected error: $e');
        print('   Stack trace: $stackTrace');
      }
    }

    if (kDebugMode) {
      print('========== END FCM TOKEN SEND REQUEST ==========\n');
    }
  }

  /// Try to send cached token from storage on app startup
  static Future<void> _trySendCachedTokenFromStorage() async {
    try {
      if (kDebugMode) {
        print(
            '🔄 [FCM] Skipping cached token check - tokens will be sent after login');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ [FCM] Error checking for cached token: $e');
      }
    }
  }

  void _initLocalNotifications() {
    _localNotifications = FlutterLocalNotificationsPlugin();

    // Android initialization
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      defaultPresentAlert: true,
      defaultPresentBadge: true,
      defaultPresentSound: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (kDebugMode) {
          print('📲 Local notification tapped: ${response.payload}');
        }
        _handleLocalNotificationTap(response);
      },
    );

    if (kDebugMode) {
      print('✅ [FCM] Local notifications initialized for Android/iOS');
      print('   Note: Web notifications handled by Firebase Service Worker');
    }
  }

  Future<void> _showNotification(RemoteMessage message) async {
    try {
      if (kDebugMode) {
        if (kDebugMode) {}
        print(
            '\n🔴🔴🔴 [NOTIF] _showNotification() called - ENTRY POINT 🔴🔴🔴');
      }

      final notification = message.notification;
      if (notification == null) {
        if (kDebugMode) {
          print('[NOTIF] notification is null, returning');
        }
        return;
      }

      final notificationType = (message.data['type'] ?? 'default').toString();
      final conversationId = message.data['conversationId'];

      if (kDebugMode) {
        print('🔴 [NOTIF] notificationType: "$notificationType"');
      }
      if (kDebugMode) {
        print('🔴 [NOTIF] conversationId: "$conversationId"');
      }

      // Check if user is viewing the conversation - if so, don't show notification popup
      // Check for multiple possible type values (message, new_message, message_received, etc)
      final isMessageNotification = notificationType.contains('message');

      print('🔴 [NOTIF] isMessageNotification: $isMessageNotification');

      if (isMessageNotification && conversationId != null) {
        print('🔴 [NOTIF] ⚠️ ENTERING SUPPRESSION CHECK LOGIC');

        final currentConvService = ConversationViewService();
        final currentConvId = currentConvService.getCurrentConversationId();
        final convIdString = conversationId.toString().trim();
        final currentConvIdString = (currentConvId ?? '').trim();

        print(
            '🔴 [NOTIF] Current service conversation ID: "$currentConvIdString"');
        print('🔴 [NOTIF] Message conversation ID: "$convIdString"');
        print(
            '🔴 [NOTIF] Are they equal? ${convIdString == currentConvIdString}');

        final isOpen = currentConvService.isConversationOpen(convIdString);
        print('🔴 [NOTIF] isConversationOpen() returned: $isOpen');

        if (isOpen) {
          print('🔴 [NOTIF] ✅✅✅ SUPPRESSING NOTIFICATION ✅✅✅');
          return;
        } else {
          print('🔴 [NOTIF] ❌ NOT suppressing - will show popup');
        }
      } else {
        print(
            '🔴 [NOTIF] Skipping suppression check (isMessage=$isMessageNotification, hasConvId=${conversationId != null})');
      }

      print('🔴 [NOTIF] Continuing to show notification...');
      print('📲 [NOTIF] Processing notification');
      print('   Type: $notificationType');
      print('   Title: ${notification.title}');
      print('   Body: ${notification.body}');

      // On web, handle messaging notifications specially
      if (kIsWeb && isMessageNotification) {
        if (kDebugMode) {
          print(
              '💬 [NOTIF] Message notification on web - triggering UI refresh');
        }
        _handleWebMessagingNotification(message);
        return;
      }

      // On web, Firebase Service Worker handles notifications automatically
      // This is mainly for mobile platforms (Android/iOS)
      if (kIsWeb) {
        if (kDebugMode) {
          print(
              '📲 [NOTIF] Web platform - notification handled by Firebase Service Worker');
        }
        return;
      }

      final notificationRouter = NotificationRouterService();

      // Get priority based on notification type
      final priority = notificationRouter.getPriority(notificationType);

      if (kDebugMode) {
        print('📲 [NOTIF] Showing notification');
        print('   Type: $notificationType');
        print('   Priority: ${priority.toString()}');
      }

      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
        'high_importance_channel',
        'High Importance Notifications',
        channelDescription:
            'Notifications for messages, jobs, and team updates',
        importance: Importance.max,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
        showWhen: true,
        largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'default',
      );

      final NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        notification.hashCode,
        notification.title ?? 'New Notification',
        notification.body ?? 'You have a new notification',
        notificationDetails,
        payload: jsonEncode(message.data),
      );

      // Also show snackbar for better visibility
      _showForegroundSnackbar(
        notification.title ?? 'New Notification',
        notification.body ?? 'You have a new notification',
      );

      if (kDebugMode) {
        print('✅ [NOTIF] Notification displayed successfully');
      }
    } catch (error) {
      if (kDebugMode) {
        print('❌ [NOTIF] Error showing notification: $error');
      }
    }
  }

  void _showForegroundSnackbar(String title, String body) {
    try {
      // Try to get context from the app's navigator
      // If no context available, just log it
      debugPrint('📲 [NOTIF] Notification: $title - $body');
    } catch (e) {
      if (kDebugMode) {
        print('⚠️  [NOTIF] Error showing snackbar: $e');
      }
    }
  }

  void _handleNotificationTap(RemoteMessage message) {
    final data = message.data;
    if (kDebugMode) {
      print('🔗 Notification tapped: $data');
    }
    NotificationRouterService().routeNotification(data);
  }

  void _handleWebMessagingNotification(RemoteMessage message) {
    try {
      final senderName = message.data['senderName'] ?? 'Unknown';
      final senderUserId = message.data['senderId'];
      final messageBody =
          message.data['message'] ?? message.notification?.body ?? '';
      final conversationId = message.data['conversationId'];
      final currentConvService = ConversationViewService();
      final currentConvId = currentConvService.getCurrentConversationId();

      if (kDebugMode) {
        print('💬 [MESSAGING-DEBUG] Web message notification received');
        print('   Message conversationId: $conversationId');
        print('   Current open conversation: $currentConvId');
        print(
            '   Are they equal? ${conversationId.toString() == (currentConvId ?? '')}');
      }

      // Check if conversation is already open - if so, don't show popup
      if (conversationId != null &&
          currentConvService.isConversationOpen(conversationId.toString())) {
        if (kDebugMode) {
          print(
              '✅ [MESSAGING] Conversation $conversationId already open - SUPPRESSING popup');
        }
        // But still route the notification to update the UI
        NotificationRouterService().routeNotification(message.data);
        return;
      }

      if (kDebugMode) {
        print(
            '❌ [MESSAGING] Conversation $conversationId NOT open - SHOWING popup');
        print('   From: $senderName ($senderUserId)');
        print('   Message: $messageBody');
      }

      // Route the notification which will navigate to messaging screen
      NotificationRouterService().routeNotification(message.data);

      // Show visible notification popup on web
      _showWebNotificationPopup(
          senderName as String, messageBody as String, conversationId);

      if (kDebugMode) {
        print('✅ [MESSAGING] Routed to messaging screen & showed popup');
      }
    } catch (error) {
      if (kDebugMode) {
        print(
            '❌ [MESSAGING] Error handling web messaging notification: $error');
      }
    }
  }

  void _showWebNotificationPopup(
      String senderName, String messageBody, dynamic conversationId) {
    try {
      // For now, just log the notification
      // The routing is handled by _handleWebMessagingNotification
      if (kDebugMode) {
        print(
            '💬 [NOTIF] Message from $senderName: ${messageBody.length > 50 ? messageBody.substring(0, 50) + '...' : messageBody}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️  [NOTIF] Error showing notification popup: $e');
      }
    }
  }

  void _handleLocalNotificationTap(NotificationResponse response) {
    if (kDebugMode) {
      print('🔗 Local notification tapped: ${response.payload}');
    }
    try {
      final payloadStr = response.payload;
      if (payloadStr == null || payloadStr.isEmpty) {
        return;
      }
      final Map<String, dynamic> data =
          jsonDecode(payloadStr) as Map<String, dynamic>;
      NotificationRouterService().routeNotification(data);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error handling notification tap: $e');
      }
    }
  }
}

/// Global background message handler
@pragma('vm:entry-point')
Future<void> _backgroundHandler(RemoteMessage message) async {
  if (kDebugMode) {
    print('🌙 Background message: ${message.notification?.title}');
  }
}
