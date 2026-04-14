import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  final List<String> _selectedQuestions = [];
  final List<TextEditingController> _answerControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  final _formKeyStep1 = GlobalKey<FormState>();
  final _formKeyStep2 = GlobalKey<FormState>();
  
  bool _isShowingQuestions = false;
  bool _isLoading = false;
  String? _errorMessage;

  final List<String> _allSecurityQuestions = [
    'What was the name of your first pet?',
    'What is your mother\'s maiden name?',
    'What was the name of your first school?',
    'In what city were you born?',
    'What is your favorite book?',
    'What was your first car?',
    'What is your favorite movie?',
    'What is the name of your favorite teacher?',
    'What was the name of the street you grew up on?',
    'What is your favorite food?',
  ];

  @override
  void initState() {
    super.initState();
    _pickRandomQuestions();
  }

  void _pickRandomQuestions() {
    final shuffled = List<String>.from(_allSecurityQuestions)..shuffle(Random());
    setState(() {
      _selectedQuestions.clear();
      _selectedQuestions.addAll(shuffled.take(3));
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    for (var controller in _answerControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _goToSecurityQuestions() {
    if (_formKeyStep1.currentState?.validate() ?? false) {
      setState(() {
        _isShowingQuestions = true;
      });
    }
  }

  Future<void> _signUp() async {
    if (_formKeyStep2.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        final securityData = [];
        for (int i = 0; i < _selectedQuestions.length; i++) {
          securityData.add({
            'question': _selectedQuestions[i],
            'answer': _answerControllers[i].text.trim().toLowerCase(),
          });
        }

        final result = await Supabase.instance.client.auth.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          data: {
            'username': _usernameController.text.trim(),
            'security_data': securityData,
          },
        );

        if (mounted && result.user != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Success! Please check your email for a confirmation link.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }

      } on AuthException catch (e) {
        setState(() {
          _errorMessage = e.message;
        });
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Widget _buildStep1() {
    return Form(
      key: _formKeyStep1,
      child: Column(
        children: [
          Image.asset('assets/icon/icon.png', height: 80, width: 80),
          const SizedBox(height: 24),
          TextFormField(
            controller: _usernameController,
            decoration: const InputDecoration(labelText: 'Username', border: OutlineInputBorder()),
            validator: (value) => (value == null || value.isEmpty) ? 'Username is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
            keyboardType: TextInputType.emailAddress,
            validator: (value) => (value == null || !value.contains('@')) ? 'Please enter a valid email' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
            obscureText: true,
            validator: (value) => (value == null || value.length < 6) ? 'Password must be at least 6 characters' : null,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _goToSecurityQuestions,
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 45)),
            child: const Text('Next: Security Questions'),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("Already have an account?"),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Sign In'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return Form(
      key: _formKeyStep2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => setState(() => _isShowingQuestions = false),
          ),
          const Text('Security Questions', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('These questions help you recover your account if you forget your password.', 
            style: TextStyle(color: Colors.grey, fontSize: 14)),
          const SizedBox(height: 24),
          
          ...List.generate(_selectedQuestions.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Question ${index + 1}: ${_selectedQuestions[index]}', 
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _answerControllers[index],
                    decoration: const InputDecoration(labelText: 'Your Answer', border: OutlineInputBorder()),
                    validator: (value) => (value == null || value.isEmpty) ? 'Answer is required' : null,
                  ),
                ],
              ),
            );
          }),

          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else
            ElevatedButton(
              onPressed: _signUp,
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 45)),
              child: const Text('Complete Registration'),
            ),
          
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: _pickRandomQuestions, 
              icon: const Icon(Icons.refresh),
              label: const Text('Try different questions'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: _isShowingQuestions ? _buildStep2() : _buildStep1(),
        ),
      ),
    );
  }
}
