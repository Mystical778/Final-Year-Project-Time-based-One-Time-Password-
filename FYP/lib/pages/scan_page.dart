import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:geolocator/geolocator.dart';
import '../services/otp_service.dart';
import '../services/location_service.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final OtpService _otpService = OtpService();
  final LocationService _locationService = LocationService();
  bool _isProcessing = false;
  Position? _currentPosition;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _fetchLocation();
  }

  Future<void> _fetchLocation() async {
    try {
      final position = await _locationService.getCurrentLocation();
      setState(() {
        _currentPosition = position;
        _locationError = null;
      });
    } catch (e) {
      setState(() {
        _locationError = e.toString();
      });
    }
  }

  void _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final List<Barcode> barcodes = capture.barcodes;
    
    for (final barcode in barcodes) {
      if (barcode.rawValue != null) {
        final String rawValue = barcode.rawValue!;
        
        if (rawValue.startsWith('otpauth://')) {
          setState(() {
            _isProcessing = true;
          });
          
          try {
            final uri = Uri.parse(rawValue);
            final secret = uri.queryParameters['secret'];
            final issuer = uri.queryParameters['issuer'] ?? 'Unknown';
            String accountName = 'Account';
            if (uri.pathSegments.isNotEmpty) {
               accountName = uri.pathSegments.last;
            }

            if (secret != null) {
              await _otpService.addAccount(
                secret: secret,
                issuer: issuer,
                accountName: accountName,
              );
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Account added successfully!')),
                );
                Navigator.of(context).pop(true); // Return true to refresh list
              }
            } else {
               throw Exception('No secret found in QR code');
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                 SnackBar(content: Text('Error adding account: $e')),
              );
              setState(() {
                _isProcessing = false;
              });
            }
          }
          return; // Stop after first valid code
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _fetchLocation,
            tooltip: 'Refresh Location',
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: _handleBarcode,
          ),
          // Location Overlay
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Current Location:',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  if (_currentPosition != null)
                    Text(
                      'Lat: ${_currentPosition!.latitude.toStringAsFixed(4)}, '
                      'Long: ${_currentPosition!.longitude.toStringAsFixed(4)}',
                      style: const TextStyle(color: Colors.white),
                    )
                  else if (_locationError != null)
                    Text(
                      'Error: $_locationError',
                      style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                    )
                  else
                    const Text(
                      'Fetching location...',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
