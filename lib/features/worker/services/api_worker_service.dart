// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:talent/core/models/models.dart';
import 'package:talent/core/services/base/base_api_service.dart';
import 'package:talent/core/services/locator/service_locator.dart';
import 'package:talent/features/worker/services/worker_service.dart';

class ApiWorkerService implements WorkerService {
  final BaseApiService _api;

  ApiWorkerService(this._api);

  /// Business id automatically resolved from ServiceLocator
  String? get _businessId => ServiceLocator.instance.currentUserBusinessId;

  // ---------------------------------------------------------------------------
  // PROFILE
  // ---------------------------------------------------------------------------

  @override
  Future<WorkerProfile> fetchWorkerProfile(String workerId) async {
    final endpoint = workerId == 'me' ? '/workers/me' : '/workers/$workerId';

    final response = await _api.get(endpoint);
    final json = _api.decodeJson(response);

    return WorkerProfile.fromJson(_extractProfilePayload(json));
  }

  @override
  Future<WorkerProfile> updateWorkerProfile({
    required String workerId,
    String? firstName,
    String? lastName,
    String? bio,
    List<String>? skills,
    String? experience,
    List<String>? languages,
    String? phone,
    List<Map<String, dynamic>>? availability,
    bool? notificationsEnabled,
    bool? emailNotificationsEnabled,
    double? preferredRadiusMiles,
    double? minimumPay,
    double? maxTravelDistance,
    bool? availableForFullTime,
    bool? availableForPartTime,
    bool? availableForTemporary,
    String? weekAvailability,
    bool? isVisible,
    bool? locationEnabled,
    bool? shareWorkHistory,
    String? profilePictureUrl,
  }) async {
    final body = <String, dynamic>{
      if (firstName != null) 'firstName': firstName,
      if (lastName != null) 'lastName': lastName,
      if (bio != null) 'bio': bio,
      if (skills != null) 'skills': skills,
      if (experience != null) 'experience': experience,
      if (languages != null) 'languages': languages,
      if (phone != null) 'phone': phone,
      if (notificationsEnabled != null)
        'notificationsEnabled': notificationsEnabled,
      if (emailNotificationsEnabled != null)
        'emailNotificationsEnabled': emailNotificationsEnabled,
      if (preferredRadiusMiles != null)
        'preferredRadiusMiles': preferredRadiusMiles,
      if (minimumPay != null) 'minimumPay': minimumPay,
      if (maxTravelDistance != null) 'maxTravelDistance': maxTravelDistance,
      if (availableForFullTime != null)
        'availableForFullTime': availableForFullTime,
      if (availableForPartTime != null)
        'availableForPartTime': availableForPartTime,
      if (availableForTemporary != null)
        'availableForTemporary': availableForTemporary,
      if (weekAvailability != null) 'weekAvailability': weekAvailability,
      if (isVisible != null) 'isVisible': isVisible,
      if (locationEnabled != null) 'locationEnabled': locationEnabled,
      if (shareWorkHistory != null) 'shareWorkHistory': shareWorkHistory,
      if (profilePictureUrl != null) 'profilePictureUrl': profilePictureUrl,
    };

    final response = await _api.client.patch(
      _api.resolve('/workers/me'),
      headers: _api.headers(),
      body: jsonEncode(body),
    );

    final json = _api.decodeJson(response);
    return WorkerProfile.fromJson(_extractProfilePayload(json));
  }

  // ---------------------------------------------------------------------------
  // JOBS
  // ---------------------------------------------------------------------------

  @override
  Future<List<JobPosting>> fetchWorkerJobs(
    String workerId, {
    String status = 'active',
    bool fallbackToAll = true,
  }) async {
    final query = status == 'all' ? null : <String, dynamic>{'status': status};

    try {
      final response = await _api.get(
        _api.resolveWithQuery('/jobs/worker', query: query),
      );

      final json = _api.decodeJson(response);
      final list = _safeList(json['data']);

      return list.map(_parseJobPosting).toList();
    } on ApiWorkConnectException catch (e) {
      if (fallbackToAll && status != 'all') {
        return fetchWorkerJobs(workerId, status: 'all');
      }
      if (e.statusCode == 401 || e.statusCode == 404) {
        return const [];
      }
      rethrow;
    }
  }

