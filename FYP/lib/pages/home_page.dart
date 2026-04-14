import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:otp/otp.dart';
import '../services/otp_service.dart';
import '../services/time_service.dart';
import '../services/location_service.dart';
import 'scan_page.dart';
import 'qr_generator_dialog.dart';
import 'settings_page.dart';
import 'manual_entry_dialog.dart';
import 'edit_account_dialog.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final OtpService _otpService = OtpService();
  final LocationService _locationService = LocationService();
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _accounts = [];
  List<Map<String, dynamic>> _filteredAccounts = [];
  final Map<String, bool> _visibleCodes = {};
  Timer? _timer;
  int _remainingSeconds = 30;
  bool _isLoading = true;
  String? _error;
  String _username = 'User';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserData();
    _fetchAccounts();
    _startTimer();
    _searchController.addListener(_filterAccounts);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _searchController.removeListener(_filterAccounts);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _fetchAccounts();
    }
  }

  void _loadUserData() {
    final user = Supabase.instance.client.auth.currentUser;
    final username = user?.userMetadata?['username'];
    if (username != null) {
      setState(() {
        _username = username;
      });
    }
  }

  Future<void> _fetchAccounts() async {
    try {
      final accounts = await _otpService.getAccounts();
      if (mounted) {
        setState(() {
          _accounts = accounts;
          _filterAccounts();
          _isLoading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = "Failed to load accounts. Please try again.";
        });
      }
    }
  }

  void _filterAccounts() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredAccounts = _accounts.where((account) {
        final issuer = (account['issuer'] ?? '').toLowerCase();
        final accountName = (account['account_name'] ?? '').toLowerCase();
        return issuer.contains(query) || accountName.contains(query);
      }).toList();
    });
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        final correctedTime = TimeService.getCorrectedTime();
        setState(() {
          _remainingSeconds = 30 - (correctedTime.second % 30);
        });
      }
    });
  }

  void _showAddAccountOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: const Text('Scan QR Code'),
              onTap: () {
                Navigator.pop(context);
                _navigateAndRefresh(const ScanPage());
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Enter a setup key'),
              onTap: () {
                Navigator.pop(context);
                _showManualEntryDialog();
              },
            ),
          ],
        );
      },
    );
  }

  void _showManualEntryDialog() async {
    final result = await showDialog(
      context: context,
      builder: (context) => const ManualEntryDialog(),
    );
    if (result == true) {
      _fetchAccounts();
    }
  }

  void _navigateAndRefresh(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => page),
    );
    _fetchAccounts();
  }

  void _showAccountOptions(BuildContext context, Map<String, dynamic> account) {
    showModalBottomSheet(
      context: context,
      builder: (builder) {
        return Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit Account'),
              onTap: () {
                Navigator.pop(context);
                _showEditAccountDialog(account);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: Colors.red.shade300),
              title: const Text('Delete Account'),
              onTap: () {
                Navigator.pop(context);
                _deleteAccount(account['id']);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showCurrentLocation() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fetching location details...'), duration: Duration(seconds: 1)),
      );
      
      final position = await _locationService.getCurrentLocation();
      final address = await _locationService.getAddressFromLatLng(position);
      
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Current Location'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Address: $address', style: const TextStyle(fontWeight: FontWeight.bold)),
              const Divider(),
              Text('Latitude: ${position.latitude}'),
              Text('Longitude: ${position.longitude}'),
              const SizedBox(height: 10),
              const Text('Location data is used for security auditing.', 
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

  Future<void> _deleteAccount(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text('Are you sure you want to delete this account?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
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
    final result = await showDialog(context: context, builder: (context) => EditAccountDialog(account: account));
    if (result == true) {
      _fetchAccounts();
    }
  }

  Color _getTimerColor(int seconds) {
    if (seconds <= 10) return Colors.red.shade400;
    if (seconds <= 20) return Colors.yellow.shade700;
    return Colors.green.shade400;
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

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 60),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _fetchAccounts, child: const Text('Try Again')),
            ],
          ),
        ),
      );
    }
    if (_accounts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.lock_clock, size: 80, color: Colors.grey),
            SizedBox(height: 20),
            Text('No accounts yet', style: TextStyle(fontSize: 18, color: Colors.grey)),
            SizedBox(height: 10),
            Text('Tap + to add an account'),
          ],
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Search Accounts',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: _filteredAccounts.isEmpty
              ? Center(
                  child: Text('No accounts found for "${_searchController.text}"'),
                )
              : ListView.builder(
                  itemCount: _filteredAccounts.length,
                  itemBuilder: (context, index) {
                    final account = _filteredAccounts[index];
                    final accountId = account['id'].toString();
                    final secret = account['secret'] ?? '';
                    final isVisible = _visibleCodes[accountId] ?? false;
                    
                    String code;
                    String rawCode;
                    try {
                      final correctedTime = TimeService.getCorrectedTime();
                      rawCode = OTP.generateTOTPCodeString(secret, correctedTime.millisecondsSinceEpoch, interval: 30, algorithm: Algorithm.SHA1, isGoogle: true);
                      code = isVisible 
                          ? "${rawCode.substring(0, 3)} ${rawCode.substring(3)}"
                          : "• • •  • • •";
                    } catch (e) {
                      rawCode = "INVALID KEY";
                      code = "INVALID KEY";
                    }
                    
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _visibleCodes[accountId] = !isVisible;
                          });
                        },
                        onDoubleTap: _showCurrentLocation,
                        onLongPress: () => _showAccountOptions(context, account),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                children: [
                                  Text(account['issuer'] ?? 'Unknown', style: Theme.of(context).textTheme.titleLarge),
                                  Text(
                                    _formatAccountName(account),
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    code, 
                                    style: TextStyle(
                                      fontSize: 36, 
                                      fontWeight: FontWeight.bold, 
                                      color: code == "INVALID KEY" ? Colors.red : Theme.of(context).colorScheme.primary, 
                                      letterSpacing: isVisible ? 3.0 : 8.0,
                                    )
                                  ),
                                  const SizedBox(height: 12),
                                  if (isVisible)
                                    Text('$_remainingSeconds seconds remaining', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6)))
                                  else
                                    const Text('Tap to reveal code', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                ],
                              ),
                            ),
                            if (isVisible)
                              LinearProgressIndicator(
                                value: 1.0 - (_remainingSeconds / 30.0),
                                minHeight: 6,
                                backgroundColor: _getTimerColor(_remainingSeconds).withOpacity(0.2),
                                valueColor: AlwaysStoppedAnimation<Color>(_getTimerColor(_remainingSeconds)),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Welcome, $_username'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _navigateAndRefresh(const SettingsPage()),
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddAccountOptions,
        child: const Icon(Icons.add),
      ),
    );
  }
}
