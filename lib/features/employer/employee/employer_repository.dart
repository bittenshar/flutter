// ignore_for_file: directives_ordering, avoid_print

import 'package:talent/core/models/models.dart';
import 'package:talent/core/services/locator/service_locator.dart';
import 'package:talent/features/employer/employee/base_employer_repository.dart';

class EmployerRepository implements BaseEmployerRepository {
  final ServiceLocator serviceLocator;

  EmployerRepository({
    required this.serviceLocator,
  });

  @override
  Future<void> refreshJobs(String userId) async {
    // Jobs are loaded through serviceLocator.employer
  }

  @override
  Future<void> refreshApplications(String userId) async {
    // Applications are loaded through serviceLocator.employer
  }

  @override
  Future<void> refreshMetrics(String userId) async {
    // Metrics are loaded through serviceLocator.employer
  }

  @override
  Future<void> refreshProfile(String userId) async {
    // Profile is loaded through serviceLocator.employer
  }

  @override
  Future<void> refreshBusinesses() async {
    // Businesses are loaded through serviceLocator.business
  }

  // Employer-specific methods
  Future<EmployerProfile> fetchEmployerProfile(String userId) async {
    return await serviceLocator.employer.fetchEmployerProfile(userId);
  }

  Future<EmployerDashboardMetrics> fetchEmployerDashboardMetrics(
      String userId) async {
    return await serviceLocator.employer.fetchEmployerDashboardMetrics(userId);
  }

  Future<List<JobPosting>> getJobsSWR(String userId) async {
    try {
      print('📋 Fetching jobs for employer: $userId');
      final jobs =
          await serviceLocator.employer.fetchEmployerJobs(userId).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          print('❌ Jobs request timed out after 30 seconds');
          return [];
        },
      );
      print('✅ Fetched ${jobs.length} jobs');
      return jobs;
    } catch (e) {
      print('❌ Error fetching jobs: $e');
      return [];
    }
  }

  Future<List<BusinessLocation>> getBusinessesSWR() async {
    return await serviceLocator.business.fetchBusinesses();
  }

  Future<List<dynamic>> getApplicationsSWR(String userId) async {
    try {
      return await serviceLocator.employer.fetchEmployerApplications();
    } catch (e) {
      print('Error fetching applications: $e');
      return [];
    }
  }

  Future<List<JobPaymentRecord>> fetchJobPaymentHistory() async {
    return await serviceLocator.employer.fetchJobPaymentHistory();
  }

  Future<List<EmployerFeedback>> fetchEmployerFeedback() async {
    return await serviceLocator.employer.fetchEmployerFeedback();
  }

  Future<JobPosting> publishJob(String jobId) async {
    return await serviceLocator.job.publishJob(jobId);
  }

  Future<void> updateApplicationStatus(
      String applicationId, String status) async {
    // Implementation would update application status
  }
}
