// ignore_for_file: avoid_print, prefer_single_quotes, unused_local_variable, unnecessary_cast

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:talent/core/models/application.dart' as employer_application;
import 'package:talent/core/models/models.dart' hide Application;
import 'package:talent/core/services/base/base_api_service.dart';
import 'package:talent/core/services/business_access_context.dart';
import 'package:talent/core/services/image_optimization_service.dart';
import 'package:talent/core/services/locator/service_locator.dart';
import 'package:talent/features/employer/employee/employer_repository.dart';

typedef EmployerApplication = employer_application.Application;

class EmployerAppState extends ChangeNotifier {
  EmployerAppState(this._serviceLocator) {
    _init();
  }

  final ServiceLocator _serviceLocator;
  ServiceLocator get service => _serviceLocator;
  User? get currentUser => _serviceLocator.currentUser;
  late EmployerRepository _employerRepo;

  // Employer state
  EmployerProfile? _employerProfile;
  EmployerDashboardMetrics? _employerMetrics;
  List<JobPosting> _employerJobs = [];
  List<BusinessLocation> _businesses = [];
  final List<TeamMember> _teamMembers = [];
  BudgetOverview? _budgetOverview;
  final List<AttendanceRecord> _employerAttendance = [];
  List<EmployerApplication> _employerApplications = [];
  String? _employerApplicationsError;
  TeamMember? _currentUserTeamMember;
  bool _isLoadingCurrentUserTeamMember = false;
  String? _dashboardError;
  bool _hasLoadedDashboard = false;

  // Application management
  final List<EmployerApplication> _selectedJobApplications = [];
  Map<ApplicationStatus, List<EmployerApplication>>? _statusFilterCache;

  // Payment and feedback
  List<JobPaymentRecord> _jobPayments = [];
  bool _isLoadingJobPayments = false;
  List<EmployerFeedback> _employerFeedback = [];
  bool _isLoadingEmployerFeedback = false;

  // Attendance management state
  DateTime _attendanceSelectedDate = DateTime.now();
  String _attendanceStatusFilter = 'all';
  AttendanceDashboard? _attendanceDashboard;
  AttendanceDashboardSummary? _attendanceSummary;
  bool _isAttendanceBusy = false;
  final Map<String, AttendanceSchedule> _workerAttendanceSchedules = {};
  final Map<String, bool> _workerScheduleLoading = {};

  // ================== Getters ==================
  EmployerProfile? get employerProfile => _employerProfile;
  EmployerDashboardMetrics? get employerMetrics => _employerMetrics;
  List<JobPosting> get employerJobs => _employerJobs;
  List<BusinessLocation> get businesses => _businesses;
  List<TeamMember> get teamMembers => _teamMembers;
  BudgetOverview? get budgetOverview => _budgetOverview;
  List<AttendanceRecord> get employerAttendance => _employerAttendance;
  List<EmployerApplication> get employerApplications => _employerApplications;
  String? get employerApplicationsError => _employerApplicationsError;
  List<EmployerApplication> get selectedJobApplications =>
      _selectedJobApplications;
  TeamMember? get currentUserTeamMember => _currentUserTeamMember;
  bool get isLoadingCurrentUserTeamMember => _isLoadingCurrentUserTeamMember;
  List<JobPaymentRecord> get jobPayments => List.unmodifiable(_jobPayments);
  bool get isLoadingJobPayments => _isLoadingJobPayments;
  List<EmployerFeedback> get employerFeedback =>
      List.unmodifiable(_employerFeedback);
  bool get isLoadingEmployerFeedback => _isLoadingEmployerFeedback;
  String? get dashboardError => _dashboardError;
  bool get hasLoadedDashboard => _hasLoadedDashboard;

  Future<void> loadJobPaymentHistory({bool forceRefresh = false}) async {
    if (_isLoadingJobPayments && !forceRefresh) return;
    _isLoadingJobPayments = true;
    notifyListeners();
    try {
      _jobPayments = await _serviceLocator.employer.fetchJobPaymentHistory();
    } catch (error, stackTrace) {
      debugPrint('Error loading job payments: $error');
      debugPrint(stackTrace.toString());
    } finally {
      _isLoadingJobPayments = false;
      notifyListeners();
    }
  }

  Future<void> loadEmployerFeedback({bool forceRefresh = false}) async {
    if (_isLoadingEmployerFeedback && !forceRefresh) return;
    _isLoadingEmployerFeedback = true;
    notifyListeners();
    try {
      _employerFeedback =
          await _serviceLocator.employer.fetchEmployerFeedback();
    } on ApiWorkConnectException catch (error, stackTrace) {
      if (error.statusCode == 404) {
        debugPrint(
            'Employer feedback endpoint is not available (404). Returning empty feedback list.');
        _employerFeedback = const [];
      } else {
        debugPrint('Error loading employer feedback: $error');
        debugPrint(stackTrace.toString());
        rethrow;
      }
    } catch (error, stackTrace) {
      debugPrint('Error loading employer feedback: $error');
      debugPrint(stackTrace.toString());
      rethrow;
    } finally {
      _isLoadingEmployerFeedback = false;
      notifyListeners();
    }
  }

