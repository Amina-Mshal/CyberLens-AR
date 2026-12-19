import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/analysis_result.dart';
import '../models/device_info.dart';
import '../utils/constants.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ApiClient {
  final String baseUrl;
  ApiClient(String url) : baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');

  Future<Map<String, dynamic>> health() async {
    final r = await _send(() => http.get(Uri.parse('$baseUrl/api/v1/health')));
    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  Future<AnalysisResult> analyze(DeviceInfo d, {required bool demo}) async {
    final body = jsonEncode({...d.toJson(), 'use_mock': demo});
    final r = await _send(() => http.post(Uri.parse('$baseUrl/api/v1/analyze'),
        headers: {'Content-Type': 'application/json'}, body: body));
    return AnalysisResult.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      final r = await call().timeout(Defaults.requestTimeout);
      if (r.statusCode == 422) throw ApiException('The server rejected the device data. Check manufacturer and model.');
      if (r.statusCode >= 500) throw ApiException('Server error (${r.statusCode}). Please try again later.');
      if (r.statusCode != 200) throw ApiException('Unexpected response (${r.statusCode}).');
      return r;
    } on TimeoutException {
      throw ApiException('The server did not answer in time. Live lookups can be slow - try again.');
    } on SocketException {
      throw ApiException('Cannot reach the backend at $baseUrl.\n'
          'Check that it is running, the phone is on the same Wi-Fi, and the URL in Settings is correct. '
          'Or enable Demo mode.');
    } on http.ClientException catch (e) {
      throw ApiException('Network error: ${e.message}');
    } on FormatException {
      throw ApiException('The server returned data the app could not read.');
    }
  }
}
