// ignore_for_file: avoid_print, prefer_single_quotes

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:talent/core/models/models.dart';
import 'package:talent/core/services/location_service.dart';
import 'package:talent/core/services/locator/service_locator.dart';
import 'package:talent/core/services/push_notification_service.dart';
import 'package:talent/firebase_msg.dart';

import 'package:talent/services/auth/enhanced_token_manager.dart'
    as enhanced_tokens;
import 'package:talent/services/auth_token_manager.dart';

class CommonAppState extends ChangeNotifier {
  CommonAppState(this._serviceLocator) {
    _init();
  }

  final ServiceLocator _serviceLocator;

  // ================== INIT STATE ==================
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  User? _currentUser;
  User? get currentUser => _currentUser;

  UserType? _activeRole;
  UserType? get activeRole => _activeRole;

  bool get hasValidSession => _currentUser != null && _activeRole != null;

  // ================== INIT ==================
  Future<void> _init() async {
    _startLocationUpdates();
    await _restoreSession();
  }

  Future<void> _restoreSession() async {
    _setBusy(true);

    try {
      // 1️⃣ Restore token (worker preferred)
      String? token = await enhanced_tokens.EnhancedTokenManager.instance
          .getAuthToken(enhanced_tokens.UserType.worker);

      token ??= await enhanced_tokens.EnhancedTokenManager.instance
          .getAuthToken(enhanced_tokens.UserType.employee);

      if (token == null || token.isEmpty) {
        _clearAuthState();
        return;
      }

      // 2️⃣ Restore cached user
      final authManager = AuthTokenManager.instance;
      final userData = await authManager.getUserData();

      if (userData == null || userData['user'] == null) {
        await authManager.clearAll();
        _clearAuthState();
        return;
      }

      final userMap = userData['user'] as Map<String, dynamic>;

      final restoredUser = User(
        id: userMap['_id']?.toString() ?? '',
        firstName: userMap['firstName']?.toString() ?? '',
        lastName: userMap['lastName']?.toString() ?? '',
        email: userMap['email']?.toString() ?? '',
        phone: userMap['phone']?.toString(),
        type: userMap['userType'] == 'worker'
            ? UserType.worker
            : UserType.employer,
        isPremium: userMap['isPremium'] == true,
        freeJobsPosted: (userMap['freeJobsPosted'] as num?)?.toInt() ?? 0,
        freeApplicationsUsed:
            (userMap['freeApplicationsUsed'] as num?)?.toInt() ?? 0,
        selectedBusinessId: userMap['selectedBusinessId']?.toString(),
        roles: const [],
        ownedBusinesses: const [],
        teamBusinesses: const [],
      );

      _currentUser = restoredUser;
      _activeRole = restoredUser.type;

      // 3️⃣ CRITICAL: hydrate ServiceLocator BEFORE any API call
      await _serviceLocator.updateAuthToken(token, role: restoredUser.type);
      _serviceLocator.updateCurrentUser(restoredUser);

      // 4️⃣ Side effects
      unawaited(FirebaseMsg.sendCachedFcmToken());
      unawaited(_initializePushNotifications());
    } catch (e) {
      await enhanced_tokens.EnhancedTokenManager.instance.clearAllTokens();
      await AuthTokenManager.instance.clearAll();
      _clearAuthState();
    } finally {
      _setBusy(false);
      _isInitialized = true;
      notifyListeners();

      if (kDebugMode) {
        print(
          '🏁 APP INIT DONE → initialized=$_isInitialized, '
          'session=$hasValidSession, '
          'user=${_currentUser?.email}',
        );
      }
    }
  }

  // ================== AUTH ==================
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

      if (user == null) {
        return message;
      }

      _currentUser = user;
      _activeRole = user.type;

      // 🔑 Get token from storage (it was just stored by ApiAuthService)
      var token = _serviceLocator.authToken;
      if (token == null || token.isEmpty) {
        // If not in memory, try to retrieve from persistent storage
        token = await _serviceLocator.getAuthToken();
      }

