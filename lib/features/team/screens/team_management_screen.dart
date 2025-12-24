// ignore_for_file: use_build_context_synchronously, avoid_print

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../../core/models/business.dart';
import '../../../features/employer/employee/employer_app_state.dart';
import '../../../services/auth_token_manager.dart';
import '../services/team_invitation_service.dart';
import '../widgets/invite_team_member_dialog.dart';

class TeamManagementScreen extends StatefulWidget {
  const TeamManagementScreen({super.key});

  @override
  State<TeamManagementScreen> createState() => _TeamManagementScreenState();
}

class _TeamManagementScreenState extends State<TeamManagementScreen> {
  final TeamInvitationService _service = TeamInvitationService();
  List<Map<String, dynamic>> _teamMembers = [];
  List<Business> _businesses = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBusinesses();
      final state = context.read<EmployerAppState>();
      final currentUser = state.currentUser;

      if (currentUser != null && currentUser.selectedBusinessId != null) {
        _loadTeamMembers(currentUser.selectedBusinessId!);
      }
    });
  }

  bool _isBusinessOwner(String businessId) {
    final currentUser = context.read<EmployerAppState>().currentUser;
    if (currentUser == null) return false;

    // Check if the businessId matches any owned business
    final isOwner = currentUser.ownedBusinesses.any((b) {
      // Try exact match
      if (b.businessId == businessId) return true;
      // Try matching against the loaded businesses by name or other properties
      // This provides a fallback in case the ID format differs
      return false;
    });

    print('🔍 Ownership check: businessId=$businessId, isOwner=$isOwner');
    print(
        '   ownedBusinesses: ${currentUser.ownedBusinesses.map((b) => b.businessId).toList()}');

    return isOwner;
  }

  Future<void> _loadBusinesses() async {
    try {
      print('🔄 Loading businesses from API...');
      final authTokenManager = AuthTokenManager();
      final token = await authTokenManager.getToken();
      if (token == null) {
        print('❌ No token available');
        return;
      }

      final url = Uri.parse('https://lovy-dusky.vercel.app/api/businesses');
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        final businessesData = jsonResponse['data'] as List<dynamic>? ?? [];

        final businesses = businessesData
            .map((b) => Business.fromJson(b as Map<String, dynamic>))
            .toList();

        setState(() {
          _businesses = businesses;
        });
        print('✅ Loaded ${businesses.length} businesses');
      } else {
        print('❌ Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e, stack) {
      print('💥 Error loading businesses: $e');
      print('📋 Stack trace: $stack');
    }
  }

  Future<void> _loadTeamMembers(String businessId) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final members = await _service.getTeamMembers(businessId: businessId);
      if (!mounted) return;

      setState(() {
        _teamMembers = members;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading team members: $e')),
      );
    }
  }

  Future<void> _handleInvitation(Map<String, dynamic> result) async {
    final businessId = result['businessId'] as String;

    // Debug logging for ownership check
    final currentUser = context.read<EmployerAppState>().currentUser;
    print('📋 Invitation attempt:');
    print('   - Business ID from form: $businessId');
    print('   - Current user: ${currentUser?.email}');
    print(
        '   - Owned businesses: ${currentUser?.ownedBusinesses.map((b) => b.businessId).toList()}');

    // Check permission: only owners can invite members
    if (!_isBusinessOwner(businessId)) {
      print('❌ User is not owner of business $businessId');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Only business owners can invite team members')),
      );
      return;
    }

    print('✅ User is owner, proceeding with invitation');

    try {
      await _service.inviteTeamMember(
        businessId: result['businessId'] as String,
        email: result['email'] as String,
        role: (result['role'] as String?) ?? 'staff',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Team member invited successfully')),
      );

      final state = context.read<EmployerAppState>();
      if (state.currentUser?.selectedBusinessId != null) {
        await _loadTeamMembers(state.currentUser!.selectedBusinessId!);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _removeTeamMember(String memberId) async {
    final state = context.read<EmployerAppState>();
    final businessId = state.currentUser?.selectedBusinessId;
    if (businessId == null) return;

    // Check permission: only owners can remove members
    if (!_isBusinessOwner(businessId)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Only business owners can remove team members')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Team Member'),
        content: const Text('Are you sure you want to remove this member?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.removeTeamMember(
        businessId: state.currentUser!.selectedBusinessId!,
        memberId: memberId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Team member removed successfully')),
      );

      await _loadTeamMembers(state.currentUser!.selectedBusinessId!);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Management'),
      ),
      body: Column(
        children: [
          Consumer<EmployerAppState>(
            builder: (context, state, _) {
              final selectedBusinessId = state.currentUser?.selectedBusinessId;

              if (_businesses.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No businesses available'),
                );
              }

              return Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  value: selectedBusinessId != null &&
                          _businesses.any((b) => b.id == selectedBusinessId)
                      ? selectedBusinessId
                      : (_businesses.isNotEmpty ? _businesses.first.id : null),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: _businesses.map((b) {
                    return DropdownMenuItem<String>(
                      value: b.id,
                      child: Text(b.name),
                    );
                  }).toList(),
                  onChanged: (id) {
                    if (id == null) return;

                    // Update the selected business in state
                    final currentUser = state.currentUser;
                    if (currentUser != null) {
                      final updatedUser =
                          currentUser.copyWith(selectedBusinessId: id);
                      state.service.updateCurrentUser(updatedUser);
                    }

                    // Load team members for new business
                    _loadTeamMembers(id);
                  },
                ),
              );
            },
          ),
          Expanded(child: _buildTeamMembersList()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          print('✅ FAB onPressed called');
          print(
              '📊 Opening InviteTeamMemberDialog with ${_businesses.length} businesses');

          final result = await showDialog<Map<String, dynamic>>(
            context: context,
            barrierDismissible: true,
            builder: (dialogContext) {
              print('🔨 Building InviteTeamMemberDialog');
              return InviteTeamMemberDialog(businesses: _businesses);
            },
          );

          print('🔄 Dialog returned with result: $result');
          if (result != null) {
            await _handleInvitation(result);
          }
        },
        tooltip: 'Invite team member',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildTeamMembersList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Text('Error: $_error'),
      );
    }

    if (_teamMembers.isEmpty) {
      return const Center(
        child: Text('No team members yet'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _teamMembers.length,
      itemBuilder: (context, index) {
        final member = _teamMembers[index];
        final user = member['user'] as Map<String, dynamic>?;

        final firstName = (user?['firstName'] as String?) ?? '';
        final lastName = (user?['lastName'] as String?) ?? '';
        final name = firstName.isNotEmpty
            ? '$firstName $lastName'
            : (member['name'] as String?) ?? 'Unknown';
        final email = (member['email'] as String?) ?? '';
        final memberId = member['_id'] as String;

        return Consumer<EmployerAppState>(
          builder: (context, state, _) {
            final businessId = state.currentUser?.selectedBusinessId;
            final isOwner = businessId != null && _isBusinessOwner(businessId);

            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
                ),
                title: Text(name),
                subtitle: Text(email),
                trailing: isOwner
                    ? PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'remove') {
                            _removeTeamMember(memberId);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'remove',
                            child: Text('Remove'),
                          ),
                        ],
                      )
                    : null,
              ),
            );
          },
        );
      },
    );
  }
}
