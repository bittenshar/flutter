import 'package:flutter/foundation.dart';

@immutable
abstract class BaseEmployerRepository {
  Future<void> refreshJobs(String userId);
  Future<void> refreshApplications(String userId);
  Future<void> refreshMetrics(String userId);
  Future<void> refreshProfile(String userId);
  Future<void> refreshBusinesses();
}