      if (token == null || token.isEmpty) {
        throw Exception('Login succeeded but token missing');
      }

      if (kDebugMode) {
        print(
          '🔐 Login success → token: ${token.substring(0, math.min(20, token.length))}...',
        );
      }

      // 🔥 SINGLE SOURCE UPDATE
      await _serviceLocator.updateAuthToken(token, role: user.type);
      _serviceLocator.updateCurrentUser(user);

      unawaited(FirebaseMsg.sendCachedFcmToken());
      unawaited(_initializePushNotifications());

      notifyListeners();
      return message;
    } finally {
      _setBusy(false);
    }
  }

  Future<String> signup({
    required String firstname,
    required String lastname,
    required String email,
    required String password,
    required UserType userType,
  }) async {
    _setBusy(true);

    try {
      final user = await _serviceLocator.auth.signup(
        firstname: firstname,
        lastname: lastname,
        email: email,
        password: password,
        userType: userType,
      );

      _currentUser = user;
      _activeRole = user.type;

      // 🔑 Get token from storage (it was just stored by ApiAuthService)
      var token = _serviceLocator.authToken;
      if (token == null || token.isEmpty) {
        // If not in memory, try to retrieve from persistent storage
        token = await _serviceLocator.getAuthToken();
      }

      if (token == null || token.isEmpty) {
        throw Exception('Signup succeeded but token missing');
      }

      if (kDebugMode) {
        print(
          '🔐 Signup success → token: ${token.substring(0, math.min(20, token.length))}...',
        );
      }

      // 🔥 SINGLE SOURCE UPDATE
      await _serviceLocator.updateAuthToken(token, role: user.type);
      _serviceLocator.updateCurrentUser(user);

      unawaited(FirebaseMsg.sendCachedFcmToken());
      unawaited(_initializePushNotifications());

      notifyListeners();
      return 'Account created successfully';
    } on Exception catch (e) {
      return 'Signup failed: ${e.toString()}';
    } finally {
      _setBusy(false);
    }
  }

  Future<void> logout() async {
    _setBusy(true);

    try {
      await enhanced_tokens.EnhancedTokenManager.instance.clearAllTokens();
      await AuthTokenManager.instance.clearAll();
      await _serviceLocator.auth.logout();
      _clearAuthState();
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  // ================== HELPERS ==================
  void _setBusy(bool value) {
    if (_isBusy == value) return;
    _isBusy = value;
    notifyListeners();
  }

  void _clearAuthState() {
    _currentUser = null;
    _activeRole = null;
  }

  // ================== NOTIFICATIONS ==================
  final List<AppNotification> _notifications = [];
  List<AppNotification> get notifications => _notifications;

  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  Future<void> loadNotifications() async {
    if (_currentUser == null) return;

    _setBusy(true);
    try {
      final response =
          await _serviceLocator.messaging.fetchNotifications(_currentUser!.id);

      _notifications
        ..clear()
        ..addAll(response);

      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> markNotificationsAsRead({
    List<String>? notificationIds,
  }) async {
    if (_currentUser == null) return;

    _setBusy(true);
    try {
      await _serviceLocator.messaging.markNotificationsAsRead(
        userId: _currentUser!.id,
        notificationIds: notificationIds,
      );
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  // ================== PUSH ==================
  Future<void> _initializePushNotifications() async {
    await PushNotificationService.instance.initialize(
      baseUrl: _serviceLocator.apiUrl,
      authToken: _serviceLocator.authToken,
    );
  }

  // ================== LOCATION ==================
  Timer? _locationTimer;

  void _startLocationUpdates() {
    _locationTimer?.cancel();
    _locationTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => LocationService.instance.getCurrentLocation(),
    );
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }
}

typedef AppState = CommonAppState;
