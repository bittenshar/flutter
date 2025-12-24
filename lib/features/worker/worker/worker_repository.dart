import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:talent/core/services/base/base_api_service.dart';
import 'package:talent/core/services/locator/service_locator.dart';

import '../../../core/models/models.dart';

typedef Json = Map<String, dynamic>;

class WorkerRepository {
  WorkerRepository({
    ServiceLocator? serviceLocator,
    String? overrideBaseUrl,
  })  : _serviceLocator = serviceLocator ?? ServiceLocator.instance,
        baseUrl = BaseApiService.normalizeBaseUrl(
          overrideBaseUrl ?? (serviceLocator ?? ServiceLocator.instance).apiUrl,
        );

  final ServiceLocator _serviceLocator;
  final String baseUrl;

  // HTTP client helper
  Future<http.Client> _createClient() async {
    return http.Client();
  }

  Future<Map<String, String>> _getHeaders() async {
    final token = await _serviceLocator.getAuthToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (!kIsWeb) {
      headers.addAll(const {
        'Cache-Control': 'no-cache, no-store, must-revalidate, private',
        'Pragma': 'no-cache',
        'Expires': '0',
      });
    }

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] =
          token.startsWith('Bearer ') ? token : 'Bearer $token';
    }

    return headers;
  }

  // ===== JOBS ================================================================

  /// Jobs - NO caching, always fetched from network
  Future<List<JobPosting>> getJobsSWR(String userId) async {
    // userId kept for API compatibility / logging if needed
    return _fetchJobsFromNetwork(userId);
  }

  /// "Refresh" is just a fire-and-forget fetch now (no cache)
  Future<void> refreshJobs(String userId) async {
    try {
      await _fetchJobsFromNetwork(userId);
    } catch (e) {
      if (kDebugMode) print('Failed to refresh jobs: $e');
    }
  }

  Future<List<JobPosting>> _fetchJobsFromNetwork(String userId) async {
    final client = await _createClient();
    try {
      if (kDebugMode) {
        print('🔍 Fetching jobs for worker: $userId');
      }

      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse('$baseUrl/jobs/worker'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = (data is List) ? data : (data['data'] as List? ?? []);
        return compute(_decodeJobs, jsonEncode(list));
      } else {
        if (kDebugMode) {
          print('❌ Error fetching jobs: ${response.statusCode}');
        }
        return <JobPosting>[];
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error fetching jobs: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return <JobPosting>[];
    } finally {
      client.close();
    }
  }

  // ===== APPLICATIONS ========================================================

  /// Applications - NO caching, always fetched from network
  Future<List<Application>> getApplicationsSWR(String userId) async {
    return _fetchApplicationsFromNetwork(userId);
  }

  Future<void> refreshApplications(String userId) async {
    try {
      await _fetchApplicationsFromNetwork(userId);
    } catch (e) {
      if (kDebugMode) print('Failed to refresh applications: $e');
    }
  }

  Future<List<Application>> _fetchApplicationsFromNetwork(String userId) async {
    final client = await _createClient();
    try {
      if (kDebugMode) {
        print(
            '🔍 [WorkerRepository] Fetching applications for worker: $userId');
      }

      final headers = await _getHeaders();
      if (kDebugMode) {
        print('🔍 [WorkerRepository] Headers: ${headers.keys.join(", ")}');
        if (headers.containsKey('Authorization')) {
          print(
              '🔍 [WorkerRepository] Auth header present: ${headers['Authorization']!.substring(0, 20)}...');
        }
      }

      // Optional cache-busting query param
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final url = '$baseUrl/applications/me?_t=$timestamp';
      if (kDebugMode) {
        print('🔍 [WorkerRepository] Making request to: $url');
      }

      final response = await client.get(
        Uri.parse(url),
        headers: headers,
      );

      if (kDebugMode) {
        print('🔍 [WorkerRepository] Response status: ${response.statusCode}');
        print(
            '🔍 [WorkerRepository] Response body length: ${response.body.length}');
        if (response.statusCode != 200) {
          print(
              '🔍 [WorkerRepository] Response body: ${response.body.substring(0, math.min(200, response.body.length))}');
        }
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (kDebugMode) {
          print('✅ [WorkerRepository] Decoded response: ${data.runtimeType}');
        }

        final list = (data is List) ? data : (data['data'] as List? ?? []);
        if (kDebugMode) {
          print('✅ [WorkerRepository] Extracted list: ${list.length} items');
        }

        // Parse applications directly instead of using compute()
        final applications = list
            .cast<Map<String, dynamic>>()
            .map(Application.fromJson)
            .toList();

        if (kDebugMode) {
          print(
              '✅ [WorkerRepository] Successfully parsed ${applications.length} applications');
          for (var app in applications) {
            print(
                '   - App ID: ${app.id}, Status: ${app.status}, Job: ${app.job?.title ?? "N/A"}');
          }
        }

        return applications;
      } else {
        final errMsg = 'Failed to fetch applications: ${response.statusCode}';
        if (kDebugMode) {
          print('❌ [WorkerRepository] $errMsg');
        }
        throw Exception(errMsg);
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ [WorkerRepository] Error fetching applications: $e');
        print('📍 [WorkerRepository] Stack trace: $stackTrace');
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  // ===== ATTENDANCE ==========================================================

  /// Attendance - NO caching, always fetched from network
  Future<List<AttendanceRecord>> getAttendanceSWR(String userId) async {
    return _fetchAttendanceFromNetwork(userId);
  }

  Future<void> refreshAttendance(String userId) async {
    try {
      await _fetchAttendanceFromNetwork(userId);
    } catch (e) {
      if (kDebugMode) print('Failed to refresh attendance: $e');
    }
  }

  Future<List<AttendanceRecord>> _fetchAttendanceFromNetwork(
    String userId,
  ) async {
    final client = await _createClient();
    try {
      if (kDebugMode) {
        print('🔍 Fetching attendance for worker: $userId');
      }

      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse('$baseUrl/attendance?worker=$userId&workerId=$userId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = (data is List)
            ? data
            : (data['data'] as List? ??
                data['records'] as List? ??
                data['items'] as List? ??
                []);
        return compute(_decodeAttendance, jsonEncode(list));
      } else {
        if (kDebugMode) {
          print('❌ Error fetching attendance: ${response.statusCode}');
        }
        return <AttendanceRecord>[];
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error fetching attendance: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return <AttendanceRecord>[];
    } finally {
      client.close();
    }
  }

  // ===== WORKER PROFILE ======================================================

  /// Worker Profile - NO caching
  Future<WorkerProfile?> getProfileSWR(String userId) async {
    return _fetchProfileFromNetwork(userId);
  }

  Future<void> refreshProfile(String userId) async {
    try {
      await _fetchProfileFromNetwork(userId);
    } catch (e) {
      if (kDebugMode) print('Failed to refresh profile: $e');
    }
  }

  Future<WorkerProfile?> _fetchProfileFromNetwork(String userId) async {
    final client = await _createClient();
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse('$baseUrl/workers/$userId/profile'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data == null) return null;

        final jsonData = data is Map<String, dynamic>
            ? data
            : (data['data'] as Map<String, dynamic>? ?? {});
        return WorkerProfile.fromJson(jsonData);
      } else if (response.statusCode == 404) {
        if (kDebugMode) {
          print('⚠️ Worker profile endpoint not found (404) - returning null');
        }
        return null;
      } else {
        if (kDebugMode) {
          print('❌ Error fetching worker profile: ${response.statusCode}');
        }
        return null;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error fetching worker profile: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return null;
    } finally {
      client.close();
    }
  }

  // ===== WORKER METRICS ======================================================

  /// Worker Metrics - NO caching
  Future<WorkerDashboardMetrics?> getMetricsSWR(String userId) async {
    return _fetchMetricsFromNetwork(userId);
  }

  Future<void> refreshMetrics(String userId) async {
    try {
      await _fetchMetricsFromNetwork(userId);
    } catch (e) {
      if (kDebugMode) print('Failed to refresh metrics: $e');
    }
  }

  Future<WorkerDashboardMetrics?> _fetchMetricsFromNetwork(
    String userId,
  ) async {
    final client = await _createClient();
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse('$baseUrl/workers/$userId/metrics'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data == null) return null;

        final jsonData = data is Map<String, dynamic>
            ? data
            : (data['data'] as Map<String, dynamic>? ?? {});
        return WorkerDashboardMetrics.fromJson(jsonData);
      } else if (response.statusCode == 404) {
        if (kDebugMode) {
          print('⚠️ Worker metrics endpoint not found (404) - returning null');
        }
        return null;
      } else {
        if (kDebugMode) {
          print('❌ Error fetching worker metrics: ${response.statusCode}');
        }
        return null;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error fetching worker metrics: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return null;
    } finally {
      client.close();
    }
  }

  // ===== WORKER PROFILE UPDATE ===============================================

  Future<WorkerProfile> updateWorkerProfile({
    required String workerId,
    String? firstName,
    String? lastName,
    String? phone,
    String? bio,
    List<String>? skills,
    String? experience,
    List<String>? languages,
    List<Map<String, dynamic>>? availability,
    bool? notificationsEnabled,
    bool? emailNotificationsEnabled,
    double? minimumPay,
    double? maxTravelDistance,
    String? profilePictureUrl,
    bool? availableForFullTime,
    bool? availableForPartTime,
    bool? availableForTemporary,
    String? weekAvailability,
    bool? isVisible,
    bool? locationEnabled,
    bool? shareWorkHistory,
    double? preferredRadiusMiles,
  }) async {
    final client = await _createClient();
    try {
      final headers = await _getHeaders();

      final data = <String, dynamic>{};
      if (firstName != null) data['firstName'] = firstName;
      if (lastName != null) data['lastName'] = lastName;
      if (phone != null) data['phone'] = phone;
      if (bio != null) data['bio'] = bio;
      if (skills != null) data['skills'] = skills;
      if (experience != null) data['experience'] = experience;
      if (languages != null) data['languages'] = languages;
      if (availability != null) data['availability'] = availability;
      if (notificationsEnabled != null) {
        data['notificationsEnabled'] = notificationsEnabled;
      }
      if (emailNotificationsEnabled != null) {
        data['emailNotificationsEnabled'] = emailNotificationsEnabled;
      }
      if (minimumPay != null) data['minimumPay'] = minimumPay;
      if (maxTravelDistance != null) {
        data['maxTravelDistance'] = maxTravelDistance;
      }
      if (profilePictureUrl != null) {
        data['profilePictureUrl'] = profilePictureUrl;
      }
      if (availableForFullTime != null) {
        data['availableForFullTime'] = availableForFullTime;
      }
      if (availableForPartTime != null) {
        data['availableForPartTime'] = availableForPartTime;
      }
      if (availableForTemporary != null) {
        data['availableForTemporary'] = availableForTemporary;
      }
      if (weekAvailability != null) data['weekAvailability'] = weekAvailability;
      if (isVisible != null) data['isVisible'] = isVisible;
      if (locationEnabled != null) data['locationEnabled'] = locationEnabled;
      if (shareWorkHistory != null) data['shareWorkHistory'] = shareWorkHistory;
      if (preferredRadiusMiles != null) {
        data['preferredRadiusMiles'] = preferredRadiusMiles;
      }

      final response = await client.patch(
        Uri.parse('$baseUrl/workers/$workerId/profile'),
        headers: headers,
        body: json.encode(data),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final jsonData = responseData is Map<String, dynamic>
            ? responseData
            : (responseData['data'] as Map<String, dynamic>? ?? {});
        return WorkerProfile.fromJson(jsonData);
      } else {
        throw Exception('Failed to update profile: ${response.statusCode}');
      }
    } finally {
      client.close();
    }
  }

  // ===== JOB APPLICATION =====================================================

  Future<Application> submitJobApplication({
    required String workerId,
    required String jobId,
    String? message,
  }) async {
    final client = await _createClient();
    try {
      final headers = await _getHeaders();

      final data = <String, dynamic>{
        'workerId': workerId,
        'jobId': jobId,
        if (message != null) 'message': message,
      };

      final response = await client.post(
        Uri.parse('$baseUrl/applications'),
        headers: headers,
        body: json.encode(data),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = json.decode(response.body);
        final jsonData = responseData is Map<String, dynamic>
            ? responseData
            : (responseData['data'] as Map<String, dynamic>? ?? {});
        return Application.fromJson(jsonData);
      } else {
        throw Exception('Failed to submit application: ${response.statusCode}');
      }
    } finally {
      client.close();
    }
  }

  // ===== ATTENDANCE CLOCK IN/OUT =============================================

  Future<AttendanceRecord> clockIn(
    String recordId, {
    required Location location,
  }) async {
    final client = await _createClient();
    try {
      final headers = await _getHeaders();

      final data = {
        'location': {
          'latitude': location.latitude,
          'longitude': location.longitude,
          'address': location.address,
        },
        'timestamp': DateTime.now().toIso8601String(),
      };

      final response = await client.post(
        Uri.parse('$baseUrl/attendance/$recordId/clock-in'),
        headers: headers,
        body: json.encode(data),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final jsonData = responseData is Map<String, dynamic>
            ? responseData
            : (responseData['data'] as Map<String, dynamic>? ?? {});
        return AttendanceRecord.fromJson(jsonData);
      } else {
        throw Exception('Failed to clock in: ${response.statusCode}');
      }
    } finally {
      client.close();
    }
  }

  Future<AttendanceRecord> clockOut(
    String recordId, {
    required Location location,
    required double hourlyRate,
  }) async {
    final client = await _createClient();
    try {
      final headers = await _getHeaders();

      final data = {
        'location': {
          'latitude': location.latitude,
          'longitude': location.longitude,
          'address': location.address,
        },
        'hourlyRate': hourlyRate,
        'timestamp': DateTime.now().toIso8601String(),
      };

      final response = await client.post(
        Uri.parse('$baseUrl/attendance/$recordId/clock-out'),
        headers: headers,
        body: json.encode(data),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final jsonData = responseData is Map<String, dynamic>
            ? responseData
            : (responseData['data'] as Map<String, dynamic>? ?? {});
        return AttendanceRecord.fromJson(jsonData);
      } else {
        throw Exception('Failed to clock out: ${response.statusCode}');
      }
    } finally {
      client.close();
    }
  }

  // ===== EMPLOYMENT HISTORY & FEEDBACK =======================================

  Future<List<EmploymentRecord>> fetchEmploymentHistory(String workerId) async {
    final client = await _createClient();
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse('$baseUrl/workers/$workerId/employment-history'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = (data is List) ? data : (data['data'] as List? ?? []);
        return list
            .map((item) =>
                EmploymentRecord.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } finally {
      client.close();
    }
  }

  Future<List<EmployerFeedback>> fetchWorkerFeedback(String workerId) async {
    final client = await _createClient();
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse('$baseUrl/workers/$workerId/feedback'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = (data is List) ? data : (data['data'] as List? ?? []);
        return list
            .map((item) =>
                EmployerFeedback.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } finally {
      client.close();
    }
  }

  /// Clear all worker cache - now a NO-OP (kept for API compatibility)
  Future<void> clearCache(String userId) async {
    if (kDebugMode) {
      print('🧹 clearCache called but caching is disabled for worker $userId');
    }
  }
}

// === Isolate parsers (zero jank) ===
List<JobPosting> _decodeJobs(String jsonStr) {
  final list = (jsonDecode(jsonStr) as List).cast<Map<String, dynamic>>();
  return list.map(JobPosting.fromJson).toList();
}

List<AttendanceRecord> _decodeAttendance(String jsonStr) {
  final list = (jsonDecode(jsonStr) as List).cast<Map<String, dynamic>>();
  return list.map(AttendanceRecord.fromJson).toList();
}
