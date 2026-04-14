import 'package:flutter/material.dart';
import '../services/otp_service.dart';

class ManualEntryDialog extends StatefulWidget {
  const ManualEntryDialog({super.key});

  @override
  State<ManualEntryDialog> createState() => _ManualEntryDialogState();
}

class _ManualEntryDialogState extends State<ManualEntryDialog> {
  final OtpService _otpService = OtpService();
  final _formKey = GlobalKey<FormState>();
  final _issuerController = TextEditingController();
  final _accountNameController = TextEditingController();
  final _secretController = TextEditingController();
  String _keyType = 'totp'; // Default to Time-based
  bool _isLoading = false;

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _isLoading = true);
      // Note: Full HOTP (counter-based) logic is not implemented yet.
      // This currently saves all keys as TOTP.
      try {
        await _otpService.addAccount(
          issuer: _issuerController.text.trim(),
          accountName: _accountNameController.text.trim(),
          secret: _secretController.text.trim(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Account added successfully!')),
          );
          Navigator.of(context).pop(true); // Return true to refresh list
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter Account Details'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _issuerController,
                decoration: const InputDecoration(labelText: 'Issuer (e.g., Google)'),
                validator: (value) => (value?.isEmpty ?? true) ? 'Please enter an issuer' : null,
              ),
              TextFormField(
                controller: _accountNameController,
                decoration: const InputDecoration(labelText: 'Account (e.g., user@example.com)'),
                validator: (value) => (value?.isEmpty ?? true) ? 'Please enter an account name' : null,
              ),
              TextFormField(
                controller: _secretController,
                decoration: const InputDecoration(labelText: 'Secret Key'),
                validator: (value) => (value?.isEmpty ?? true) ? 'Please enter the secret key' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _keyType,
                decoration: const InputDecoration(labelText: 'Type of key'),
                items: const [
                  DropdownMenuItem(
                    value: 'totp',
                    child: Text('Time-based (TOTP)'),
                  ),
                  DropdownMenuItem(
                    value: 'hotp',
                    child: Text('Counter-based (HOTP)'),
                  ),
                ],
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _keyType = newValue;
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Add'),
        ),
      ],
    );
  }
}
