import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QrGeneratorDialog extends StatelessWidget {
  final String secret;
  final String issuer;
  final String accountName;

  const QrGeneratorDialog({
    super.key,
    required this.secret,
    required this.issuer,
    required this.accountName,
  });

  @override
  Widget build(BuildContext context) {
    // Construct the otpauth URI
    final String data =
        'otpauth://totp/$accountName?secret=$secret&issuer=$issuer';

    return AlertDialog(
      title: const Text('Account QR Code'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 200,
              height: 200,
              child: QrImageView(
                data: data,
                version: QrVersions.auto,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Scan this code to add this account to another device.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            SelectableText(
              secret,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
