// ignore_for_file: avoid_print, prefer_single_quotes

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:talent/core/models/models.dart';
import 'package:talent/core/services/base/base_api_service.dart';
import 'package:talent/core/services/location_service.dart';
import 'package:talent/core/services/locator/service_locator.dart';
import 'package:talent/features/worker/worker/worker_repository.dart';

class WorkerAppState extends ChangeNotifier {
  WorkerAppState(this._serviceLocator) {
    _init();
  }

  final ServiceLocator _serviceLocator;
  ServiceLocator get service => _serviceLocator;
  User? get currentUser => _serviceLocator.currentUser;
  late WorkerRepository _workerRepo;

  // Worker state
  WorkerProfile? _workerProfile;
  WorkerDashboardMetrics? _workerMetrics;
  List<JobPosting> _workerJobs = [];
  List<Application> _workerApplications = [];
  List<AttendanceRecord> _workerAttendance = [];
  List<Shift> _workerShifts = [];
  List<SwapRequest> _swapRequests = [];
  bool _isWorkerJobsRefreshing = false;
  Future<void>? _workerJobsRefreshFuture;
  Future<void>? _workerApplicationsRefreshFuture;
  DateTime? _lastWorkerJobsRefresh;
  DateTime? _lastWorkerApplicationsRefresh;
  static const Duration _workerDataRefreshThrottle = Duration(seconds: 45);

  // Worker preferences and settings
  List<EmploymentRecord> _workerEmploymentHistory = [];
  bool _isLoadingEmploymentHistory = false;
  List<EmployerFeedback> _workerFeedback = [];
  bool _isLoadingWorkerFeedback = false;

  // ================== Getters ==================
  WorkerProfile? get workerProfile => _workerProfile;
  WorkerDashboardMetrics? get workerMetrics => _workerMetrics;
  List<JobPosting> get workerJobs => _workerJobs;
  List<Application> get workerApplications => _workerApplications;
  bool get isWorkerJobsRefreshing => _isWorkerJobsRefreshing;
  List<AttendanceRecord> get workerAttendance => _workerAttendance;
  List<Shift> get workerShifts => _workerShifts;
  List<SwapRequest> get swapRequests => _swapRequests;
  List<EmploymentRecord> get workerEmploymentHistory =>
      List.unmodifiable(_workerEmploymentHistory);
  bool get isLoadingEmploymentHistory => _isLoadingEmploymentHistory;
  List<EmployerFeedback> get workerFeedback =>
      List.unmodifiable(_workerFeedback);
  bool get isLoadingWorkerFeedback => _isLoadingWorkerFeedback;
  bool get isBusy => _isBusy;

