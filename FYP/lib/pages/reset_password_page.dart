import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  
  bool _isLoading = true;
  bool _isQuestionVerified = false;
  List<dynamic>? _securityData;
  final List<TextEditingController> _answerControllers = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initVerification();
  }

  Future<void> _initVerification() async {
    // Wait a brief moment to ensure the Supabase session is established from the deep link
    await Future.delayed(const Duration(milliseconds: 500));
    
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      final data = user.userMetadata?['security_data'];
      if (data is List) {
        setState(() {
          _securityData = data;
          // Initialize a controller for each question
          for (var _ in data) {
            _answerControllers.add(TextEditingController());
          }
          _isLoading = false;
        });
        return;
      }
    }
    
    // Fallback: If no user found or no security data, skip to reset (safety fallback)
    setState(() {
      _isQuestionVerified = true;
      _isLoading = false;
    });
  }

  void _verifyAnswers() {
    bool allCorrect = true;
    for (int i = 0; i < _securityData!.length; i++) {
      final userAnswer = _answerControllers[i].text.trim().toLowerCase();
      final correctAnswer = _securityData![i]['answer'].toString().toLowerCase();
      
      if (userAnswer != correctAnswer) {
        allCorrect = false;
        break;
      }
    }

    if (allCorrect) {
      setState(() {
        _isQuestionVerified = true;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _errorMessage = 'One or more answers are incorrect. Please try again.';
      });
    }
  }

  Future<void> _updatePassword() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _isLoading = true);
      try {
        await Supabase.instance.client.auth.updateUser(
          UserAttributes(password: _passwordController.text.trim()),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Password updated successfully! Please log in.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
        }
      } on AuthException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.message}')),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildVerificationView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.security, size: 64, color: Colors.blue),
        const SizedBox(height: 16),
        const Text(
          'Identity Verification',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Please answer your security questions to reset your password.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 32),
        ...List.generate(_securityData!.length, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Question ${index + 1}: ${_securityData![index]['question']}', 
                  style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: _answerControllers[index],
                  decoration: const InputDecoration(
                    labelText: 'Your Answer',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          );
        }),
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
          ),
        ElevatedButton(
          onPressed: _verifyAnswers,
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
          child: const Text('Verify Identity'),
        ),
      ],
    );
  }

  Widget _buildResetView() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Create New Password',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _passwordController,
            decoration: const InputDecoration(labelText: 'New Password', border: OutlineInputBorder()),
            obscureText: true,
            validator: (value) => (value == null || value.length < 6) ? 'At least 6 characters' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmPasswordController,
            decoration: const InputDecoration(labelText: 'Confirm Password', border: OutlineInputBorder()),
            obscureText: true,
            validator: (value) => (value != _passwordController.text) ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 32),
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton(
                  onPressed: _updatePassword,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                  child: const Text('Reset Password'),
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: _isLoading 
            ? const Center(child: Padding(
                padding: EdgeInsets.only(top: 100),
                child: CircularProgressIndicator(),
              ))
            : _isQuestionVerified ? _buildResetView() : _buildVerificationView(),
      ),
    );
  }
}