  @override
  Future<JobPosting?> fetchJobById(String jobId) async {
    try {
      final response = await _api.get('/jobs/$jobId');
      final json = _api.decodeJson(response);
      return _parseJobPosting(json['data'] ?? json);
    } on ApiWorkConnectException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // APPLICATIONS
  // ---------------------------------------------------------------------------

  @override
  Future<Application> submitJobApplication({
    required String workerId,
    required String jobId,
    String? message,
  }) async {
    final response = await _api.post(
      '/jobs/$jobId/applications',
      body: {
        'jobId': jobId,
        if (message != null && message.trim().isNotEmpty)
          'message': message.trim(),
      },
    );

    return _parseApplicationResponse(response);
  }

  @override
  Future<Application> withdrawApplication({
    required String applicationId,
    String? message,
  }) async {
    final response = await _api.client.patch(
      _api.resolve('/applications/me/$applicationId'),
      headers: _api.headers(),
      body: jsonEncode({
        'status': 'withdrawn',
        if (message != null) 'message': message,
      }),
    );

    return _parseApplicationResponse(response);
  }

  @override
  Future<List<Application>> fetchWorkerApplications(String workerId) async {
    final response = await _api.get('/applications/me');
    final list = _api.decodeJsonList(response);
    return list.map(_parseApplication).toList();
  }

  // ---------------------------------------------------------------------------
  // ATTENDANCE
  // ---------------------------------------------------------------------------

  @override
  Future<List<AttendanceRecord>> fetchWorkerAttendance(String workerId) async {
    final response = await _api.get('/attendance');
    final list = _api.decodeJsonList(response);
    return list.map(_parseAttendanceRecord).toList();
  }

  @override
  Future<AttendanceRecord> clockIn(
    String recordId, {
    required Location location,
  }) async {
    final response = await _api.post(
      '/attendance/$recordId/clock-in',
      body: _buildLocationPayload(location),
    );

    final json = _api.decodeJson(response);
    return _parseAttendanceRecord(json['data'] ?? json);
  }

  @override
  Future<AttendanceRecord> clockOut(
    String recordId, {
    required Location location,
    double? hourlyRate,
  }) async {
    final payload = _buildLocationPayload(location);
    if (hourlyRate != null) payload['hourlyRate'] = hourlyRate;

    final response = await _api.post(
      '/attendance/$recordId/clock-out',
      body: payload,
    );

    final json = _api.decodeJson(response);
    return _parseAttendanceRecord(json['data'] ?? json);
  }

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _extractProfilePayload(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      final profileData = data['profile'] ?? data['worker'] ?? data;
      if (profileData is! Map<String, dynamic>) {
        throw ApiWorkConnectException(
          500,
          'Unexpected worker profile response',
        );
      }
      return Map<String, dynamic>.from(profileData);
    }
    throw ApiWorkConnectException(
      500,
      'Unexpected worker profile response',
    );
  }

  List<dynamic> _safeList(dynamic v) => v is List ? v : const [];

  Map<String, dynamic> _safeMap(dynamic v) =>
      v is Map<String, dynamic> ? v : <String, dynamic>{};

  Application _parseApplication(dynamic v) => Application.fromJson(_safeMap(v));

  Application _parseApplicationResponse(http.Response response) {
    final json = _api.decodeJson(response);
    return Application.fromJson(_safeMap(json['data'] ?? json));
  }

  AttendanceRecord _parseAttendanceRecord(dynamic v) =>
      AttendanceRecord.fromJson(_safeMap(v));

  JobPosting _parseJobPosting(dynamic v) => JobPosting.fromJson(_safeMap(v));

  Map<String, dynamic> _buildLocationPayload(Location l) => {
        'latitude': l.latitude,
        'longitude': l.longitude,
        if (l.accuracy != null) 'accuracy': l.accuracy,
        if (l.timestamp != null) 'timestamp': l.timestamp!.toIso8601String(),
      };

  // Stub implementations for missing abstract methods
  @override
  Future<List<EmploymentRecord>> fetchEmploymentHistory(String workerId) async {
    return [];
  }

  @override
  Future<List<SwapRequest>> fetchSwapRequests(String workerId) async {
    return [];
  }

  @override
  Future<AttendanceSchedule> fetchWorkerAttendanceSchedule({
    required String workerId,
    String status = 'all',
    DateTime? from,
    DateTime? to,
    String? jobId,
    String? businessId,
  }) async {
    return AttendanceSchedule(
      workerId: workerId,
      statusFilter: status,
      totalRecords: 0,
      totalHours: 0.0,
      totalEarnings: 0.0,
      days: const [],
    );
  }

  @override
  Future<WorkerDashboardMetrics> fetchWorkerDashboardMetrics(
      String workerId) async {
    return const WorkerDashboardMetrics(
      availableJobs: 0,
      activeApplications: 0,
      upcomingShifts: 0,
      completedHours: 0.0,
      earningsThisWeek: 0.0,
      freeApplicationsRemaining: 0,
      isPremium: false,
      userId: '',
    );
  }

  @override
  Future<List<EmployerFeedback>> fetchWorkerFeedback(String workerId) async {
    return [];
  }

  @override
  Future<List<Shift>> fetchWorkerShifts(String workerId) async {
    return [];
  }

  @override
  Future<SwapRequest> requestSwap({
    required String shiftId,
    required String toWorkerId,
    String? message,
  }) async {
    throw UnimplementedError('requestSwap');
  }

  @override
  Future<SwapRequest> respondSwap({
    required String swapId,
    required String status,
    String? message,
  }) async {
    throw UnimplementedError('respondSwap');
  }

  @override
  Future<EmployerFeedback> submitEmployerFeedback({
    required String workerId,
    required String employerId,
    required int rating,
    String? comment,
    String? jobId,
  }) async {
    throw UnimplementedError('submitEmployerFeedback');
  }

  @override
  Future<AttendanceRecord> updateAttendance(
    String recordId,
    Map<String, dynamic> body,
  ) async {
    throw UnimplementedError('updateAttendance');
  }
}
