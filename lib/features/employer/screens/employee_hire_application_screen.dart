// ignore_for_file: use_build_context_synchronously, avoid_print, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:talent/core/models/application.dart';
import 'package:talent/core/models/enums.dart';
import 'package:talent/core/utils/image_url_optimizer.dart';
import 'package:talent/features/employer/employee/employer_app_state.dart';
import 'package:talent/features/employer/screens/employer_worker_profile_screen.dart';
import 'package:talent/features/shared/widgets/business_logo_avatar.dart';

class EmployeeHireApplicationScreen extends StatefulWidget {
  const EmployeeHireApplicationScreen({super.key});

  @override
  State<EmployeeHireApplicationScreen> createState() =>
      _EmployeeHireApplicationScreenState();
}

class _EmployerCandidatesScreen extends StatelessWidget {
  const _EmployerCandidatesScreen();

  @override
  Widget build(BuildContext context) {
    return const EmployeeHireApplicationScreen();
  }
}

class _EmployeeHireApplicationScreenState
    extends State<EmployeeHireApplicationScreen> {
  ApplicationStatus? _statusFilter;
  bool _loading = false;
  final Set<String> _updatingApplicationIds =
      {}; // Track applications being updated

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadApplications();
      }
    });
  }

  Future<void> _loadApplications() async {
    final appState = context.read<EmployerAppState>();
    setState(() => _loading = true);
    try {
      // Don't filter by businessId - let backend return all accessible businesses
      // This prevents 403 Forbidden errors when business access isn't set up
      print('📱 Loading employer applications...');
      await appState.refreshEmployerApplications(
        status: _statusFilter,
      );
      print('✅ Applications loaded successfully: ${appState.employerApplications.length} found');
    } catch (e) {
      print('❌ Error loading applications: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _updateFilter(ApplicationStatus? status) {
    setState(() => _statusFilter = status);
    _loadApplications();
  }

  String _getStatusLabel(ApplicationStatus s) {
    switch (s) {
      case ApplicationStatus.hired:
        return 'Hired';
      case ApplicationStatus.rejected:
        return 'Rejected';
      case ApplicationStatus.pending:
        return 'Pending review';
      case ApplicationStatus.withdrawn:
        return 'Withdrawn';
    }
  }

  Future<void> _updateApplicationStatus(
    BuildContext context,
    Application application,
    ApplicationStatus status,
    String action,
  ) async {
    // Prevent duplicate API calls for same application
    if (_updatingApplicationIds.contains(application.id)) {
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm $action'),
        content: Text(
          'Are you sure you want to $action ${application.workerName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Mark as updating to prevent duplicate calls
    setState(() {
      _updatingApplicationIds.add(application.id);
    });

    try {
      // Show loading
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${action}ing application...')),
        );
      }

      // Call API
      final appState = context.read<EmployerAppState>();
      await appState.service.employer.updateEmployerApplicationStatus(
        applicationId: application.id,
        status: status,
      );

      // Show success
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Application ${status.name}! ${application.workerName} has been ${status.name}.',
            ),
            backgroundColor: status == ApplicationStatus.hired
                ? Colors.green
                : Colors.orange,
          ),
        );

        // Refresh applications list ONLY after successful update
        final appState = context.read<EmployerAppState>();
        await appState.refreshEmployerApplications(
          status: _statusFilter,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // Remove from updating set to allow future updates
      setState(() {
        _updatingApplicationIds.remove(application.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final applications = context.watch<EmployerAppState>().employerApplications;
    final error = context.watch<EmployerAppState>().employerApplicationsError;

    final filtered = _statusFilter == null
        ? applications
        : applications.where((a) => a.status == _statusFilter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Applicants')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          /// FILTER CHIPS
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _statusFilter == null,
                onSelected: (_) => _updateFilter(null),
              ),
              ...ApplicationStatus.values
                  .where((s) => s != ApplicationStatus.withdrawn)
                  .map(
                    (s) => ChoiceChip(
                      label: Text(_getStatusLabel(s)),
                      selected: _statusFilter == s,
                      onSelected: (_) => _updateFilter(s),
                    ),
                  ),
            ],
          ),

          const SizedBox(height: 16),

          // Loading indicator
          if (_loading) const LinearProgressIndicator(),
          const SizedBox(height: 16),

          // Error handling
          if (error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Text(
                  error,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          // Empty state
          else if (filtered.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.person_search_outlined, size: 48),
                    const SizedBox(height: 12),
                    const Text('No applicants found.'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadApplications,
                      child: const Text('Refresh'),
                    ),
                  ],
                ),
              ),
            )
          // Application list
          else
            Column(
              children: filtered
                  .map((app) => _ApplicationCard(
                        application: app,
                        statusFilter: _statusFilter,
                        updatingApplicationIds: _updatingApplicationIds,
                        onUpdateStatus: _updateApplicationStatus,
                      ))
                  .toList(),
            ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// ================= CARD =================

class _ApplicationCard extends StatelessWidget {
  final Application application;
  final ApplicationStatus? statusFilter;
  final Set<String> updatingApplicationIds;
  final Function(BuildContext, Application, ApplicationStatus, String)
      onUpdateStatus;

  const _ApplicationCard({
    required this.application,
    required this.statusFilter,
    required this.updatingApplicationIds,
    required this.onUpdateStatus,
  });

  void _rejectApplication(BuildContext context) {
    onUpdateStatus(context, application, ApplicationStatus.rejected, 'Reject');
  }

  void _hireApplication(BuildContext context) {
    onUpdateStatus(context, application, ApplicationStatus.hired, 'Hire');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final submitted = DateFormat.yMMMd().format(application.submittedAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Application',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                statusChip(application.status, context),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BusinessLogoAvatar(
                  logoUrl: application.job!.businessLogoSmall ??
                      application.job!.businessLogoSmall ??
                      application.job!.businessLogoSmall,
                  name: application.job!.businessName.isNotEmpty
                      ? application.job!.businessName
                      : application.job!.title,
                  size: 40,
                  imageContext: ImageContext.jobList,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        application.job!.title,
                        style: theme.textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (application.job!.businessName.isNotEmpty)
                        Text(
                          application.job!.businessName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _info(Icons.calendar_today, 'Submitted $submitted'),
            _info(Icons.attach_money, '₹${application.job?.hourlyRate}/hour'),
            _info(Icons.location_on_outlined, application.job!.businessAddress),
            const SizedBox(height: 8),
            urgencyChip(application.job!.urgency),
            const SizedBox(height: 12),
            Text(application.note ?? 'No cover note provided.'),
            const SizedBox(height: 16),
            if (application.status == ApplicationStatus.pending)
              Wrap(
                spacing: 12,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EmployerWorkerProfileScreen(
                            application: application,
                          ),
                        ),
                      );
                    },
                    child: const Text('View Worker'),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      _rejectApplication(context);
                    },
                    child: const Text('Reject'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      _hireApplication(context);
                    },
                    child: const Text('Hire'),
                  ),
                ],
              )
            else
              Wrap(
                spacing: 12,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EmployerWorkerProfileScreen(
                            application: application,
                          ),
                        ),
                      );
                    },
                    child: const Text('View Worker'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// ================= HELPERS =================

Widget statusChip(ApplicationStatus status, BuildContext context) {
  final theme = Theme.of(context);

  final config = {
    ApplicationStatus.pending: (
      label: 'Pending review',
      color: theme.colorScheme.primary,
      icon: Icons.hourglass_top,
    ),
    ApplicationStatus.hired: (
      label: 'Hired',
      color: Colors.green,
      icon: Icons.check_circle,
    ),
    ApplicationStatus.rejected: (
      label: 'Rejected',
      color: theme.colorScheme.error,
      icon: Icons.cancel,
    )
  }[status]!;

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: config.color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(config.icon, size: 14, color: config.color),
        const SizedBox(width: 6),
        Text(
          config.label,
          style: TextStyle(
            color: config.color,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
}

Widget urgencyChip(String urgency) {
  final level = urgency.toLowerCase();

  late final Color bg;
  late final Color fg;
  late final IconData icon;

  switch (level) {
    case 'high':
      bg = Colors.red.shade100;
      fg = Colors.red.shade800;
      icon = Icons.priority_high;
      break;
    case 'medium':
      bg = Colors.orange.shade100;
      fg = Colors.orange.shade800;
      icon = Icons.schedule;
      break;
    default:
      bg = Colors.green.shade100;
      fg = Colors.green.shade800;
      icon = Icons.low_priority;
  }

  return Chip(
    avatar: Icon(icon, size: 14, color: fg),
    label: Text(
      '${level[0].toUpperCase()}${level.substring(1)} priority',
      style: TextStyle(
        color: fg,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
    ),
    backgroundColor: bg,
    side: BorderSide(color: fg.withOpacity(0.25)),
    visualDensity: VisualDensity.compact,
  );
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onRetry;
  const _EmptyState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.assignment_outlined, size: 48),
            const SizedBox(height: 12),
            const Text('You have not applied to any jobs yet.'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
