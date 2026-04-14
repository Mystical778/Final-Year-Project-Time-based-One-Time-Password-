import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/otp_service.dart';
import 'export_page.dart';
import 'manage_accounts_page.dart';
import 'appearance_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final OtpService _otpService = OtpService();
  final _supabase = Supabase.instance.client;
  int _totalAccounts = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final accounts = await _otpService.getAccounts();
      if (mounted) {
        setState(() {
          _totalAccounts = accounts.length;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getActiveSince() {
    final user = _supabase.auth.currentUser;
    if (user?.createdAt == null) return 'N/A';
    return DateFormat.yMMMd().format(DateTime.parse(user!.createdAt));
  }

  Future<void> _changePassword() async {
    final userEmail = _supabase.auth.currentUser?.email;
    if (userEmail == null) return;

    try {
      await _supabase.auth.resetPasswordForEmail(
        userEmail,
        redirectTo: 'com.chan.auth://password-reset',
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('A password reset link has been sent to your email.'),
          backgroundColor: Colors.green,
        ));
      }
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: ${e.message}'),
        ));
      }
    }
  }

  void _navigateToExportPage() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ExportPage()),
    );
  }

  void _navigateToManageAccountsPage() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ManageAccountsPage()),
    );
  }

  void _navigateToAppearancePage() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const AppearancePage()),
    );
  }

  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader('General'),
                              ListTile(
                                leading: const Icon(Icons.palette_outlined),
                                title: const Text('Appearance'),
                                subtitle: const Text('Change the app theme'),
                                onTap: _navigateToAppearancePage,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader('Account Management'),
                              ListTile(
                                leading: const Icon(Icons.person_outline),
                                title: const Text('Email Address'),
                                subtitle: Text(user?.email ?? 'N/A'),
                              ),
                              ListTile(
                                leading: const Icon(Icons.password),
                                title: const Text('Change Password'),
                                subtitle: const Text('Receive a password reset link'),
                                onTap: _changePassword,
                              ),
                              ListTile(
                                leading: const Icon(Icons.edit_document),
                                title: const Text('Manage Accounts'),
                                subtitle: const Text('Edit or delete your TOTP accounts'),
                                onTap: _navigateToManageAccountsPage,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader('App Statistics'),
                              ListTile(
                                leading: const Icon(Icons.shield_outlined),
                                title: const Text('Total Accounts Secured'),
                                subtitle: Text('$_totalAccounts accounts'),
                              ),
                              ListTile(
                                leading: const Icon(Icons.today_outlined),
                                title: const Text('Member Since'),
                                subtitle: Text(_getActiveSince()),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader('Backup and Transfer'),
                              ListTile(
                                leading: const Icon(Icons.import_export_outlined),
                                title: const Text('Export Accounts'),
                                subtitle: const Text('Generate QR codes to move accounts'),
                                onTap: _navigateToExportPage,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                      onPressed: _signOut,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade300,
                        side: BorderSide(color: Colors.red.shade300.withOpacity(0.5)),
                        minimumSize: const Size(double.infinity, 44),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
