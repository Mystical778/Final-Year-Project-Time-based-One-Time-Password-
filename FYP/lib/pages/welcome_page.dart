import 'package:flutter/material.dart';
import 'auth_gate.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: GestureDetector(
          onTap: () {
            // Navigate to the AuthGate when the icon is tapped
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const AuthGate()),
            );
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Display the icon
              Image.asset(
                'assets/icon/icon.png',
                width: 150,
                height: 150,
              ),
              const SizedBox(height: 20),
              const Text(
                'Tap icon to enter',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
