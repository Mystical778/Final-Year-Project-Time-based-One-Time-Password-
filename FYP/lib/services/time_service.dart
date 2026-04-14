import 'dart:convert';
import 'package:http/http.dart' as http;

class TimeService {
  // A static variable to hold the calculated time offset.
  // This allows us to fetch it once and use it throughout the app session.
  static Duration _timeOffset = Duration.zero;
  static bool _isInitialized = false;

  // Fetches the true UTC time and calculates the offset.
  static Future<void> syncTime() async {
    try {
      final response = await http.get(Uri.parse('https://worldtimeapi.org/api/timezone/Etc/UTC'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final serverTime = DateTime.parse(data['utc_datetime']).toUtc();
        final deviceTime = DateTime.now().toUtc();

        // Calculate the difference between server time and device time.
        _timeOffset = serverTime.difference(deviceTime);
        _isInitialized = true;
        print('Time synchronized. Offset: ${_timeOffset.inSeconds} seconds.');
      } else {
        // Handle potential server errors
        print('Time sync failed: Server error');
      }
    } catch (e) {
      // Handle network errors or other exceptions
      print('Time sync failed: $e');
    }
  }

  // Returns the synchronized, correct time by applying the offset.
  static DateTime getCorrectedTime() {
    if (!_isInitialized) {
      // If sync hasn't happened, we rely on the device time as a fallback.
      // A more robust app might queue a sync and wait.
      return DateTime.now();
    }
    // Apply the calculated offset to the device's current time.
    return DateTime.now().add(_timeOffset);
  }
}
