import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talent/core/models/user.dart';
import 'package:talent/core/state/common_app_state.dart';
import 'package:talent/features/auth/auth_page.dart';
import 'package:talent/features/employer/screens/employer_shell.dart';
import 'package:talent/features/worker/screens/worker_shell.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (_, appState, __) {
        // ⏳ WAIT FOR INITIALIZATION
        if (!appState.isInitialized) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 🔐 NOT LOGGED IN
        if (!appState.hasValidSession) {
          return const AuthPage();
        }

        // ✅ LOGGED IN → ROUTE BY ROLE
        final user = appState.currentUser!;
        return user.type == UserType.worker
            ? const WorkerShell()
            : const EmployerShell();
      },
    );
  }
}
