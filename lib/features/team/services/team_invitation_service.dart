import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../services/auth_token_manager.dart';

class TeamInvitationService {
  static const String baseUrl = 'https://lovy-dusky.vercel.app/api';
  final AuthTokenManager _tokenManager = AuthTokenManager();

  /// Invite a team member to a business
  /// POST /businesses/{businessId}/team-members
  /// Required permission: invite_team_members
  Future<Map<String, dynamic>> inviteTeamMember({
    required String businessId,
    required String email,
    String? name,
    String role = 'staff',
    List<String> permissions = const [],
  }) async {
    try {
      final token = await _tokenManager.getToken();
      if (token == null) throw Exception('No auth token found');

      debugPrint('🔄 Inviting team member: $email to business: $businessId');

      final response = await http.post(
        Uri.parse('$baseUrl/businesses/$businessId/team-members'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          if (name != null) 'name': name,
          'role': role,
          'permissions': permissions,
        }),
      );

      debugPrint('📊 Response status: ${response.statusCode}');

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        debugPrint('✅ Team member invited successfully');
        return (data['data'] as Map<String, dynamic>?) ?? data;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to invite team member');
      }
    } catch (e) {
      debugPrint('❌ Error inviting team member: $e');
      rethrow;
    }
  }

  /// Get team members for a business
  /// GET /businesses/{businessId}/team-members
  /// Required permission: view_team_members
  Future<List<Map<String, dynamic>>> getTeamMembers({
    required String businessId,
  }) async {
    try {
      final token = await _tokenManager.getToken();
      if (token == null) throw Exception('No auth token found');

      debugPrint('🔄 Fetching team members for business: $businessId');

      final response = await http.get(
        Uri.parse('$baseUrl/businesses/$businessId/team-members'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('📊 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final members =
            List<Map<String, dynamic>>.from((data['data'] as List?) ?? []);
        debugPrint('✅ Fetched ${members.length} team members');
        return members;
      } else if (response.statusCode == 403) {
        // User doesn't have permission to view team members - return empty list gracefully
        debugPrint(
            '⚠️ Insufficient permissions to view team members (403) - returning empty list');
        return [];
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to fetch team members');
      }
    } catch (e) {
      debugPrint('❌ Error fetching team members: $e');
      // Return empty list instead of throwing - don't block app flow
      return [];
    }
  }

  /// Update a team member
  /// PATCH /businesses/{businessId}/team-members/{memberId}
  /// Required permission: edit_team_members
  Future<Map<String, dynamic>> updateTeamMember({
    required String businessId,
    required String memberId,
    String? role,
    List<String>? permissions,
    bool? isActive,
  }) async {
    try {
      final token = await _tokenManager.getToken();
      if (token == null) throw Exception('No auth token found');

      debugPrint('🔄 Updating team member: $memberId in business: $businessId');

      final body = <String, dynamic>{};
      if (role != null) body['role'] = role;
      if (permissions != null) body['permissions'] = permissions;
      if (isActive != null) body['isActive'] = isActive;

      final response = await http.patch(
        Uri.parse('$baseUrl/businesses/$businessId/team-members/$memberId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );

      debugPrint('📊 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        debugPrint('✅ Team member updated successfully');
        return (data['data'] as Map<String, dynamic>?) ?? data;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to update team member');
      }
    } catch (e) {
      debugPrint('❌ Error updating team member: $e');
      rethrow;
    }
  }

  /// Remove a team member from a business
  /// DELETE /businesses/{businessId}/team-members/{memberId}
  /// Required permission: remove_team_members
  Future<void> removeTeamMember({
    required String businessId,
    required String memberId,
  }) async {
    try {
      final token = await _tokenManager.getToken();
      if (token == null) throw Exception('No auth token found');

      debugPrint(
          '🔄 Removing team member: $memberId from business: $businessId');

      final response = await http.delete(
        Uri.parse('$baseUrl/businesses/$businessId/team-members/$memberId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('📊 Response status: ${response.statusCode}');

      if (response.statusCode == 204) {
        debugPrint('✅ Team member removed successfully');
        return;
      } else if (response.statusCode == 200) {
        debugPrint('✅ Team member removed successfully');
        return;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to remove team member');
      }
    } catch (e) {
      debugPrint('❌ Error removing team member: $e');
      rethrow;
    }
  }
}
