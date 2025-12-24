# Team Management - Clean Structure

## Production Files

### 1. **invite_team_member_dialog.dart** ✅
- **Purpose**: MVP dialog to invite team members
- **Features**:
  - Email input with validation
  - Business selection dropdown
  - No role selection (fixed to 'staff')
  - Returns: `{email, businessId, role: 'staff'}`
- **Usage**: Called from `team_management_screen.dart`

### 2. **team_invitation_service.dart** ✅
- **Purpose**: API service for team operations
- **Methods**:
  - `inviteTeamMember()` - Send invitation to user
  - `getTeamMembers()` - Get team members for business
  - `getMyAccess()` - Get user's granted access
  - `removeTeamMember()` - Remove team member
  - `updateTeamMemberAccess()` - Update permissions
  - `getTeamNotifications()` - Get team notifications
  - `markNotificationRead()` - Mark notification as read
- **Endpoint**: `https://lovy-dusky.vercel.app/api/`

### 3. **team_management_screen.dart** ✅
- **Purpose**: Main team management UI
- **Features**:
  - Two tabs: "My Team" and "My Access"
  - Displays team members list
  - Shows access records
  - Can invite new members
  - Can edit/remove team members
  - Auto-refreshes data

### 4. **edit_access_dialog.dart** ✅
- **Purpose**: Edit existing team member access
- **Features**:
  - Role selection
  - Permission management (fine-grained)
  - Expiration date setting
  - Status management

### 5. **grant_access_dialog.dart** ✅
- **Purpose**: Grant access to new team members
- **Features**:
  - User search
  - Access level selection
  - Permission matrix
  - Access scope selection

## Test/Debug Files (DELETE)

### ❌ team_api_test_page copy.dart
- Old debugging page
- Redundant with production flow
- Should be deleted

### ❌ token_cache_test_page.dart
- Token caching test page
- Only for debugging
- Should be deleted

### ❌ direct_team_test_service.dart
- Direct API test service
- Can be kept for debugging but not imported in production

## Import Paths

```dart
// Production imports
import 'package:talent/features/team/widgets/invite_team_member_dialog.dart';
import 'package:talent/features/team/widgets/edit_access_dialog.dart';
import 'package:talent/features/team/widgets/grant_access_dialog.dart';
import 'package:talent/features/team/services/team_invitation_service.dart';
import 'package:talent/features/team/screens/team_management_screen.dart';
```

## Full Flow

```
1. User opens Team Management Screen
   ↓
2. Clicks "Invite Team Member" button
   ↓
3. InviteTeamMemberDialog opens
   - User enters: email + selects business
   ↓
4. Dialog returns: {email, businessId, role: 'staff'}
   ↓
5. team_management_screen.dart.then() captures result
   ↓
6. Calls TeamInvitationService.inviteTeamMember()
   - POST /businesses/{businessId}/team-members
   - Payload: {email, role: 'staff'}
   ↓
7. Shows success/error snackbar
   ↓
8. Refreshes team data in UI
   ↓
9. Team member appears in "My Team" list
```

## API Endpoints Used

- **POST** `/businesses/{businessId}/team-members` - Invite member
- **GET** `/businesses/{businessId}/team-members` - Get team members
- **PATCH** `/businesses/{businessId}/team-members/{memberId}` - Update member
- **DELETE** `/businesses/{businessId}/team-members/{memberId}` - Remove member
- **GET** `/team/my-access` - Get user's access
- **GET** `/team/my-team` - Get user's team
- **GET** `/team/notifications` - Get notifications
- **PATCH** `/team/notifications/{id}/read` - Mark as read

## Status: ✅ PRODUCTION READY
All critical flows are connected and working. Test pages can be deleted.
