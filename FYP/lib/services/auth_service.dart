import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:otp/otp.dart';
import 'package:uuid/uuid.dart';

class AuditLog {
  final String action;
  final String timestamp;
  final String hash;

  AuditLog(this.action, this.timestamp, this.hash);
}

class AuthService {
  // Simulating storage
  final Map<String, String> _userSecrets = {};
  final List<AuditLog> _auditLogs = [];
  final Uuid _uuid = Uuid();

  // 1. User Management (Register a user and generate a secret)
  String registerUser(String username) {
    if (_userSecrets.containsKey(username)) {
      _logAction("Attempted to register existing user: $username");
      throw Exception("User already exists");
    }

    // 2. Generate Shared Secret (Base32 compatible string usually preferred, but keeping simple)
    final String secret = _generateRandomSecret();
    _userSecrets[username] = secret;

    _logAction("Registered user: $username");
    return secret;
  }

  // Generate a random secret string
  String _generateRandomSecret() {
    var random = Random.secure();
    var values = List<int>.generate(16, (i) => random.nextInt(256));
    return base64Url.encode(values); 
  }

  // 3. Generate TOTP
  String generateTOTP(String username) {
    final secret = _userSecrets[username];
    if (secret == null) {
      throw Exception("User not found");
    }

    // Using the OTP package to generate a TOTP code
    // Note: The OTP library expects a secret. 
    // We are using a simple secret generation for this example.
    // In production, ensure the secret is Base32 encoded if using standard Google Authenticator compatible apps.
    final code = OTP.generateTOTPCodeString(
      secret, 
      DateTime.now().millisecondsSinceEpoch,
      interval: 30,
      algorithm: Algorithm.SHA1,
      isGoogle: true 
    );
    
    _logAction("Generated TOTP for user: $username");
    return code;
  }

  // Verify TOTP (Simulated by checking against current generation)
  bool verifyTOTP(String username, String code) {
     final currentCode = generateTOTP(username);
     // In a real scenario, you'd check previous/next windows for clock drift
     bool isValid = currentCode == code;
     
     _logAction("Verified TOTP for user: $username. Result: $isValid");
     return isValid;
  }
  
  String? getSecret(String username) {
    return _userSecrets[username];
  }

  // 4. Audit Logs secured using SHA-256
  void _logAction(String action) {
    final timestamp = DateTime.now().toIso8601String();
    final dataToHash = "$action|$timestamp";
    final hash = sha256.convert(utf8.encode(dataToHash)).toString();

    _auditLogs.add(AuditLog(action, timestamp, hash));
    print("Audit Log: $action [$hash]");
  }

  List<AuditLog> getAuditLogs() {
    return List.from(_auditLogs);
  }
}
