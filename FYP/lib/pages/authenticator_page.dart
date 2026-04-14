import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';

class AuthenticatorPage extends StatefulWidget {
  @override
  _AuthenticatorPageState createState() => _AuthenticatorPageState();
}

class _AuthenticatorPageState extends State<AuthenticatorPage> {
  final AuthService _authService = AuthService();
  final LocationService _locationService = LocationService();
  final TextEditingController _usernameController = TextEditingController();
  
  String? _currentUsername;
  String? _currentSecret;
  String? _currentTOTP;
  Timer? _timer;
  double _progress = 1.0;

  void _registerUser() {
    final username = _usernameController.text.trim();
    if (username.isEmpty) return;

    try {
      final secret = _authService.registerUser(username);
      setState(() {
        _currentUsername = username;
        _currentSecret = secret;
        _currentTOTP = null;
      });
      _startTOTPGeneration();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _startTOTPGeneration() {
    _timer?.cancel();
    _updateTOTP();
    
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_currentUsername != null) {
        setState(() {
           int second = DateTime.now().second;
           _progress = 1 - (second % 30) / 30;
           
           if (second % 30 == 0) {
             _updateTOTP();
           }
        });
      }
    });
  }

  void _updateTOTP() {
    if (_currentUsername != null) {
      setState(() {
        _currentTOTP = _authService.generateTOTP(_currentUsername!);
      });
    }
  }

  Future<void> _showCurrentLocation() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fetching location...'), duration: Duration(seconds: 1)),
      );
      
      final position = await _locationService.getCurrentLocation();
      
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Current Location'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Latitude: ${position.latitude}'),
              Text('Longitude: ${position.longitude}'),
              const SizedBox(height: 10),
              const Text('This location is captured for security purposes.', 
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showAuditLogs() {
    final logs = _authService.getAuditLogs();
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Audit Logs (Secured with SHA-256)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    final log = logs[index];
                    return ListTile(
                      title: Text(log.action),
                      subtitle: Text("${log.timestamp}\nHash: ${log.hash.substring(0, 10)}..."),
                      isThreeLine: true,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("TOTP Authenticator")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_currentUsername == null) ...[
                TextField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    labelText: "Enter Username",
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _registerUser,
                  child: Text("Register & Generate Secret"),
                ),
              ] else ...[
                Text("User: $_currentUsername", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                SizedBox(height: 20),
                Text("Shared Secret:", style: TextStyle(color: Colors.grey)),
                SelectableText(_currentSecret ?? "", style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(height: 20),
                Center(
                  child: QrImageView(
                    data: "otpauth://totp/$_currentUsername?secret=$_currentSecret&issuer=ChanApp",
                    version: QrVersions.auto,
                    size: 200.0,
                  ),
                ),
                SizedBox(height: 10),
                Text("Scan this QR Code to configure other apps", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                SizedBox(height: 30),
                Card(
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        Text("Current Code (Tap to see location)", style: TextStyle(fontSize: 14, color: Colors.blueGrey)),
                        SizedBox(height: 10),
                        GestureDetector(
                          onTap: _showCurrentLocation,
                          child: Text(
                            _currentTOTP ?? "--- ---",
                            style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, letterSpacing: 5, color: Colors.blue),
                          ),
                        ),
                        SizedBox(height: 10),
                        LinearProgressIndicator(value: _progress),
                      ],
                    ),
                  ),
                ),
              ],
              SizedBox(height: 30),
              OutlinedButton.icon(
                onPressed: _showAuditLogs,
                icon: Icon(Icons.security),
                label: Text("View Secure Audit Logs"),
              )
            ],
          ),
        ),
      ),
    );
  }
}
