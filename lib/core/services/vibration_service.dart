import 'package:vibration/vibration.dart';

class VibrationService {
  static Future<void> vibrate({String pattern = 'default'}) async {
    final hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator == true) {
      switch (pattern) {
        case 'short':
          Vibration.vibrate(duration: 200);
          break;
        case 'long':
          Vibration.vibrate(duration: 1000);
          break;
        case 'heartbeat':
          Vibration.vibrate(pattern: [0, 200, 100, 200]);
          break;
        case 'double':
          Vibration.vibrate(pattern: [0, 500, 200, 500]);
          break;
        case 'default':
        default:
          Vibration.vibrate(duration: 500);
          break;
      }
    }
  }
}
