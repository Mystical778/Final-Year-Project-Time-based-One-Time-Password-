import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_page.dart';
import 'home_page.dart';
import 'reset_password_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        // Just while we wait for the initial auth state
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!;
        final session = data.session;

        // Diagnostic Print Statement
        print('AuthGate received event: ${data.event}');

        // This event is triggered when the user clicks the password reset link
        if (data.event == AuthChangeEvent.passwordRecovery) {
          print('Navigating to ResetPasswordPage...');
          
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const ResetPasswordPage()),
            );
          });
          
          return const Scaffold(body: Center(child: Text('Redirecting to password reset...')));
        }

        if (session != null) {
          print('Session found, showing HomePage.');
          return const HomePage();
        } else {
          print('No session, showing LoginPage.');
          return const LoginPage();
        }
      },
    );
  }
}
