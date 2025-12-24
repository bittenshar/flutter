// ignore_for_file: avoid_print

import 'package:flutter/foundation.dart';

/// Service to handle notification routing and navigation
class NotificationRouterService {
  static final NotificationRouterService _instance =
      NotificationRouterService._internal();

  factory NotificationRouterService() {
    return _instance;
  }

  NotificationRouterService._internal();

  // Navigation callbacks
  late Function(String conversationId) onNavigateToChat;
  late Function(String jobId) onNavigateToJobDetails;
  late Function(String applicationId) onNavigateToApplicationDetails;
  late Function(String jobId) onNavigateToApplicationsList;
  late Function(String teamId) onNavigateToTeamDetails;
  late Function() onNavigateToMessaging;
  late Function() onNavigateToHome;

  /// Initialize notification router with navigation callbacks
  void initialize({
    required Function(String conversationId) navigateToChat,
    required Function(String jobId) navigateToJobDetails,
    required Function(String applicationId) navigateToApplicationDetails,
    required Function(String jobId) navigateToApplicationsList,
    required Function(String teamId) navigateToTeamDetails,
    required Function() navigateToMessaging,
    required Function() navigateToHome,
  }) {
    onNavigateToChat = navigateToChat;
    onNavigateToJobDetails = navigateToJobDetails;
    onNavigateToApplicationDetails = navigateToApplicationDetails;
    onNavigateToApplicationsList = navigateToApplicationsList;
    onNavigateToTeamDetails = navigateToTeamDetails;
    onNavigateToMessaging = navigateToMessaging;
    onNavigateToHome = navigateToHome;

    if (kDebugMode) {
      print('✅ [NOTIF-ROUTER] Notification router initialized');
    }
  }

  /// Route notification to appropriate screen
  void routeNotification(Map<String, dynamic> data) {
    if (kDebugMode) {
      print('\n🔗 [NOTIF-ROUTER] ===== ROUTE NOTIFICATION START =====');
      print('📊 [NOTIF-ROUTER] Data: $data');
    }

    final notificationType = (data['type'] ?? '').toString();
    final conversationId = (data['conversationId'] ?? '').toString();
    final jobId = (data['jobId'] ?? '').toString();
    final applicationId = (data['applicationId'] ?? '').toString();
    final teamId = (data['teamId'] ?? '').toString();

    if (kDebugMode) {
      print('📋 [NOTIF-ROUTER] Type: $notificationType');
      print('📋 [NOTIF-ROUTER] Job ID: $jobId');
      print('📋 [NOTIF-ROUTER] Application ID: $applicationId');
      print('📋 [NOTIF-ROUTER] Conversation ID: $conversationId');
      print('📋 [NOTIF-ROUTER] Team ID: $teamId');
    }

    try {
      switch (notificationType) {
        case 'new_message':
        case 'chat':
          if (conversationId.isNotEmpty) {
            if (kDebugMode) {
              print('→ 💬 [NOTIF-ROUTER] Routing to chat: $conversationId');
            }
            onNavigateToChat(conversationId);
          }
          break;

        case 'job':
        case 'job_created':
        case 'new_job':
          if (jobId.isNotEmpty) {
            if (kDebugMode) {
              print('→ 💼 [NOTIF-ROUTER] Routing to job details: $jobId');
            }
            onNavigateToJobDetails(jobId);
          }
          break;

        case 'application':
        case 'job_application':
        case 'application_status':
          if (applicationId.isNotEmpty) {
            if (kDebugMode) {
              print(
                  '→ 📋 [NOTIF-ROUTER] Routing to application: $applicationId',);
            }
            onNavigateToApplicationDetails(applicationId);
          } else if (jobId.isNotEmpty) {
            if (kDebugMode) {
              print('→ 📋 [NOTIF-ROUTER] Routing to job applications: $jobId');
            }
            onNavigateToApplicationsList(jobId);
          }
          break;

        case 'team':
        case 'team_update':
        case 'team_invitation':
          if (teamId.isNotEmpty) {
            if (kDebugMode) {
              print('→ 👥 [NOTIF-ROUTER] Routing to team: $teamId');
            }
            onNavigateToTeamDetails(teamId);
          }
          break;

        case 'message':
        case 'messaging':
          if (kDebugMode) {
            print('→ 💬 [NOTIF-ROUTER] Routing to messaging');
          }
          onNavigateToMessaging();
          break;

        default:
          if (kDebugMode) {
            print(
                '→ 🏠 [NOTIF-ROUTER] Unknown type, routing to home: $notificationType',);
          }
          onNavigateToHome();
      }

      if (kDebugMode) {
        print('✅ [NOTIF-ROUTER] ===== ROUTE NOTIFICATION END =====\n');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ [NOTIF-ROUTER] Error routing notification: $e');
        print('🔗 [NOTIF-ROUTER] ===== ROUTE NOTIFICATION ERROR END =====\n');
      }
    }
  }

  /// Determine notification priority based on type
  NotificationPriority getPriority(String notificationType) {
    switch (notificationType) {
      case 'job_created':
      case 'job_application':
      case 'application_status':
        return NotificationPriority.high;
      case 'new_message':
      case 'chat':
        return NotificationPriority.high;
      case 'team_update':
      case 'team_invitation':
        return NotificationPriority.medium;
      default:
        return NotificationPriority.low;
    }
  }

  /// Get user-friendly title from notification type
  String getTitleForType(String notificationType) {
    switch (notificationType) {
      case 'job_created':
      case 'new_job':
        return '💼 New Job Posted';
      case 'job_application':
      case 'application_status':
        return '📋 Job Application Update';
      case 'new_message':
      case 'chat':
      case 'message':
        return '💬 New Message';
      case 'team_update':
        return '👥 Team Update';
      case 'team_invitation':
        return '👥 Team Invitation';
      default:
        return '📢 Notification';
    }
  }
}

/// Notification priority levels
enum NotificationPriority { low, medium, high }
