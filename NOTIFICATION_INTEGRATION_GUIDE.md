// INTEGRATION GUIDE: Notification Router in Main App

// In your main.dart or app.dart, initialize the notification router with navigation callbacks:

/*

import 'package:talent/firebase_msg.dart';
import 'package:talent/services/notification_router_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize FCM and notifications
  final firebaseMsg = FirebaseMsg();
  await firebaseMsg.initFCM();
  
  // Initialize notification router with navigation callbacks
  NotificationRouterService().initialize(
    navigateToChat: (conversationId) {
      // Navigate to messaging screen with specific conversation
      // Example: navigatorKey.currentState?.pushNamed(
      //   '/messages',
      //   arguments: {'conversationId': conversationId},
      // );
      debugPrint('🔗 Navigate to chat: $conversationId');
    },
    
    navigateToJobDetails: (jobId) {
      // Navigate to job details screen
      // Example: navigatorKey.currentState?.pushNamed(
      //   '/job-details',
      //   arguments: {'jobId': jobId},
      // );
      debugPrint('🔗 Navigate to job: $jobId');
    },
    
    navigateToApplicationDetails: (applicationId) {
      // Navigate to application details screen
      // Example: navigatorKey.currentState?.pushNamed(
      //   '/application-details',
      //   arguments: {'applicationId': applicationId},
      // );
      debugPrint('🔗 Navigate to application: $applicationId');
    },
    
    navigateToApplicationsList: (jobId) {
      // Navigate to applications list for a job
      // Example: navigatorKey.currentState?.pushNamed(
      //   '/job-applications',
      //   arguments: {'jobId': jobId},
      // );
      debugPrint('🔗 Navigate to job applications: $jobId');
    },
    
    navigateToTeamDetails: (teamId) {
      // Navigate to team details screen
      // Example: navigatorKey.currentState?.pushNamed(
      //   '/team-details',
      //   arguments: {'teamId': teamId},
      // );
      debugPrint('🔗 Navigate to team: $teamId');
    },
    
    navigateToMessaging: () {
      // Navigate to messaging/conversations screen
      // Example: navigatorKey.currentState?.pushNamed('/messages');
      debugPrint('🔗 Navigate to messaging');
    },
    
    navigateToHome: () {
      // Navigate to home screen
      // Example: navigatorKey.currentState?.pushNamed('/');
      debugPrint('🔗 Navigate to home');
    },
  );
  
  runApp(const MyApp());
}

*/

// NOTIFICATION TYPES AND PAYLOADS:

/*

1. NEW MESSAGE / CHAT
   Type: 'new_message' or 'chat'
   Required Fields:
   - type: 'new_message'
   - conversationId: <conversation_id>
   - senderId: <sender_user_id>
   
   Example Payload:
   {
     "type": "new_message",
     "conversationId": "507f1f77bcf86cd799439011",
     "senderId": "507f1f77bcf86cd799439012",
     "messagePreview": "Hello, how are you?"
   }

2. JOB CREATED / NEW JOB
   Type: 'job_created' or 'new_job'
   Required Fields:
   - type: 'job_created'
   - jobId: <job_id>
   
   Example Payload:
   {
     "type": "job_created",
     "jobId": "507f1f77bcf86cd799439011",
     "jobTitle": "Senior Developer"
   }

3. JOB APPLICATION / APPLICATION UPDATE
   Type: 'job_application' or 'application_status'
   Required Fields:
   - type: 'job_application'
   - applicationId: <application_id> (optional)
   - jobId: <job_id> (required if applicationId not provided)
   
   Example Payload:
   {
     "type": "job_application",
     "applicationId": "507f1f77bcf86cd799439011",
     "jobId": "507f1f77bcf86cd799439012",
     "status": "accepted"
   }

4. TEAM UPDATE / TEAM INVITATION
   Type: 'team_update' or 'team_invitation'
   Required Fields:
   - type: 'team_update'
   - teamId: <team_id>
   
   Example Payload:
   {
     "type": "team_update",
     "teamId": "507f1f77bcf86cd799439011",
     "action": "member_joined"
   }

*/

// BACKEND IMPLEMENTATION:

/*
When sending notifications from backend, include these data fields:

Job Creation Notification:
  POST /api/conversations/{conversationId}/messages
  Backend will trigger:
  - Notification type: 'new_message'
  - Data: { type: 'new_message', conversationId, senderId, ... }

Job Application Notification:
  POST /api/jobs/{jobId}/applications/{applicationId}
  Backend should include:
  - Notification type: 'job_application'
  - Data: { type: 'job_application', applicationId, jobId, ... }

Job Created Notification:
  POST /api/jobs
  Backend should include:
  - Notification type: 'job_created'
  - Data: { type: 'job_created', jobId, ... }

Team Update Notification:
  POST /api/team/{teamId}/members
  Backend should include:
  - Notification type: 'team_update'
  - Data: { type: 'team_update', teamId, ... }
*/

// TESTING NOTIFICATIONS:

/*
Test by sending notifications from backend:

1. Messages:
   curl -X POST http://localhost:3000/api/notifications/send \
     -H "Content-Type: application/json" \
     -d '{
       "fcmToken": "YOUR_DEVICE_FCM_TOKEN",
       "title": "New Message",
       "body": "Hello from backend",
       "data": {
         "type": "new_message",
         "conversationId": "507f1f77bcf86cd799439011",
         "senderId": "507f1f77bcf86cd799439012"
       }
     }'

2. Job Created:
   curl -X POST http://localhost:3000/api/notifications/send \
     -H "Content-Type: application/json" \
     -d '{
       "fcmToken": "YOUR_DEVICE_FCM_TOKEN",
       "title": "New Job Posted",
       "body": "Senior Developer position available",
       "data": {
         "type": "job_created",
         "jobId": "507f1f77bcf86cd799439011"
       }
     }'

3. Job Application:
   curl -X POST http://localhost:3000/api/notifications/send \
     -H "Content-Type: application/json" \
     -d '{
       "fcmToken": "YOUR_DEVICE_FCM_TOKEN",
       "title": "Application Status Update",
       "body": "Your application has been accepted",
       "data": {
         "type": "job_application",
         "applicationId": "507f1f77bcf86cd799439011",
         "jobId": "507f1f77bcf86cd799439012"
       }
     }'
*/

// DEBUGGING:

/*
Enable debug logs in terminal to see notification flow:

Foreground: 📲 [NOTIF]
Background: 🌙 [BG-MSG]
Local Notifications: 🔗 [LOCAL-NOTIF]
Router: 🔗 [NOTIF-ROUTER]
FCM Token: 🔔 [FCM]

Look for these in your Flutter logs to verify:
✅ [NOTIF] Notification displayed successfully
→ 💬 [NOTIF-ROUTER] Routing to chat
→ 💼 [NOTIF-ROUTER] Routing to job details
→ 📋 [NOTIF-ROUTER] Routing to application
→ 👥 [NOTIF-ROUTER] Routing to team
*/
