import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/analysis_result.dart';
import '../models/device_info.dart';
import '../models/scan_record.dart';
import '../services/api_client.dart';
import '../services/history_store.dart';
import '../services/label_parser.dart';
import '../services/ocr_service.dart';
import '../utils/constants.dart';

enum Busy { idle, ocr, analyzing }

/// Single source of truth for settings, the current scan and history.
class AppState extends ChangeNotifier {
  final _ocr = OcrService();
  final _store = HistoryStore();

  // ---- settings
  String backendUrl = Defaults.backendUrl;
  bool demoMode = true; // safe default: works with no internet
  bool saveHistory = true;

  // ---- current scan
  Busy busy = Busy.idle;
  String? imagePath;
  ParsedLabel? parsed;
  bool usedPreprocessed = false;
  DeviceInfo? confirmedDevice;
  AnalysisResult? result;
  String? error;

  // ---- history
  List<ScanRecord> history = [];

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    backendUrl = p.getString(Prefs.backendUrl) ?? Defaults.backendUrl;
    demoMode = p.getBool(Prefs.demoMode) ?? true;
    saveHistory = p.getBool(Prefs.saveHistory) ?? true;
    history = await _store.load();
    notifyListeners();
  }

  Future<void> updateSettings({String? url, bool? demo, bool? save}) async {
    final p = await SharedPreferences.getInstance();
    if (url != null) {
      backendUrl = url.trim();
      await p.setString(Prefs.backendUrl, backendUrl);
    }
    if (demo != null) {
      demoMode = demo;
      await p.setBool(Prefs.demoMode, demo);
    }
    if (save != null) {
      saveHistory = save;
      await p.setBool(Prefs.saveHistory, save);
    }
    notifyListeners();
  }

  /// Run OCR + parsing on an image file. Returns true on success.
  Future<bool> processImage(String path) async {
    imagePath = path;
    parsed = null;
    result = null;
    error = null;
    busy = Busy.ocr;
    notifyListeners();
    try {
      final out = await _ocr.scan(path);
      parsed = out.parsed;
      usedPreprocessed = out.usedPreprocessed;
      return true;
    } catch (e) {
      error = 'Text recognition failed: $e';
      return false;
    } finally {
      busy = Busy.idle;
      notifyListeners();
    }
  }

  /// Send the USER-CONFIRMED device to the backend.
  Future<bool> analyze(DeviceInfo device) async {
    confirmedDevice = device;
    result = null;
    error = null;
    busy = Busy.analyzing;
    notifyListeners();
    try {
      result = await ApiClient(backendUrl).analyze(device, demo: demoMode);
      if (saveHistory) {
        history.insert(0, ScanRecord(id: DateTime.now().microsecondsSinceEpoch.toString(), time: DateTime.now(), result: result!));
        if (history.length > HistoryStore.maxItems) history = history.sublist(0, HistoryStore.maxItems);
        await _store.save(history);
      }
      return true;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } catch (e) {
      error = 'Unexpected error: $e';
      return false;
    } finally {
      busy = Busy.idle;
      notifyListeners();
    }
  }

  void openFromHistory(ScanRecord r) {
    result = r.result;
    confirmedDevice = r.result.device;
    notifyListeners();
  }

  Future<void> deleteRecord(ScanRecord r) async {
    history.removeWhere((e) => e.id == r.id);
    await _store.save(history);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    history = [];
    await _store.save(history);
    notifyListeners();
  }

  Future<String?> testBackend() async {
    try {
      final h = await ApiClient(backendUrl).health();
      return 'Connected. Server default mode: ${h['default_mode']}. NVD API key: ${h['nvd_api_key_configured'] == true ? 'yes' : 'no'}.';
    } on ApiException catch (e) {
      return e.message;
    }
  }
}
