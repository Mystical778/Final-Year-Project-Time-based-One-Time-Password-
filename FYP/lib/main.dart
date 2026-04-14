import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_config.dart';
import 'pages/welcome_page.dart';
import 'pages/auth_gate.dart';
import 'pages/login_page.dart';
import 'pages/reset_password_page.dart';
import 'services/theme_manager.dart';
import 'services/biometric_service.dart';

Future<void> main() async {
  await AppConfig.initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  bool _isAppInactive = false;
  bool _isLocked = false;
  final BiometricService _biometricService = BiometricService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkInitialLock();
  }

  Future<void> _checkInitialLock() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) {
      setState(() {
        _isLocked = true;
      });
      _authenticate();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final session = Supabase.instance.client.auth.currentSession;
    
    setState(() {
      _isAppInactive = state == AppLifecycleState.paused || state == AppLifecycleState.inactive;
      
      if (session != null) {
        if (state == AppLifecycleState.paused) {
          _isLocked = true;
        }
        
        if (state == AppLifecycleState.resumed && _isLocked) {
          _authenticate();
        }
      } else {
        _isLocked = false;
      }
    });
  }

  Future<void> _authenticate() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      setState(() => _isLocked = false);
      return;
    }

    final authenticated = await _biometricService.authenticate();
    if (authenticated) {
      setState(() {
        _isLocked = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeManager(),
      child: Consumer<ThemeManager>(
        builder: (context, themeManager, child) {
          final baseLightTheme = ThemeData.from(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.light),
            useMaterial3: true,
          );

          final baseDarkTheme = ThemeData.from(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark),
            useMaterial3: true,
          );

          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Chan Authenticator',
            theme: baseLightTheme.copyWith(
              scaffoldBackgroundColor: Colors.grey[50],
            ),
            darkTheme: baseDarkTheme.copyWith(
              scaffoldBackgroundColor: const Color(0xFF100F14),
            ),
            themeMode: themeManager.themeMode,
            builder: (context, child) {
              if (_isAppInactive && !_isLocked) {
                return Scaffold(
                  body: Container(color: Theme.of(context).scaffoldBackgroundColor),
                );
              }

              if (_isLocked) {
                return Scaffold(
                  body: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock_outline, size: 80, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 24),
                          const Text('Secure Access', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          const Text('Please verify your identity', style: TextStyle(color: Colors.grey)),
                          const SizedBox(height: 32),
                          ElevatedButton.icon(
                            onPressed: _authenticate,
                            icon: const Icon(Icons.fingerprint),
                            label: const Text('Unlock'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }
              
              return child ?? const SizedBox.shrink();
            },
            initialRoute: '/',
            routes: {
              '/': (context) => const WelcomePage(),
              '/auth': (context) => const AuthGate(),
              '/login': (context) => const LoginPage(),
              '/password-reset': (context) => const ResetPasswordPage(),
            },
          );
        },
      ),
    );
  }
}
