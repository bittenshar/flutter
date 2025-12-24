// ignore_for_file: avoid_print

import 'package:talent/core/models/models.dart';
import 'package:talent/core/services/base/base_api_service.dart';

class ApiJobService {
  final BaseApiService _api;

  ApiJobService(this._api);

  // ===========================================================================
  // JOBS
  // ===========================================================================

  Future<List<JobPosting>> fetchEmployerJobs(
    String employerId, {
    String? businessId,
  }) async {
    final response = await _api.get(
      '/employers/$employerId/jobs',
      headers: {
        if (businessId != null) 'x-business-id': businessId,
      },
    );

    final list = _api.decodeJsonList(response);
    return list
        .map(
          (e) => JobPosting.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<JobPosting> publishJob(
    String jobId, {
    bool publish = true,
  }) async {
    final response = await _api.patch(
      '/jobs/$jobId',
      body: {'publish': publish},
    );

    final json = _api.decodeJson(response);
    return JobPosting.fromJson(
      Map<String, dynamic>.from(
          (json['data'] ?? json) as Map<dynamic, dynamic>),
    );
  }

  Future<JobPosting> updateJobStatus(
    String jobId,
    JobStatus status,
  ) async {
    final response = await _api.patch(
      '/jobs/$jobId/status',
      body: {'status': status.name},
    );

    final json = _api.decodeJson(response);
    return JobPosting.fromJson(
      Map<String, dynamic>.from(
          (json['data'] ?? json) as Map<dynamic, dynamic>),
    );
  }

  // ===========================================================================
  // BUSINESS LOCATIONS (job-related only)
  // ===========================================================================

  Future<List<BusinessLocation>> fetchBusinessLocations(
    String ownerId,
  ) async {
    final response = await _api.get('/employers/$ownerId/businesses');

    final list = _api.decodeJsonList(response);
    return list
        .map((e) =>
            BusinessLocation.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