  bool get isBusy => _isBusy;

  // Attendance management getters
  DateTime get attendanceSelectedDate => _attendanceSelectedDate;
  String get attendanceStatusFilter => _attendanceStatusFilter;
  AttendanceDashboard? get attendanceDashboard => _attendanceDashboard;
  AttendanceDashboardSummary? get attendanceSummary => _attendanceSummary;
  bool get isAttendanceBusy => _isAttendanceBusy;
  Map<String, AttendanceSchedule> get workerAttendanceSchedules =>
      _workerAttendanceSchedules;

  // ================== Initialization ==================
  Future<void> _init() async {
    _employerRepo = EmployerRepository(serviceLocator: _serviceLocator);
  }

  Future<void> loadDashboard({bool force = false}) async {
    await fastInit();
  }

  // ================== Business Methods ==================
  Future<void> addBusiness({
    required String name,
    required String description,
    required String address,
    required String city,
    required String state,
    required String postalCode,
    required String phone,
    String? email,
    String? website,
    String? logoUrl,
    double? latitude,
    double? longitude,
    String? placeId,
    String? formattedAddress,
    double? allowedRadius,
    String? locationName,
    String? locationNotes,
  }) async {
    _setBusy(true);
    try {
      final normalizedLogoUrl =
          (logoUrl == null || logoUrl.trim().isEmpty) ? null : logoUrl.trim();
      final optimizedLogoUrl =
          ImageOptimizationService.optimizeDataUrl(normalizedLogoUrl);

      final business = await _serviceLocator.business.createBusiness(
        name: name,
        description: description,
        street: address,
        city: city,
        state: state,
        postalCode: postalCode,
        phone: phone,
        logoUrl: optimizedLogoUrl,
        latitude: latitude,
        longitude: longitude,
        placeId: placeId,
        formattedAddress: formattedAddress,
        allowedRadius: allowedRadius,
        locationName: locationName,
        locationNotes: locationNotes,
      );

      _businesses = [..._businesses, business];
      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> updateBusiness(
    String businessId, {
    String? name,
    String? description,
    String? address,
    String? city,
    String? state,
    String? postalCode,
    String? phone,
    bool? isActive,
    String? logoUrl,
    double? allowedRadius,
  }) async {
    _setBusy(true);
    try {
      final normalizedLogoUrl =
          (logoUrl == null || logoUrl.trim().isEmpty) ? null : logoUrl.trim();
      final optimizedLogoUrl =
          ImageOptimizationService.optimizeDataUrl(normalizedLogoUrl);

      await _serviceLocator.business.updateBusiness(
        businessId,
        name: name,
        description: description,
        street: address,
        city: city,
        state: state,
        postalCode: postalCode,
        phone: phone,
        isActive: isActive,
        logoUrl: optimizedLogoUrl,
        allowedRadius: allowedRadius,
      );

      final index = _businesses.indexWhere((b) => b.id == businessId);
      if (index != -1) {
        final current = _businesses[index];
        final updated = BusinessLocation(
          id: current.id,
          name: name ?? current.name,
          description: description ?? current.description,
          address: address ?? current.address,
          city: city ?? current.city,
          state: state ?? current.state,
          postalCode: postalCode ?? current.postalCode,
          phone: phone ?? current.phone,
          isActive: isActive ?? current.isActive,
          logoUrl: optimizedLogoUrl ?? current.logoUrl,
          type: current.type,
          jobCount: current.jobCount,
          hireCount: current.hireCount,
          latitude: current.latitude,
          longitude: current.longitude,
          allowedRadius: allowedRadius ?? current.allowedRadius,
          timezone: current.timezone,
          notes: current.notes,
        );
        _businesses[index] = updated;
      }

      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> deleteBusiness(String businessId) async {
    await _serviceLocator.business.deleteBusiness(businessId);
    _businesses.removeWhere((b) => b.id == businessId);
    notifyListeners();
  }

  // ================== Job Methods ==================

  Future<JobPosting> createEmployerJob({
    required String title,
    required String description,
    required double hourlyRate,
    required BusinessLocation business,
    required DateTime start,
    required DateTime end,
    List<String>? tags,
    String? urgency,
    bool? verificationRequired,
    bool? hasOvertime,
    double? overtimeRate,
    String? recurrence,
    List<String>? workDays,
  }) async {
    final jobData = {
      'title': title,
      'description': description,
      'hourlyRate': hourlyRate,
      'businessId': business.id,
      'startDate': start.toIso8601String(),
      'endDate': end.toIso8601String(),
      'location': {
        'line1': business.address,
        'address': business.address,
        'city': business.city,
        'country': 'India',
        'formattedAddress': business.address +
            (business.city.isNotEmpty ? ', ${business.city}' : '') +
            (business.state.isNotEmpty ? ', ${business.state}' : ''),
      },
      if (tags != null) 'tags': tags,
      if (urgency != null) 'urgency': urgency,
      if (verificationRequired != null)
        'verificationRequired': verificationRequired,
      'overtime': {
        'allowed': hasOvertime ?? false,
        if (overtimeRate != null && overtimeRate > 0)
          'rateMultiplier': overtimeRate,
      },
      'schedule': {
        'recurrence': recurrence ?? 'one-time',
        if (workDays != null) 'workDays': workDays,
      },
    };

    return createJobFromData(jobData);
  }

  Future<JobPosting> createJobFromData(Map<String, dynamic> jobData) async {
    _setBusy(true);
    try {
      final String title = jobData['title'] as String;
      final String description = jobData['description'] as String;
      final double hourlyRate = (jobData['hourlyRate'] as num).toDouble();
      final String businessId = jobData['businessId'] as String;
      final DateTime start = DateTime.parse(jobData['startDate'] as String);
      final DateTime end = DateTime.parse(jobData['endDate'] as String);
      final Map<String, dynamic> location =
          jobData['location'] as Map<String, dynamic>;

      // Call actual job creation API
      final body = <String, dynamic>{
        'title': title,
        'description': description,
        'hourlyRate': hourlyRate,
        'businessId': businessId,
        'startDate': start.toIso8601String(),
        'endDate': end.toIso8601String(),
        'location': location,
        if (jobData['tags'] != null) 'tags': jobData['tags'],
        if (jobData['urgency'] != null) 'urgency': jobData['urgency'],
        if (jobData['verificationRequired'] != null)
          'verificationRequired': jobData['verificationRequired'],
        if (jobData['overtime'] != null) 'overtime': jobData['overtime'],
        if (jobData['schedule'] != null) 'schedule': jobData['schedule'],
      };

      final uri = _apiUri('/jobs');
      final response = await http.post(
        uri,
        headers: _authHeaders,
        body: json.encode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final jobData = decoded['data'] ?? decoded;
        return JobPosting.fromJson(
            Map<String, dynamic>.from(jobData as Map<dynamic, dynamic>));
      } else {
        throw Exception('Failed to create job: ${response.statusCode}');
      }
    } catch (error) {
      debugPrint('❌ EmployerAppState ERROR: Failed to create job - $error');
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> updateJobStatus({
    required String jobId,
    required JobStatus status,
  }) async {
    _setBusy(true);
    try {
      final uri = _apiUri('/jobs/$jobId/status');
      final body = {'status': status.name};

      final response = await http.patch(
        uri,
        headers: _authHeaders,
        body: json.encode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final index = _employerJobs.indexWhere((job) => job.id == jobId);
        if (index >= 0) {
          // Update local state with the new status
          final updated = _employerJobs[index].copyWith(status: status);
          _employerJobs[index] = updated;
          notifyListeners();
        }
      } else {
        throw Exception('Failed to update job status: ${response.statusCode}');
      }
    } catch (error) {
      print('❌ Error updating job status: $error');
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> publishJob(String jobId) async {
    if (_isBusy) return;
    _setBusy(true);
    notifyListeners();

    try {
      final updatedJob = await _employerRepo.publishJob(jobId);
      final index = _employerJobs.indexWhere((job) => job.id == jobId);
      if (index >= 0) {
        _employerJobs[index] = updatedJob;
        notifyListeners();
      }
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  // ================== Application Methods ==================
  Future<void> refreshEmployerApplications({
    ApplicationStatus? status,
    String? businessId,
  }) async {
    final user = _serviceLocator.currentUser;
    if (user == null) return;

    final resolvedBusinessId = businessId?.trim().isNotEmpty == true
        ? businessId!.trim()
        : _serviceLocator.currentUserBusinessId ??
            (_businesses.isNotEmpty ? _businesses.first.id : null);

    List<EmployerApplication> applyFilters(List<EmployerApplication> source) {
      Iterable<EmployerApplication> filtered = source;

      if (resolvedBusinessId != null && resolvedBusinessId.isNotEmpty) {
        filtered =
            filtered.where((app) => app.businessId == resolvedBusinessId);
      }

      if (status != null) {
        filtered = filtered.where((app) => app.status == status);
      }

      if (status == ApplicationStatus.pending || status == null) {
        final result = filtered.toList(growable: false);
        final pending = result
            .where((app) => app.status == ApplicationStatus.pending)
            .take(1)
            .toList();
        final nonPending = result
            .where((app) => app.status != ApplicationStatus.pending)
            .toList();
        return [...pending, ...nonPending];
      }

      return filtered.toList(growable: false);
    }

    try {
      final applications = await _employerRepo.getApplicationsSWR(user.id);

      _employerApplications = applyFilters(
        (applications as List).whereType<EmployerApplication>().toList(),
      );
      _employerApplicationsError = null;
      _clearStatusFilterCache();
      notifyListeners();
    } catch (error) {
      debugPrint('❌ EmployerAppState: failed to refresh applications: $error');

      String message =
          'We could not load applications right now. Please try again shortly.';

      if (error is TimeoutException) {
        message =
            'Our servers are taking longer than usual. Still loading applications…';
      } else if (error is SocketException) {
        message =
            'You appear to be offline. Check your connection and try again.';
      }

      _employerApplicationsError = message;
      notifyListeners();
    }
  }

  Future<void> updateEmployerApplicationStatus({
    required String applicationId,
    required ApplicationStatus status,
    String? note,
  }) async {
    _setBusy(true);
    try {
      final uri = _apiUri('/applications/$applicationId');

      final body = {
        'status': status.name,
        if (note != null) 'message': note,
      };

      final response = await http.patch(
        uri,
        headers: _authHeaders,
        body: json.encode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final index =
            _employerApplications.indexWhere((app) => app.id == applicationId);
        if (index != -1) {
          final application = _employerApplications[index];
          _employerApplications[index] = application.copyWith(
            status: status,
            note: note ?? application.note,
          );
        }

        notifyListeners();
      } else {
        throw Exception(
            'Failed to update application status: ${response.statusCode}');
      }
    } catch (error) {
      print('❌ Error updating application status: $error');
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> hireEmployerApplication(String applicationId,
      {DateTime? startDate}) async {
    _setBusy(true);
    try {
      final uri = _apiUri('/applications/$applicationId');

      final requestBody = <String, dynamic>{'status': 'hired'};
      if (startDate != null) {
        requestBody['startDate'] = startDate.toIso8601String();
      }

      final response = await http.patch(
        uri,
        headers: _authHeaders,
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final index =
            _employerApplications.indexWhere((app) => app.id == applicationId);
        if (index != -1) {
          final application = _employerApplications[index];
          _employerApplications[index] =
              application.copyWith(status: ApplicationStatus.hired);
        }

        notifyListeners();
      } else {
        throw Exception('Failed to hire application: ${response.statusCode}');
      }
    } catch (error) {
      print('❌ Error hiring application: $error');
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  // ================== Application Filtering & Queries ==================
  List<EmployerApplication> getApplicationsByStatus(ApplicationStatus? status) {
    if (status == null) return _employerApplications;

    _statusFilterCache ??= <ApplicationStatus, List<EmployerApplication>>{};
    return _statusFilterCache!.putIfAbsent(
      status,
      () => _employerApplications.where((app) => app.status == status).toList(),
    );
  }

  List<EmployerApplication> getApplicationsByStatuses(
      List<ApplicationStatus> statuses) {
    if (statuses.isEmpty) return _employerApplications;
    return _employerApplications
        .where((app) => statuses.contains(app.status))
        .toList();
  }

  List<EmployerApplication> get activeApplications =>
      getApplicationsByStatuses([
        ApplicationStatus.pending,
      ]);

  List<EmployerApplication> get completedApplications =>
      getApplicationsByStatuses([
        ApplicationStatus.hired,
      ]);

  List<EmployerApplication> get terminatedApplications =>
      getApplicationsByStatuses([
        ApplicationStatus.rejected,
      ]);

  List<EmployerApplication> getApplicationsForJob(String jobId) {
    return _employerApplications.where((app) => app.jobId == jobId).toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
  }

  void _clearStatusFilterCache() {
    _statusFilterCache?.clear();
    _statusFilterCache = null;
  }

  // ================== Team Management ==================
  Future<void> loadCurrentUserTeamMemberInfo(
      {bool forceRefresh = false}) async {
    final user = _serviceLocator.currentUser;
    if (user == null) {
      _currentUserTeamMember = null;
      notifyListeners();
      return;
    }

    final selectedId = user.selectedBusinessId;
    final fallbackBusinessId =
        _businesses.isNotEmpty ? _businesses.first.id : null;
    final businessId = (selectedId != null && selectedId.isNotEmpty)
        ? selectedId
        : fallbackBusinessId;

    if (businessId == null || businessId.isEmpty) {
      return;
    }

    if (_isLoadingCurrentUserTeamMember) {
      return;
    }

    _isLoadingCurrentUserTeamMember = true;
    notifyListeners();

    try {
      // Simplified team member loading
      _currentUserTeamMember = null;
    } catch (error) {
      print('EmployerAppState: Error loading team member info: $error');
    } finally {
      _isLoadingCurrentUserTeamMember = false;
      notifyListeners();
    }
  }

  // ================== Attendance Methods ==================
  Future<void> loadAttendanceDashboard({
    DateTime? date,
    String? status,
  }) async {
    _isAttendanceBusy = true;
    notifyListeners();

    final targetDate = date ?? _attendanceSelectedDate;
    final targetFilter = (status ?? _attendanceStatusFilter).toLowerCase();

    try {
      _attendanceSelectedDate = targetDate;
      _attendanceStatusFilter = targetFilter;

      await _hydrateAttendanceData(
        date: targetDate,
        status: targetFilter,
      );
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Error loading attendance dashboard: $error');
      debugPrint(stackTrace.toString());
      rethrow;
    } finally {
      _isAttendanceBusy = false;
      notifyListeners();
    }
  }

  Future<void> markEmployerAttendanceComplete(String recordId) async {
    _setBusy(true);
    try {
      final updated =
          await _serviceLocator.employer.markAttendanceComplete(recordId);
      _upsertAttendanceRecord(updated);
      await _refreshWorkerScheduleIfCached(updated.workerId);
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Error marking attendance complete: $error');
      debugPrint(stackTrace.toString());
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> createJobAttendance({
    required String jobId,
    required String workerId,
    required DateTime scheduledStart,
    required DateTime scheduledEnd,
    double? hourlyRate,
  }) async {
    _setBusy(true);
    try {
      final token = _serviceLocator.authToken;
      if (token == null || token.isEmpty) {
        throw Exception('Not authenticated');
      }

      await _serviceLocator.attendance.scheduleAttendance(
        authToken: token,
        workerId: workerId,
        jobId: jobId,
        scheduledStart: scheduledStart,
        scheduledEnd: scheduledEnd,
        hourlyRate: hourlyRate,
      );

      await _refreshEmployerAttendance();
    } catch (error, stackTrace) {
      debugPrint('Error creating job attendance: $error');
      debugPrint(stackTrace.toString());
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<WorkerProfile?> fetchWorkerProfileSnapshot(String workerId) async {
    final normalized = _extractObjectId(workerId) ?? workerId;
    if (normalized.isEmpty) return null;

    try {
      return await _serviceLocator.worker.fetchWorkerProfile(normalized);
    } catch (error, stackTrace) {
      debugPrint('Error fetching worker profile snapshot: $error');
      debugPrint(stackTrace.toString());
      return null;
    }
  }

  BusinessAccessInfo? ownershipAccessInfo(String? businessId) {
    final normalized = businessId?.trim();
    if (normalized == null || normalized.isEmpty) return null;

    final user = _serviceLocator.currentUser;
    if (user == null) return null;

    final isOwned = user.ownedBusinesses.any(
      (association) => association.businessId == normalized,
    );
    if (isOwned) {
      return BusinessAccessInfo(
        ownerName: 'Owner',
        ownerEmail: user.email,
        businessName: _businesses
            .firstWhere(
              (business) => business.id == normalized,
              orElse: () => BusinessLocation(
                  id: normalized,
                  name: '',
                  address: '',
                  city: '',
                  state: '',
                  postalCode: ''),
            )
            .name,
      );
    }

    final teamAssociation = user.teamBusinesses.firstWhere(
      (association) => association.businessId == normalized,
      orElse: () => const BusinessAssociation(
        businessId: '',
        businessName: '',
      ),
    );

    if (teamAssociation.businessId.isEmpty) {
      return null;
    }

    final ownerEmail = teamAssociation.ownerEmail ??
        teamAssociation.grantedByEmail ??
        'Business Owner';

    return BusinessAccessInfo(
      ownerName: ownerEmail,
      ownerEmail: ownerEmail,
      businessName: teamAssociation.businessName,
    );
  }

  Future<void> updateEmployerAttendanceHours({
    required String attendanceId,
    required double totalHours,
    double? hourlyRate,
  }) async {
    _setBusy(true);
    try {
      final updated = await _serviceLocator.employer.updateAttendanceHours(
        attendanceId: attendanceId,
        totalHours: totalHours,
        hourlyRate: hourlyRate,
      );
      _upsertAttendanceRecord(updated);
      await _refreshWorkerScheduleIfCached(updated.workerId);
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Error updating attendance hours: $error');
      debugPrint(stackTrace.toString());
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> selectJob(String jobId) async {
    _setBusy(true);
    try {
      _selectedJobApplications.clear();
      final user = _serviceLocator.currentUser;
      if (user == null) return;

      final applications = await _employerRepo.getApplicationsSWR(user.id);
      _selectedJobApplications.addAll(
        (applications as List)
            .whereType<EmployerApplication>()
            .where((app) => app.jobId == jobId),
      );
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Error selecting job $jobId: $error');
      debugPrint(stackTrace.toString());
    } finally {
      _setBusy(false);
    }
  }

  BusinessAccessInfo? jobAccessInfo(JobPosting job) {
    final userEmail = _serviceLocator.currentUser?.email.trim();
    if (userEmail == null || userEmail.isEmpty) {
      return null;
    }

    final ownerEmail = (job.employerEmail ?? job.createdByEmail)?.trim();
    if (ownerEmail == null || ownerEmail.isEmpty) {
      return null;
    }

    if (ownerEmail.toLowerCase() == userEmail.toLowerCase()) {
      return null;
    }

    final ownerName = (job.employerName?.trim().isNotEmpty ?? false)
        ? job.employerName!.trim()
        : (job.createdByName?.trim().isNotEmpty ?? false)
            ? job.createdByName!.trim()
            : 'Business Owner';

    final businessName = job.businessName.isNotEmpty ? job.businessName : null;

    return BusinessAccessInfo(
      ownerName: ownerName,
      ownerEmail: ownerEmail,
      businessName: businessName,
    );
  }

  // ================== Helper Methods ==================
  Uri _apiUri(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('${_serviceLocator.apiUrl}$normalizedPath');
  }

  Map<String, String> get _authHeaders {
    return {
      'Content-Type': 'application/json',
      if (_serviceLocator.authToken != null)
        'Authorization': 'Bearer ${_serviceLocator.authToken}',
    };
  }

  bool isWorkerScheduleLoading(String workerId) {
    final key = _extractObjectId(workerId) ?? workerId;
    return _workerScheduleLoading[key] ?? false;
  }

  Future<void> loadWorkerAttendanceSchedule({
    required String workerId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final normalizedWorkerId = _extractObjectId(workerId) ?? workerId;
    if (normalizedWorkerId.isEmpty) return;

    _workerScheduleLoading[normalizedWorkerId] = true;
    notifyListeners();

    try {
      final token = _serviceLocator.authToken;
      if (token == null || token.isEmpty) {
        throw Exception('Authentication required to load worker schedule');
      }

      final response =
          await _serviceLocator.attendance.getWorkerEmploymentTimeline(
        authToken: token,
        workerId: normalizedWorkerId,
        startDate: startDate,
        endDate: endDate,
      );

      final data = response['data'] as Map<String, dynamic>? ??
          response.cast<String, dynamic>();

      final schedule = _buildAttendanceScheduleFromTimeline(
        data,
        normalizedWorkerId,
        status ?? 'all',
      );

      _workerAttendanceSchedules[normalizedWorkerId] = schedule;
    } catch (error, stackTrace) {
      debugPrint('Error loading worker schedule for $workerId: $error');
      debugPrint(stackTrace.toString());
    } finally {
      _workerScheduleLoading[normalizedWorkerId] = false;
      notifyListeners();
    }
  }

  Future<void> _refreshWorkerScheduleIfCached(String workerId) async {
    final cacheKey = _extractObjectId(workerId) ?? workerId;
    final cached = _workerAttendanceSchedules[cacheKey];
    if (cached == null) return;
    unawaited(loadWorkerAttendanceSchedule(
        workerId: cacheKey, status: cached.statusFilter));
  }

  AttendanceSchedule _buildAttendanceScheduleFromTimeline(
    Map<String, dynamic> data,
    String workerId,
    String statusFilter,
  ) {
    final workerInfo = data['worker'] as Map<String, dynamic>? ??
        data['workerInfo'] as Map<String, dynamic>? ??
        const <String, dynamic>{};

    final rawRecords = (data['attendanceRecords'] as List?) ??
        (data['records'] as List?) ??
        const <dynamic>[];

    final normalizedFilter = statusFilter.toLowerCase();

    final records = rawRecords
        .whereType<Map<String, dynamic>>()
        .map(AttendanceRecord.fromJson)
        .where((record) =>
            normalizedFilter == 'all' ||
            record.status.name.toLowerCase() == normalizedFilter)
        .toList();

    final grouped = <DateTime, List<AttendanceRecord>>{};
    for (final record in records) {
      final day = DateTime(
        record.scheduledStart.year,
        record.scheduledStart.month,
        record.scheduledStart.day,
      );
      grouped.putIfAbsent(day, () => <AttendanceRecord>[]).add(record);
    }

    final days = grouped.entries.map((entry) {
      final totalHours =
          entry.value.fold<double>(0, (sum, record) => sum + record.totalHours);
      final totalEarnings =
          entry.value.fold<double>(0, (sum, record) => sum + record.earnings);
      final completedCount = entry.value
          .where((record) => record.status == AttendanceStatus.completed)
          .length;

      return AttendanceScheduleDay(
        date: entry.key,
        records: entry.value,
        totalHours: totalHours,
        totalEarnings: totalEarnings,
        scheduledCount: entry.value.length,
        completedCount: completedCount,
      );
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    final totalHours =
        records.fold<double>(0, (sum, record) => sum + record.totalHours);
    final totalEarnings =
        records.fold<double>(0, (sum, record) => sum + record.earnings);

    final workerName = workerInfo['name']?.toString() ??
        '${workerInfo['firstName'] ?? ''} ${workerInfo['lastName'] ?? ''}'
            .trim();

    return AttendanceSchedule(
      workerId: workerId,
      workerName: workerName.isNotEmpty ? workerName : null,
      statusFilter: statusFilter,
      days: days,
      from: days.isNotEmpty ? days.first.date : null,
      to: days.isNotEmpty ? days.last.date : null,
      totalHours: totalHours,
      totalEarnings: totalEarnings,
      totalRecords: records.length,
    );
  }

  String? _extractObjectId(String? value) {
    if (value == null) return null;
    final match = RegExp(r'[0-9a-fA-F]{24}').firstMatch(value);
    return match?.group(0);
  }

  Future<void> _hydrateAttendanceData({
    required DateTime date,
    required String status,
  }) async {
    final token = _serviceLocator.authToken;
    if (token == null || token.isEmpty) {
      throw Exception('Authentication required to load attendance data');
    }

    final response = await _serviceLocator.attendance.getAttendanceDashboard(
      authToken: token,
      date: date,
      status: status == 'all' ? null : status,
      includeEmploymentDetails: true,
    );

    final payload = _asMap(response['data']) ??
        _asMap(response) ??
        const <String, dynamic>{};

    final recordMaps = _extractAttendanceRecordMaps(payload);
    final records = recordMaps.map(AttendanceRecord.fromJson).toList()
      ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));

    final summary =
        _parseAttendanceSummary(payload) ?? _buildAttendanceSummary(records);

    _employerAttendance
      ..clear()
      ..addAll(records);

    _attendanceSummary = summary;
    _attendanceDashboard = AttendanceDashboard(
      date: date,
      statusFilter: status,
      records: records,
      summary: summary,
    );
  }

  Future<void> _refreshEmployerAttendance({
    DateTime? date,
    String? status,
  }) async {
    final targetDate = date ?? _attendanceSelectedDate;
    final targetFilter = (status ?? _attendanceStatusFilter).toLowerCase();

    try {
      await _hydrateAttendanceData(date: targetDate, status: targetFilter);
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Error refreshing employer attendance: $error');
      debugPrint(stackTrace.toString());
    }
  }

  void _upsertAttendanceRecord(AttendanceRecord record) {
    final index = _employerAttendance.indexWhere((r) => r.id == record.id);
    if (index >= 0) {
      _employerAttendance[index] = record;
    } else {
      _employerAttendance.add(record);
      _employerAttendance.sort(
        (a, b) => a.scheduledStart.compareTo(b.scheduledStart),
      );
    }

    if (_attendanceDashboard != null) {
      final currentRecords = [..._attendanceDashboard!.records];
      final dashIndex = currentRecords.indexWhere((r) => r.id == record.id);
      if (dashIndex >= 0) {
        currentRecords[dashIndex] = record;
      } else {
        currentRecords.add(record);
        currentRecords.sort(
          (a, b) => a.scheduledStart.compareTo(b.scheduledStart),
        );
      }

      final summary = _buildAttendanceSummary(currentRecords);
      _attendanceDashboard = _attendanceDashboard!.copyWith(
        records: currentRecords,
        summary: summary,
      );
      _attendanceSummary = summary;
    } else {
      _attendanceSummary = _buildAttendanceSummary(
          List<AttendanceRecord>.from(_employerAttendance));
    }
  }

  bool _isBusy = false;
  void _setBusy(bool value) {
    if (_isBusy == value) return;
    _isBusy = value;
    notifyListeners();
  }

  // ================== Cache Methods ==================
  Future<void> _loadEmployerDashboardData() async {
    final user = _serviceLocator.currentUser;
    if (user == null) return;

    if (_dashboardError != null || _hasLoadedDashboard) {
      _dashboardError = null;
      _hasLoadedDashboard = false;
      notifyListeners();
    }

    // Fast-loading data (businesses and applications)
    final fastFutures = <Future<void>>[
      () async {
        try {
          _businesses = await _employerRepo.getBusinessesSWR();
        } catch (error) {
          debugPrint('Error fetching businesses: $error');
        }
      }(),
      () async {
        try {
          final apps = await _employerRepo.getApplicationsSWR(user.id);
          _employerApplications =
              (apps as List).whereType<EmployerApplication>().toList();
        } catch (error) {
          debugPrint('Error fetching employer applications: $error');
        }
      }(),
    ];

    // Slow-loading data (jobs, profile, metrics)
    final slowFutures = <Future<void>>[
      () async {
        try {
          print(
              '📋 [EmployerAppState] Starting to fetch jobs for user: ${user.id}');
          _employerJobs = await _employerRepo.getJobsSWR(user.id);
          print(
              '✅ [EmployerAppState] Successfully fetched ${_employerJobs.length} jobs');
        } catch (error, stackTrace) {
          print('❌ [EmployerAppState] Error fetching employer jobs: $error');
          print('Stack trace: $stackTrace');
        }
      }(),
      () async {
        try {
          _employerProfile =
              await _serviceLocator.employer.fetchEmployerProfile(user.id);
        } catch (error) {
          debugPrint('Error fetching employer profile: $error');
          _dashboardError ??= 'Unable to load employer profile.';
        }
      }(),
      () async {
        try {
          final metrics = await _serviceLocator.employer
              .fetchEmployerDashboardMetrics(user.id);
          _employerMetrics = metrics;
        } catch (error) {
          debugPrint('Error fetching employer metrics: $error');
          _dashboardError ??= 'Unable to load employer metrics.';
        }
      }(),
    ];

    // Wait for fast data and show dashboard immediately
    await Future.wait(fastFutures);
    notifyListeners();

    // Load slow data in background without blocking
    unawaited(
      Future.wait(slowFutures).then((_) {
        _hasLoadedDashboard = true;
        if (hasListeners) {
          notifyListeners();
        }
      }).catchError((error, stackTrace) {
        debugPrint('Error loading slow employer data: $error');
        debugPrint(stackTrace.toString());
        _dashboardError ??= 'Unable to load some dashboard data.';
        _hasLoadedDashboard = true;
        if (hasListeners) {
          notifyListeners();
        }
      }),
    );
  }

  Future<void> fastInit() async {
    await _loadEmployerDashboardData();
  }

  Future<void> refreshActiveRole() async {
    await _loadEmployerDashboardData();
  }

  List<Map<String, dynamic>> _extractAttendanceRecordMaps(
      Map<String, dynamic> payload) {
    final directRecords = _listOfMaps(payload['records']);
    if (directRecords.isNotEmpty) return directRecords;

    final attendance = _listOfMaps(payload['attendance']);
    if (attendance.isNotEmpty) return attendance;

    final items = _listOfMaps(payload['items']);
    if (items.isNotEmpty) return items;

    final results = _listOfMaps(payload['results']);
    if (results.isNotEmpty) return results;

    final dataValue = payload['data'];
    if (dataValue is List) {
      final dataList = _listOfMaps(dataValue);
      if (dataList.isNotEmpty) return dataList;
    } else if (dataValue is Map) {
      final nested = _extractAttendanceRecordMaps(
        dataValue.cast<String, dynamic>(),
      );
      if (nested.isNotEmpty) return nested;
    }

    final payloadValue = payload['payload'];
    if (payloadValue is Map) {
      final nested = _extractAttendanceRecordMaps(
        payloadValue.cast<String, dynamic>(),
      );
      if (nested.isNotEmpty) return nested;
    }

    return const <Map<String, dynamic>>[];
  }

  AttendanceDashboardSummary? _parseAttendanceSummary(
      Map<String, dynamic> payload) {
    Map<String, dynamic>? summary =
        _asMap(payload['summary']) ?? _asMap(payload['totals']);

    if (summary == null || summary.isEmpty) {
      final data = _asMap(payload['data']);
      summary = _asMap(data?['summary']) ?? _asMap(data?['totals']);
    }

    if (summary == null || summary.isEmpty) {
      return null;
    }

    int resolveWorkers(dynamic value) {
      return _parseInt(value) ??
          _parseInt(summary?['workers']) ??
          _parseInt(summary?['uniqueWorkers']) ??
          0;
    }

    return AttendanceDashboardSummary(
      totalWorkers: resolveWorkers(summary['totalWorkers']),
      completedShifts:
          _parseInt(summary['completed']) ?? _parseInt(summary['shifts']) ?? 0,
      totalHours: _parseDouble(summary['totalHours']) ?? 0,
      totalPayroll: _parseDouble(summary['totalPayroll']) ??
          _parseDouble(summary['earnings']) ??
          0,
      lateArrivals:
          _parseInt(summary['lateArrivals']) ?? _parseInt(summary['late']) ?? 0,
    );
  }

  AttendanceDashboardSummary _buildAttendanceSummary(
      List<AttendanceRecord> records) {
    if (records.isEmpty) {
      return const AttendanceDashboardSummary(
        totalWorkers: 0,
        completedShifts: 0,
        totalHours: 0,
        totalPayroll: 0,
        lateArrivals: 0,
      );
    }

    final workerIds = <String>{};
    var totalHours = 0.0;
    var totalPayroll = 0.0;
    var completed = 0;
    var lateArrivals = 0;

    for (final record in records) {
      if (record.workerId.isNotEmpty) {
        workerIds.add(record.workerId);
      }
      totalHours += record.totalHours;
      totalPayroll += record.earnings;
      if (record.status == AttendanceStatus.completed) {
        completed++;
      }
      if (record.isLate) {
        lateArrivals++;
      }
    }

    return AttendanceDashboardSummary(
      totalWorkers: workerIds.length,
      completedShifts: completed,
      totalHours: totalHours,
      totalPayroll: totalPayroll,
      lateArrivals: lateArrivals,
    );
  }

  List<Map<String, dynamic>> _listOfMaps(dynamic value) {
    if (value is List) {
      return value
          .map(_asMap)
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
    }
    return const <Map<String, dynamic>>[];
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map(
        (key, dynamic v) => MapEntry(key.toString(), v),
      );
    }
    return null;
  }

  int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
