/// App-wide constants.
class Defaults {
  /// 10.0.2.2 is the Android emulator's alias for the host machine's localhost.
  /// On a physical phone, set the backend URL in Settings (e.g. http://192.168.1.20:8000).
  static const backendUrl = 'http://10.0.2.2:8000';
  static const requestTimeout = Duration(seconds: 60);
}

class Prefs {
  static const backendUrl = 'backend_url';
  static const demoMode = 'demo_mode';
  static const saveHistory = 'save_history';
  static const history = 'scan_history_v1';
}
