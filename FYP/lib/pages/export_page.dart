import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/otp_service.dart';

class ExportPage extends StatefulWidget {
  const ExportPage({super.key});

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
  final OtpService _otpService = OtpService();
  List<Map<String, dynamic>> _accounts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final accounts = await _otpService.getAccounts();
    if (mounted) {
      setState(() {
        _accounts = accounts;
        _isLoading = false;
      });
    }
  }

  Future<void> _downloadQrCode(Map<String, dynamic> account) async {
    final issuer = account['issuer'] ?? 'Unknown';
    final accountName = account['account_name'] ?? 'Account';
    final secret = account['secret'];
    final uri = 'otpauth://totp/$accountName?secret=$secret&issuer=$issuer';

    final qrValidationResult = QrValidator.validate(
      data: uri,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.L,
    );

    if (qrValidationResult.status == QrValidationStatus.valid) {
      final qrCode = qrValidationResult.qrCode!;
      final painter = QrPainter.withQr(
        qr: qrCode,
        color: const Color(0xFFFFFFFF),
        gapless: true,
        embeddedImageStyle: null,
        embeddedImage: null,
      );

      final tempDir = await getTemporaryDirectory();
      final fileName = '${issuer.replaceAll(' ', '_')}_${accountName.replaceAll(' ', '_')}.png';
      final filePath = '${tempDir.path}/$fileName';
      
      final picData = await painter.toImageData(2048, format: ui.ImageByteFormat.png);
      await File(filePath).writeAsBytes(picData!.buffer.asUint8List());

      await Share.shareXFiles([XFile(filePath)], text: 'Authenticator QR Code for $issuer.');
    } else {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not generate QR code to download.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Export & Transfer')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _accounts.isEmpty && user == null
              ? const Center(child: Text('No accounts to export.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: _accounts.length + 1, // Add 1 for the main account
                  itemBuilder: (context, index) {
                    // Show main login account as the first item
                    if (index == 0) {
                      return Card(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Text('Main Account', style: Theme.of(context).textTheme.headlineSmall),
                              const SizedBox(height: 8),
                              const Icon(Icons.person, size: 40),
                              const SizedBox(height: 8),
                              SelectableText(user?.email ?? 'Not logged in'),
                              const SizedBox(height: 8),
                              Text(
                                'This is your primary login account. It does not have a secret key or QR code.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    
                    // Adjust index for the accounts list
                    final account = _accounts[index - 1];
                    final issuer = account['issuer'] ?? 'Unknown';
                    final accountName = account['account_name'] ?? 'Account';
                    final secret = account['secret'] ?? '';
                    final uri = 'otpauth://totp/$accountName?secret=$secret&issuer=$issuer';

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Text(issuer, style: Theme.of(context).textTheme.headlineSmall),
                            Text(accountName, style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: QrImageView(
                                data: uri,
                                version: QrVersions.auto,
                                size: 180,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text('Secret Key:', style: TextStyle(fontWeight: FontWeight.bold)),
                            SelectableText(secret, style: const TextStyle(fontFamily: 'monospace')),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.download),
                              label: const Text('Download QR'),
                              onPressed: () => _downloadQrCode(account),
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
