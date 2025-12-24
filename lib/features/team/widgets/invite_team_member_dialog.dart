import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/business.dart';
import '../../../features/employer/employee/employer_app_state.dart';

class InviteTeamMemberDialog extends StatefulWidget {
  final List<Business> businesses;

  const InviteTeamMemberDialog({super.key, required this.businesses});

  @override
  State<InviteTeamMemberDialog> createState() => _InviteTeamMemberDialogState();
}

class _InviteTeamMemberDialogState extends State<InviteTeamMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  String _email = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Invite Team Member'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => _email = v,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Enter an email';
                  }

                  final regex = RegExp(
                      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

                  if (!regex.hasMatch(value)) {
                    return 'Invalid email';
                  }

                  final user = context.read<EmployerAppState>().currentUser;

                  if (value.toLowerCase() == user?.email.toLowerCase()) {
                    return 'You cannot invite yourself';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              Consumer<EmployerAppState>(
                builder: (context, state, _) {
                  final businessId = state.currentUser?.selectedBusinessId;

                  // If no business ID selected, try to select the first available business
                  final effectiveBusinessId = businessId ??
                      (widget.businesses.isNotEmpty
                          ? widget.businesses[0].id
                          : null);

                  if (widget.businesses.isEmpty ||
                      effectiveBusinessId == null) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'No Business Available',
                            style: TextStyle(fontSize: 15, color: Colors.red),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Please create a business first',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    );
                  }

                  final business = widget.businesses.firstWhere(
                    (b) => b.id == effectiveBusinessId,
                    orElse: () => widget.businesses[0],
                  );

                  return GestureDetector(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'To change the business, use the dropdown in Team Management screen',
                          ),
                          duration: Duration(seconds: 3),
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        business.name,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final state = context.read<EmployerAppState>();
              final businessId = state.currentUser?.selectedBusinessId;

              // Use selected business ID, or fall back to first business
              final effectiveBusinessId = businessId ??
                  (widget.businesses.isNotEmpty
                      ? widget.businesses[0].id
                      : null);

              if (effectiveBusinessId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No business available')),
                );
                return;
              }

              Navigator.pop(context, {
                'email': _email.trim(),
                'businessId': effectiveBusinessId,
                'role': 'staff',
              });
            }
          },
          child: const Text('Send Invitation'),
        ),
      ],
    );
  }
}
