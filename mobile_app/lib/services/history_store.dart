import 'package:shared_preferences/shared_preferences.dart';

import '../models/scan_record.dart';
import '../utils/constants.dart';

/// Local-only scan history (SharedPreferences). Capped at 50 entries.
class HistoryStore {
  static const maxItems = 50;

  Future<List<ScanRecord>> load() async {
    final p = await SharedPreferences.getInstance();
    final out = <ScanRecord>[];
    for (final s in p.getStringList(Prefs.history) ?? const <String>[]) {
      try {
        out.add(ScanRecord.fromJsonString(s));
      } catch (_) {/* skip corrupt entry */}
    }
    return out;
  }

  Future<void> save(List<ScanRecord> items) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(Prefs.history, items.take(maxItems).map((e) => e.toJsonString()).toList());
  }
}