  // ================== Initialization ==================
  Future<void> _init() async {
    _workerRepo = WorkerRepository(serviceLocator: _serviceLocator);
    await _hydrateFromCache();
    // Force network only on initial startup, with timeout
    try {
      await _loadWorkerDashboardData(forceNetwork: true, ignoreThrottle: true)
          .timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          debugPrint('⚠️ Worker dashboard data loading timed out after 15s');
          notifyListeners(); // Notify listeners to allow UI to show partial data
        },
      );
    } catch (e) {
      debugPrint('Error loading worker dashboard: $e');
      notifyListeners(); // Still notify to unblock UI
    }
  }

  // ================== Worker Preferences Methods ==================
  Future<void> updateWorkerPreferences({
    double? minimumPay,
    double? maxTravelDistance,
    bool? availableForFullTime,
    bool? availableForPartTime,
    bool? availableForTemporary,
    String? weekAvailability,
  }) async {
    if (_workerProfile == null) return;

    final workerId = _workerProfile!.id.isNotEmpty
        ? _workerProfile!.id
        : (_serviceLocator.currentUser?.id ?? '');

    if (workerId.isEmpty) {
      debugPrint('⚠️ Cannot update worker profile: missing workerId');
      return;
    }

    _setBusy(true);
    try {
      final updatedProfile = await _serviceLocator.worker.updateWorkerProfile(
        workerId: workerId,
        minimumPay: minimumPay,
        maxTravelDistance: maxTravelDistance,
        availableForFullTime: availableForFullTime,
        availableForPartTime: availableForPartTime,
        availableForTemporary: availableForTemporary,
        weekAvailability: weekAvailability,
      );
      _workerProfile = updatedProfile;
      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> updatePrivacySettings({
    bool? isVisible,
    bool? locationEnabled,
    bool? shareWorkHistory,
  }) async {
    if (_workerProfile == null) return;

    final workerId = _workerProfile!.id.isNotEmpty
        ? _workerProfile!.id
        : (_serviceLocator.currentUser?.id ?? '');

    if (workerId.isEmpty) {
      debugPrint('⚠️ Cannot update worker profile: missing workerId');
      return;
    }

    _setBusy(true);
    try {
      final updatedProfile = await _serviceLocator.worker.updateWorkerProfile(
        workerId: workerId,
        isVisible: isVisible,
        locationEnabled: locationEnabled,
        shareWorkHistory: shareWorkHistory,
      );
      _workerProfile = updatedProfile;
      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> updateWorkerNotificationSettings({
    bool? pushEnabled,
    bool? emailEnabled,
  }) async {
    if (_workerProfile == null) return;

    final workerId = _workerProfile!.id.isNotEmpty
        ? _workerProfile!.id
        : (_serviceLocator.currentUser?.id ?? '');

    if (workerId.isEmpty) {
      debugPrint('⚠️ Cannot update worker profile: missing workerId');
      return;
    }

    _setBusy(true);
    try {
      final updatedProfile = await _serviceLocator.worker.updateWorkerProfile(
        workerId: workerId,
        notificationsEnabled: pushEnabled,
        emailNotificationsEnabled: emailEnabled,
      );
      _workerProfile = updatedProfile;
      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> deleteAccount() async {
    _setBusy(true);
    try {
      final token = await _serviceLocator.getAuthToken();
      final response = await http.delete(
        Uri.parse('${_serviceLocator.apiUrl}/workers/me'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception(
          'Failed to delete account: ${response.statusCode} ${response.body}',
        );
      }

      await _serviceLocator.auth.logout();
      _resetState();
    } finally {
      _setBusy(false);
    }
  }

  // ================== Worker Dashboard Data ==================
  Future<void> _loadWorkerDashboardData({
    bool forceNetwork = false,
    bool ignoreThrottle = false,
  }) async {
    final user = _serviceLocator.currentUser;
    if (user == null) return;

    final workerId = user.id;
    final resolvedWorkerId = _extractObjectId(workerId) ?? workerId;

    // Use intelligent throttling - don't force network on every call
    await Future.wait([
      refreshWorkerJobs(
          forceNetwork: forceNetwork, ignoreThrottle: ignoreThrottle),
      refreshWorkerApplications(
          forceNetwork: forceNetwork, ignoreThrottle: ignoreThrottle),
    ]);

    final backgroundTasks = <Future<void>>[
      () async {
        try {
          _workerMetrics =
              await _serviceLocator.worker.fetchWorkerDashboardMetrics('me');
        } catch (error, stackTrace) {
          debugPrint('Error fetching worker dashboard metrics: $error');
          debugPrint(stackTrace.toString());
        } finally {
          notifyListeners();
        }
      }(),
      () async {
        try {
          _workerAttendance = await _serviceLocator.worker
              .fetchWorkerAttendance(resolvedWorkerId);
        } catch (error, stackTrace) {
          debugPrint('❌ Error loading worker attendance records: $error');
          debugPrint(stackTrace.toString());
        } finally {
          notifyListeners();
        }
      }(),
      () async {
        final wasLoading = _isLoadingEmploymentHistory;
        if (!wasLoading) {
          _isLoadingEmploymentHistory = true;
        }
        try {
          _workerEmploymentHistory =
              await _serviceLocator.worker.fetchEmploymentHistory('me');
        } catch (error, stackTrace) {
          debugPrint('Error loading employment history: $error');
          debugPrint(stackTrace.toString());
        } finally {
          if (!wasLoading) {
            _isLoadingEmploymentHistory = false;
          }
          notifyListeners();
        }
      }(),
      () async {
        final wasLoading = _isLoadingWorkerFeedback;
        if (!wasLoading) {
          _isLoadingWorkerFeedback = true;
        }
        try {
          _workerFeedback =
              await _serviceLocator.worker.fetchWorkerFeedback('me');
        } catch (error, stackTrace) {
          debugPrint('Error loading worker feedback: $error');
          debugPrint(stackTrace.toString());
        } finally {
          if (!wasLoading) {
            _isLoadingWorkerFeedback = false;
          }
          notifyListeners();
        }
      }(),
    ];

    unawaited(Future.wait(backgroundTasks));

    _workerProfile ??= WorkerProfile(
      id: user.id,
      firstName: user.firstName,
      lastName: user.lastName,
      email: user.email,
      phone: '',
      emailNotificationsEnabled: true,
      skills: const ['Customer Service', 'Food Service'],
      experience: '2 years',
      bio: 'Experienced worker ready for new opportunities',
      rating: 4.5,
      completedJobs: 15,
      totalEarnings: 2500.0,
      languages: const ['English', 'Spanish'],
      availability: const [],
      isVerified: false,
      weeklyEarnings: 350.0,
      preferredRadiusMiles: 10.0,
      notificationsEnabled: true,
    );

    _workerMetrics ??= const WorkerDashboardMetrics(
      availableJobs: 8,
      activeApplications: 2,
      upcomingShifts: 3,
      completedHours: 120,
      earningsThisWeek: 450.0,
      freeApplicationsRemaining: 2,
      isPremium: false, userId: '',
    );

    notifyListeners();
  }

  Future<void> quickDashboardLoad() async {
    // Quick load uses caching and throttling
    await _loadWorkerDashboardData(forceNetwork: false, ignoreThrottle: false);
  }

  Future<void> lightRefreshActiveRole() async {
    // Light refresh respects throttling
    await _loadWorkerDashboardData(forceNetwork: false, ignoreThrottle: false);
  }

  Future<void> refreshActiveRole() async {
    // Full refresh forces network but respects throttling
    await _loadWorkerDashboardData(forceNetwork: true, ignoreThrottle: false);
  }

  // ================== Worker Job Methods ==================
  Future<void> refreshWorkerJobs({
    bool forceNetwork = false,
    bool ignoreThrottle = false,
  }) async {
    final user = _serviceLocator.currentUser;
    if (user == null) return;

    final now = DateTime.now();
    final isThrottled =
        !forceNetwork && !ignoreThrottle && _lastWorkerJobsRefresh != null
            ? now.difference(_lastWorkerJobsRefresh!) <
                    _workerDataRefreshThrottle &&
                _workerJobs.isNotEmpty
            : false;

    if (isThrottled) {
      if (kDebugMode) {
        debugPrint('⏱️ Skipping worker jobs refresh (recently updated)');
      }
      return;
    }

    if (_workerJobsRefreshFuture != null) {
      return _workerJobsRefreshFuture!;
    }

    Future<void> run() async {
      _isWorkerJobsRefreshing = true;
      try {
        // Get cached jobs with timeout
        final cachedJobs = await _workerRepo
            .getJobsSWR(user.id)
            .timeout(const Duration(seconds: 8), onTimeout: () => []);
        if (cachedJobs.isNotEmpty) {
          _workerJobs = cachedJobs;
          notifyListeners();
        }

        // Refresh from network with timeout
        await _workerRepo
            .refreshJobs(user.id)
            .timeout(const Duration(seconds: 10), onTimeout: () {});

        final freshJobs = await _workerRepo
            .getJobsSWR(user.id)
            .timeout(const Duration(seconds: 8), onTimeout: () => _workerJobs);
        _workerJobs = freshJobs;
        _lastWorkerJobsRefresh = DateTime.now();
        notifyListeners();
      } catch (error, stackTrace) {
        debugPrint('❌ Error refreshing worker jobs: $error');
        debugPrint(stackTrace.toString());
        // Don't fail silently - notify listeners to show cached data
        notifyListeners();
      } finally {
        _isWorkerJobsRefreshing = false;
        _workerJobsRefreshFuture = null;
      }
    }

    _workerJobsRefreshFuture = run();
    return _workerJobsRefreshFuture!;
  }

  Future<void> refreshWorkerApplications({
    bool forceNetwork = false,
    bool ignoreThrottle = false,
  }) async {
    final user = _serviceLocator.currentUser;
    if (user == null) {
      if (kDebugMode) {
        print(
            '❌ [WorkerAppState] refreshWorkerApplications() - No current user');
      }
      return;
    }

    if (kDebugMode) {
      print(
          '🔵 [WorkerAppState] refreshWorkerApplications() called - forceNetwork: $forceNetwork, ignoreThrottle: $ignoreThrottle');
    }

    final now = DateTime.now();
    final isThrottled = !forceNetwork &&
            !ignoreThrottle &&
            _lastWorkerApplicationsRefresh != null
        ? now.difference(_lastWorkerApplicationsRefresh!) <
                _workerDataRefreshThrottle &&
            _workerApplications.isNotEmpty
        : false;

    if (isThrottled) {
      if (kDebugMode) {
        print(
            '⏱️ [WorkerAppState] Skipping applications refresh (recently updated)');
      }
      return;
    }

    if (_workerApplicationsRefreshFuture != null) {
      if (kDebugMode) {
        print(
            '⏱️ [WorkerAppState] Refresh already in progress, returning existing future');
      }
      return _workerApplicationsRefreshFuture!;
    }

    Future<void> run() async {
      try {
        if (kDebugMode) {
          print(
              '🔵 [WorkerAppState] refreshWorkerApplications() starting - User ID: ${user.id}');
        }

        // Get cached applications with timeout
        if (kDebugMode) {
          print('🔵 [WorkerAppState] Fetching cached applications...');
        }
        final cached = await _workerRepo
            .getApplicationsSWR(user.id)
            .timeout(const Duration(seconds: 8), onTimeout: () => []);
        if (kDebugMode) {
          print('✅ [WorkerAppState] Got ${cached.length} cached applications');
          for (var app in cached) {
            print(
                '   - App ID: ${app.id}, Status: ${app.status}, Job: ${app.job?.title ?? "N/A"}');
          }
        }

        if (cached.isNotEmpty) {
          if (kDebugMode) {
            print(
                '✅ [WorkerAppState] Setting cached applications to state (${cached.length} items)');
          }
          _workerApplications = cached;
          // Notify immediately to show cached data
          notifyListeners();
          if (kDebugMode) {
            print(
                '✅ [WorkerAppState] notifyListeners() called for cached data');
          }
        }

        // Refresh from network with timeout
        if (kDebugMode) {
          print('🔵 [WorkerAppState] Refreshing applications from network...');
        }
        await _workerRepo
            .refreshApplications(user.id)
            .timeout(const Duration(seconds: 10), onTimeout: () {
          if (kDebugMode) {
            print('⏱️ [WorkerAppState] Network refresh timed out after 10s');
          }
        });
        if (kDebugMode) {
          print('✅ [WorkerAppState] Network refresh completed');
        }

        final fresh = await _workerRepo.getApplicationsSWR(user.id).timeout(
            const Duration(seconds: 8),
            onTimeout: () => _workerApplications);
        if (kDebugMode) {
          print(
              '✅ [WorkerAppState] Got ${fresh.length} fresh applications after network refresh');
          for (var app in fresh) {
            print(
                '   - App ID: ${app.id}, Status: ${app.status}, Job: ${app.job?.title ?? "N/A"}');
          }
        }

        // Only update and notify if data changed
        if (fresh.length != _workerApplications.length ||
            (fresh.isNotEmpty &&
                _workerApplications.isNotEmpty &&
                fresh.first.id != _workerApplications.first.id)) {
          _workerApplications = fresh;
          _lastWorkerApplicationsRefresh = DateTime.now();
          notifyListeners();
          if (kDebugMode) {
            print(
                '✅ [WorkerAppState] Final notifyListeners() called - ${_workerApplications.length} apps in state');
          }
        } else {
          // Data is same, just update timestamp without notifying
          _lastWorkerApplicationsRefresh = DateTime.now();
          if (kDebugMode) {
            print('✅ [WorkerAppState] Data unchanged, updated timestamp only');
          }
        }
      } catch (error, stackTrace) {
        if (kDebugMode) {
          print(
              '❌ [WorkerAppState] Error refreshing worker applications: $error');
          print(stackTrace.toString());
        }
        debugPrint('❌ Error refreshing worker applications: $error');
        debugPrint(stackTrace.toString());
        // Don't fail silently - notify listeners to show cached data
        notifyListeners();
      } finally {
        _workerApplicationsRefreshFuture = null;
      }
    }

    _workerApplicationsRefreshFuture = run();
    return _workerApplicationsRefreshFuture!;
  }

  Future<void> loadWorkerJobs(String workerId) async {
    await refreshWorkerJobs(forceNetwork: true, ignoreThrottle: true);
  }

  Future<void> loadWorkerApplications(String workerId) async {
    await refreshWorkerApplications(forceNetwork: true, ignoreThrottle: true);
  }

  // ================== Worker Application Methods ==================
  Future<void> submitWorkerApplication({
    required String jobId,
    String? message,
  }) async {
    final user = _serviceLocator.currentUser;
    if (user?.type != UserType.worker) {
      throw Exception('Only workers can submit applications');
    }

    if (!canApplyToJob) {
      throw ApiWorkConnectException(
        402,
        'Free application limit reached. Upgrade to continue applying to jobs.',
      );
    }

    _setBusy(true);
    try {
      final application = await _serviceLocator.worker.submitJobApplication(
        workerId: user!.id,
        jobId: jobId,
        message: message,
      );

      _workerApplications.add(application);

      final isPremiumWorker =
          user.isPremium || (workerProfile?.isPremium ?? false);

      if (!isPremiumWorker) {
        final updatedFreeApplicationsUsed = user.freeApplicationsUsed + 1;
        _serviceLocator.updateCurrentUser(_serviceLocator.currentUser!.copyWith(
          freeApplicationsUsed: updatedFreeApplicationsUsed,
        ));

        if (_workerMetrics != null) {
          final metrics = _workerMetrics!;
          final remaining = _freeApplicationQuota - updatedFreeApplicationsUsed;
          final normalizedRemaining = remaining > 0 ? remaining : 0;
          _workerMetrics = WorkerDashboardMetrics(
            availableJobs: metrics.availableJobs,
            activeApplications: metrics.activeApplications,
            upcomingShifts: metrics.upcomingShifts,
            completedHours: metrics.completedHours,
            earningsThisWeek: metrics.earningsThisWeek,
            freeApplicationsRemaining: normalizedRemaining,
            isPremium: metrics.isPremium, userId: '',
          );
        }
      } else if (_workerMetrics != null) {
        final metrics = _workerMetrics!;
        _workerMetrics = WorkerDashboardMetrics(
          availableJobs: metrics.availableJobs,
          activeApplications: metrics.activeApplications,
          upcomingShifts: metrics.upcomingShifts,
          completedHours: metrics.completedHours,
          earningsThisWeek: metrics.earningsThisWeek,
          freeApplicationsRemaining: -1,
          isPremium: true, userId: '',
        );
      }

      final jobIndex = _workerJobs.indexWhere((job) => job.id == jobId);
      if (jobIndex != -1) {
        final updatedJob = _workerJobs[jobIndex].copyWith(
          hasApplied: true,
          applicantsCount: _workerJobs[jobIndex].applicantsCount + 1,
        );
        _workerJobs[jobIndex] = updatedJob;
      }

      notifyListeners();
    } catch (error) {
      print('Error submitting worker application: $error');
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> withdrawWorkerApplication({
    required String applicationId,
    String? message,
  }) async {
    _setBusy(true);
    try {
      final trimmedMessage = message?.trim();
      final application = await _serviceLocator.worker.withdrawApplication(
        applicationId: applicationId,
        message: (trimmedMessage != null && trimmedMessage.isNotEmpty)
            ? trimmedMessage
            : null,
      );

      final index =
          _workerApplications.indexWhere((app) => app.id == applicationId);
      if (index != -1) {
        _workerApplications[index] = application;
      } else {
        _workerApplications.add(application);
      }

      notifyListeners();
    } catch (error) {
      print('Error withdrawing worker application: $error');
    } finally {
      _setBusy(false);
    }
  }

  // ================== Worker Profile Methods ==================
  Future<void> updateWorkerProfile({
    String? firstName,
    String? lastName,
    String? phone,
    List<String>? skills,
    String? experience,
    String? bio,
    List<String>? languages,
    List<Map<String, dynamic>>? availability,
    bool? notificationsEnabled,
    bool? emailNotificationsEnabled,
    double? minimumPay,
    double? maxTravelDistance,
    bool? availableForFullTime,
    bool? availableForPartTime,
    bool? availableForTemporary,
    String? weekAvailability,
    bool? isVisible,
    bool? locationEnabled,
    bool? shareWorkHistory,
    double? preferredRadiusMiles,
    String? profilePictureUrl,
  }) async {
    if (_workerProfile == null) return;

    final workerId = _workerProfile!.id.isNotEmpty
        ? _workerProfile!.id
        : (_serviceLocator.currentUser?.id ?? '');

    if (workerId.isEmpty) {
      debugPrint('⚠️ Cannot update worker profile: missing workerId');
      return;
    }

    _setBusy(true);
    try {
      final updatedProfile = await _serviceLocator.worker.updateWorkerProfile(
        workerId: workerId,
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        bio: bio,
        skills: skills,
        experience: experience,
        languages: languages,
        availability: availability,
        notificationsEnabled: notificationsEnabled,
        emailNotificationsEnabled: emailNotificationsEnabled,
        minimumPay: minimumPay,
        maxTravelDistance: maxTravelDistance,
        profilePictureUrl: profilePictureUrl,
        availableForFullTime: availableForFullTime,
        availableForPartTime: availableForPartTime,
        availableForTemporary: availableForTemporary,
        weekAvailability: weekAvailability,
        isVisible: isVisible,
        locationEnabled: locationEnabled,
        shareWorkHistory: shareWorkHistory,
        preferredRadiusMiles: preferredRadiusMiles,
      );

      _workerProfile = updatedProfile;

      if (_serviceLocator.currentUser != null &&
          (firstName != null || lastName != null || phone != null)) {
        final updatedUser = _serviceLocator.currentUser!.copyWith(
          firstName: firstName ?? _serviceLocator.currentUser!.firstName,
          lastName: lastName ?? _serviceLocator.currentUser!.lastName,
          phone: phone ?? _serviceLocator.currentUser!.phone,
        );
        _serviceLocator.updateCurrentUser(updatedUser);
      }

      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Error updating worker profile: $error');
      debugPrint(stackTrace.toString());
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  // ================== Worker Attendance Methods ==================
  Future<void> refreshWorkerAttendance() async {
    if (_serviceLocator.currentUser?.type != UserType.worker) return;

    _setBusy(true);
    try {
      final workerId = _extractObjectId(_serviceLocator.currentUser?.id) ??
          (_serviceLocator.currentUser?.id ?? 'me');
      final records =
          await _serviceLocator.worker.fetchWorkerAttendance(workerId);
      _workerAttendance = records;
      notifyListeners();
    } catch (error) {
      print('Error refreshing worker attendance: $error');
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<AttendanceRecord> clockInWorkerAttendance(String recordId) async {
    _setBusy(true);
    try {
      final location = await LocationService.instance.getHighAccuracyLocation();
      if (location == null) {
        throw const LocationException(
          'Unable to determine your current location. Please enable location services and try again.',
        );
      }

      final updatedRecord = await _serviceLocator.worker.clockIn(
        recordId,
        location: location,
      );

      _upsertWorkerAttendanceRecord(updatedRecord);
      return updatedRecord;
    } on LocationException catch (error) {
      debugPrint('Location error while clocking in: ${error.message}');
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Error clocking in worker attendance: $error');
      debugPrint(stackTrace.toString());
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<AttendanceRecord> clockOutWorkerAttendance(
    String recordId, {
    required double hourlyRate,
  }) async {
    _setBusy(true);
    try {
      final location = await LocationService.instance.getHighAccuracyLocation();
      if (location == null) {
        throw const LocationException(
          'Unable to determine your current location. Please enable location services and try again.',
        );
      }

      final updatedRecord = await _serviceLocator.worker.clockOut(
        recordId,
        location: location,
        hourlyRate: hourlyRate,
      );

      _upsertWorkerAttendanceRecord(updatedRecord);
      return updatedRecord;
    } on LocationException catch (error) {
      debugPrint('Location error while clocking out: ${error.message}');
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Error clocking out worker attendance: $error');
      debugPrint(stackTrace.toString());
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  void _upsertWorkerAttendanceRecord(AttendanceRecord record) {
    final index = _workerAttendance.indexWhere((item) => item.id == record.id);
    if (index >= 0) {
      _workerAttendance[index] = record;
    } else {
      _workerAttendance = [..._workerAttendance, record];
    }
    notifyListeners();
  }

  // ================== Helper Methods ==================
  String? _extractObjectId(String? value) {
    if (value == null) return null;
    final match = RegExp(r'[0-9a-fA-F]{24}').firstMatch(value);
    return match?.group(0);
  }

  bool get canApplyToJob {
    final user = _serviceLocator.currentUser;
    if (user == null || user.type != UserType.worker) {
      return false;
    }

    if (user.isPremium || (workerProfile?.isPremium ?? false)) {
      return true;
    }

    return user.freeApplicationsUsed < _freeApplicationQuota;
  }

  int getRemainingApplications() {
    final user = _serviceLocator.currentUser;
    if (user == null || user.type != UserType.worker) {
      return 0;
    }

    if (user.isPremium || (workerProfile?.isPremium ?? false)) {
      return -1;
    }

    final remaining = _freeApplicationQuota - user.freeApplicationsUsed;
    return remaining > 0 ? remaining : 0;
  }

  static const int _freeApplicationQuota = 5;

  Future<void> loadWorkerEmploymentHistory({bool forceRefresh = false}) async {
    if (_isLoadingEmploymentHistory && !forceRefresh) return;

    final user = _serviceLocator.currentUser;
    if (user == null) return;

    _isLoadingEmploymentHistory = true;
    notifyListeners();
    try {
      _workerEmploymentHistory =
          await _serviceLocator.worker.fetchEmploymentHistory(user.id);
    } catch (error, stackTrace) {
      debugPrint('Error loading employment history: $error');
      debugPrint(stackTrace.toString());
    } finally {
      _isLoadingEmploymentHistory = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _setBusy(true);
    try {
      await _serviceLocator.auth.logout();
      _serviceLocator.updateCurrentUser(null);
      _resetState();
    } finally {
      _setBusy(false);
    }
  }

  bool _isBusy = false;
  void _setBusy(bool value) {
    if (_isBusy == value) return;
    _isBusy = value;
    notifyListeners();
  }

  void _resetState() {
    _workerProfile = null;
    _workerMetrics = null;
    _workerJobs = [];
    _workerApplications = [];
    _workerAttendance = [];
    _workerShifts = [];
    _swapRequests = [];
    _workerEmploymentHistory = [];
    _workerFeedback = [];
    notifyListeners();
  }

  // ================== Cache Methods ==================
  Future<void> _hydrateFromCache() async {
    final user = _serviceLocator.currentUser;
    if (user == null) return;

    try {
      final criticalFutures = await Future.wait([
        _workerRepo.getJobsSWR(user.id),
        _workerRepo.getApplicationsSWR(user.id),
      ]);

      _workerJobs = criticalFutures[0] as List<JobPosting>;
      _workerApplications = criticalFutures[1] as List<Application>;
      notifyListeners();

      unawaited(Future.wait([
        _workerRepo.getAttendanceSWR(user.id),
        _workerRepo.getProfileSWR(user.id),
        _workerRepo.getMetricsSWR(user.id),
      ]).then((remainingFutures) {
        _workerAttendance = remainingFutures[0] as List<AttendanceRecord>;
        _workerProfile = remainingFutures[1] as WorkerProfile?;
        _workerMetrics = remainingFutures[2] as WorkerDashboardMetrics?;
        notifyListeners();
      }));
    } catch (error) {
      if (kDebugMode) print('⚠️ Worker cache hydration error: $error');
    }
  }

  Future<void> _refreshInBackground() async {
    final user = _serviceLocator.currentUser;
    if (user == null) return;

    try {
      // Use throttling to avoid excessive API calls
      await Future.wait([
        refreshWorkerJobs(forceNetwork: false, ignoreThrottle: false),
        refreshWorkerApplications(forceNetwork: false, ignoreThrottle: false),
      ]);

      unawaited(Future.wait([
        _workerRepo.refreshAttendance(user.id),
        _workerRepo.refreshProfile(user.id),
        _workerRepo.refreshMetrics(user.id),
      ]).then((_) async {
        _workerAttendance = await _workerRepo.getAttendanceSWR(user.id);
        _workerProfile = await _workerRepo.getProfileSWR(user.id);
        _workerMetrics = await _workerRepo.getMetricsSWR(user.id);
        notifyListeners();
      }));
    } catch (e) {
      if (kDebugMode) print('❌ Worker background refresh failed: $e');
    }
  }
}
