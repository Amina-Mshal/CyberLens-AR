import 'dart:convert';
import 'analysis_result.dart';

/// One entry in the local scan history. Stores NO image, NO serial number, NO raw OCR text.
class ScanRecord {
  final String id;
  final DateTime time;
  final AnalysisResult result;

  ScanRecord({required this.id, required this.time, required this.result});

  String toJsonString() => jsonEncode({'id': id, 'time': time.toIso8601String(), 'result': result.raw});

  factory ScanRecord.fromJsonString(String s) {
    final j = jsonDecode(s) as Map<String, dynamic>;
    return ScanRecord(
      id: j['id'],
      time: DateTime.parse(j['time']),
      result: AnalysisResult.fromJson(Map<String, dynamic>.from(j['result'])),
    );
  }
}
