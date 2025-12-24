// ignore_for_file: unnecessary_type_check


import 'package:talent/core/models/analytics.dart';
import 'package:talent/core/models/models.dart' hide TeamMember;
import 'package:talent/core/models/team_access.dart';
import 'package:talent/core/services/base/base_api_service.dart';
import 'package:talent/core/services/locator/service_locator.dart';
import 'package:talent/features/business/services/business_service.dart';

class ApiBusinessService implements BusinessService {
  final BaseApiService _api;

  ApiBusinessService(this._api);

  String? get _currentUserBusinessId =>
      ServiceLocator.instance.currentUserBusinessId;

  // ---------------------------------------------------------------------------
  // CREATE BUSINESS ✅ SIGNATURE MATCH
  // ---------------------------------------------------------------------------
  @override
  Future<BusinessLocation> createBusiness({
    required String name,
    required String description,
    required String street,
    required String city,
    required String state,
    required String postalCode,
    String? phone,
    String? logoUrl,
    String? logoSmall,
    String? logoMedium,
    String? logoLarge,
    double? latitude,
    double? longitude,
    String? placeId,
    String? formattedAddress,
    double? allowedRadius,
    String? locationName,
    String? locationNotes,
  }) async {
    const endpoint = '/businesses';

    final body = {
      'name': name,
      'description': description,
      if (phone != null) 'phone': phone,
      if (logoUrl != null) 'logo': logoUrl,
      'email': ServiceLocator.instance.currentUser?.email ?? '',
      'location': {
        'line1': street,
        'address': formattedAddress ?? street,
        'city': city,
        'state': state,
        'postalCode': postalCode,
        'country': 'India',
        'latitude': latitude ?? 0.0,
        'longitude': longitude ?? 0.0,
        'allowedRadius': allowedRadius ?? 180.0,
        if (placeId != null) 'placeId': placeId,
        if (locationName != null) 'locationName': locationName,
        if (locationNotes != null) 'locationNotes': locationNotes,
      },
    };

    final response = await _api.post(endpoint, body: body);
    final json = _api.decodeJson(response);

    final data = json['data'];
    if (data is! Map<String, dynamic>) {
      throw ApiWorkConnectException(500, 'Invalid business response');
    }

    return BusinessLocation.fromJson(data);
  }

  // ---------------------------------------------------------------------------
  // UPDATE BUSINESS ✅ SIGNATURE MATCH
  // ---------------------------------------------------------------------------
  @override
  Future<void> updateBusiness(
    String? businessId, {
    String? name,
    String? description,
    String? street,
    String? city,
    String? state,
    String? postalCode,
    String? phone,
    bool? isActive,
    String? logoUrl,
    String? logoSmall,
    String? logoMedium,
    String? logoLarge,
    double? allowedRadius,
  }) async {
    final resolvedId = businessId ?? _currentUserBusinessId;
    if (resolvedId == null) {
      throw ApiWorkConnectException(400, 'Business ID required');
    }

    final body = <String, dynamic>{
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (phone != null) 'phone': phone,
      if (isActive != null) 'isActive': isActive,
    };

    if (street != null ||
        city != null ||
        state != null ||
        postalCode != null ||
        allowedRadius != null) {
      body['location'] = {
        if (street != null) 'line1': street,
        if (street != null) 'address': street,
        if (city != null) 'city': city,
        if (state != null) 'state': state,
        if (postalCode != null) 'postalCode': postalCode,
        if (allowedRadius != null) 'allowedRadius': allowedRadius,
      };
    }

    final response = await _api.post(
      '/businesses/$resolvedId',
      body: body,
    );

    if (response.statusCode != 200) {
      throw ApiWorkConnectException(
        response.statusCode,
        'Failed to update business',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // DELETE BUSINESS
  // ---------------------------------------------------------------------------
  @override
  Future<void> deleteBusiness(String? businessId) async {
    final resolvedId = businessId ?? _currentUserBusinessId;
    if (resolvedId == null) {
      throw ApiWorkConnectException(400, 'Business ID required');
    }

    final response = await _api.client.delete(
      _api.resolve('/businesses/$resolvedId'),
      headers: _api.headers(businessId: resolvedId),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw ApiWorkConnectException(
        response.statusCode,
        'Failed to delete business',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // FETCH BUSINESS
  // ---------------------------------------------------------------------------
  @override
  Future<BusinessLocation?> fetchBusinessById(String? businessId) async {
    final resolvedId = businessId ?? _currentUserBusinessId;
    if (resolvedId == null) {
      throw ApiWorkConnectException(400, 'Business ID required');
    }

    final response = await _api.get('/businesses/$resolvedId');
    if (response.statusCode == 404) return null;

    final json = _api.decodeJson(response);
    final data = json['data'];

    return data is Map<String, dynamic>
        ? BusinessLocation.fromJson(data)
        : null;
  }

  @override
  Future<List<BusinessLocation>> fetchBusinesses() async {
    final response = await _api.get('/businesses');
    final list = _api.decodeJsonList(response);

    return list
        .whereType<Map<String, dynamic>>()
        .map(BusinessLocation.fromJson)
        .toList();
  }

  // ---------------------------------------------------------------------------
  // BUDGET ✅ MISSING METHOD FIXED
  // ---------------------------------------------------------------------------
  @override
  Future<BudgetOverview> fetchBudget(String? businessId) async {
    final resolvedId = businessId ?? _currentUserBusinessId;
    if (resolvedId == null) {
      throw ApiWorkConnectException(400, 'Business ID required');
    }

    final response = await _api.get('/businesses/$resolvedId/budget');
    final json = _api.decodeJson(response);

    return BudgetOverview.fromJson(json);
  }

  // ---------------------------------------------------------------------------
  // TEAM / ANALYTICS / ATTENDANCE
  // ---------------------------------------------------------------------------
  @override
  Future<List<TeamMember>> fetchTeamMembers(String? businessId) async {
    final resolvedId = businessId ?? _currentUserBusinessId;

    final response = await _api.get(
      _api.resolveWithQuery(
        '/team-members',
        query: {'businessId': resolvedId},
      ),
    );

    final list = _api.decodeJsonList(response);
    return list
        .whereType<Map<String, dynamic>>()
        .map(TeamMember.fromJson)
        .toList();
  }

  @override
  Future<AnalyticsSummary> fetchAnalyticsSummary(String? businessId) async {
    final resolvedId = businessId ?? _currentUserBusinessId;

    final response = await _api.get(
      _api.resolveWithQuery(
        '/analytics/summary',
        query: {'businessId': resolvedId},
      ),
    );

    return AnalyticsSummary.fromJson(_api.decodeJson(response));
  }

  @override
  Future<List<AttendanceRecord>> fetchBusinessAttendance(
    String? businessId,
  ) async {
    final resolvedId = businessId ?? _currentUserBusinessId;

    final response = await _api.get(
      _api.resolveWithQuery(
        '/attendance',
        query: {'businessId': resolvedId},
      ),
    );

    final list = _api.decodeJsonList(response);
    return list
        .whereType<Map<String, dynamic>>()
        .map(AttendanceRecord.fromJson)
        .toList();
  }
}
