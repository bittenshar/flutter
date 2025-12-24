import 'package:flutter/material.dart';
import 'package:talent/features/shared/widgets/section_header.dart';

class WorkerCommunicationsScreen extends StatefulWidget {
  const WorkerCommunicationsScreen({super.key});

  @override
  State<WorkerCommunicationsScreen> createState() =>
      _WorkerCommunicationsScreenState();
}

class _WorkerCommunicationsScreenState
    extends State<WorkerCommunicationsScreen> {
  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        // Notifications and conversations are loaded automatically
        // via the CommonAppState initialization
      },
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          SectionHeader(
            title: 'Notifications',
            subtitle:
                'System alerts, application updates, and schedule changes',
            style: TextStyle(fontSize: 10),
          ),
          SizedBox(height: 16),
          Text('Notifications will appear here.'),
          SizedBox(height: 24),
          SectionHeader(
            title: 'Inbox',
            subtitle: 'Keep conversations going with employers',
            style: TextStyle(fontSize: 10),
          ),
          SizedBox(height: 16),
          Text(
            'No conversations yet. Apply to jobs to open chat threads.',
          ),
        ],
      ),
    );
  }
}
