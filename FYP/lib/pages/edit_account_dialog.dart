import 'package:flutter/material.dart';
import '../services/otp_service.dart';

class EditAccountDialog extends StatefulWidget {
  final Map<String, dynamic> account;

  const EditAccountDialog({super.key, required this.account});

  @override
  State<EditAccountDialog> createState() => _EditAccountDialogState();
}

class _EditAccountDialogState extends State<EditAccountDialog> {
  final OtpService _otpService = OtpService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _issuerController;
  late final TextEditingController _accountNameController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _issuerController = TextEditingController(text: widget.account['issuer']);
    _accountNameController = TextEditingController(text: widget.account['account_name']);
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _isLoading = true);
      try {
        // Note: We need to add an `updateAccount` method to OtpService
        await _otpService.updateAccount(
          id: widget.account['id'],
          issuer: _issuerController.text.trim(),
          accountName: _accountNameController.text.trim(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Account updated successfully!')),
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
      title: const Text('Edit Account'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _issuerController,
                decoration: const InputDecoration(labelText: 'Issuer'),
                validator: (value) => (value?.isEmpty ?? true) ? 'Please enter an issuer' : null,
              ),
              TextFormField(
                controller: _accountNameController,
                decoration: const InputDecoration(labelText: 'Account Name'),
                validator: (value) => (value?.isEmpty ?? true) ? 'Please enter an account name' : null,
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
          child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save'),
        ),
      ],
    );
  }
}
