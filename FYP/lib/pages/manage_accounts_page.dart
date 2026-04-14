import 'package:flutter/material.dart';
import '../services/otp_service.dart';
import 'edit_account_dialog.dart';

class ManageAccountsPage extends StatefulWidget {
  const ManageAccountsPage({super.key});

  @override
  State<ManageAccountsPage> createState() => _ManageAccountsPageState();
}

class _ManageAccountsPageState extends State<ManageAccountsPage> {
  final OtpService _otpService = OtpService();
  List<Map<String, dynamic>> _accounts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAccounts();
  }

  Future<void> _fetchAccounts() async {
    try {
      final accounts = await _otpService.getAccounts();
      if (mounted) {
        setState(() {
          _accounts = accounts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteAccount(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text('Are you sure you want to delete this account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _otpService.deleteAccount(id);
      _fetchAccounts();
    }
  }

  void _showEditAccountDialog(Map<String, dynamic> account) async {
    final result = await showDialog(
      context: context,
      builder: (context) => EditAccountDialog(account: account),
    );
    if (result == true) {
      _fetchAccounts();
    }
  }

  String _formatAccountName(Map<String, dynamic> account) {
    String accountName = account['account_name'] ?? 'Account';
    final issuer = account['issuer'] ?? '';
    final parts = accountName.split(':');

    if (parts.length > 1 && issuer.isNotEmpty && parts[0].toLowerCase() == issuer.toLowerCase()) {
      return parts.sublist(1).join(':').trim();
    }

    return accountName;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Accounts')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _accounts.isEmpty
              ? const Center(child: Text('No accounts to manage.'))
              : ListView.builder(
                  itemCount: _accounts.length,
                  itemBuilder: (context, index) {
                    final account = _accounts[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: ListTile(
                        title: Text(account['issuer'] ?? 'Unknown'),
                        subtitle: Text(_formatAccountName(account)), // Use the formatted account name
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Edit',
                              onPressed: () => _showEditAccountDialog(account),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline, color: Colors.red.shade300),
                              tooltip: 'Delete',
                              onPressed: () => _deleteAccount(account['id']),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
