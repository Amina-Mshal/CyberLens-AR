import 'package:flutter_test/flutter_test.dart';
import 'package:cyberlens_ar/models/analysis_result.dart';

void main() {
  test('AnalysisResult.fromJson handles a minimal backend response', () {
    final r = AnalysisResult.fromJson({
      'device': {'manufacturer': 'AcmeNet', 'model': 'AX-3000'},
      'mode': 'demo',
      'analysis_complete': true,
      'sources': [],
      'summary': {'total': 0, 'confirmed': 0, 'potential': 0, 'insufficient': 0, 'excluded_not_affected': 0, 'highest_severity': 'None', 'max_cvss': null, 'kev_count': 0},
      'vulnerabilities': [],
      'firmware': {'detected_version': null, 'latest_version': null, 'update_available': null, 'status': 'unverified', 'note': ''},
      'recommendations': [],
      'disclaimers': [],
      'generated_at': '2026-01-01T00:00:00+00:00',
    });
    expect(r.isDemo, true);
    expect(r.summary.total, 0);
  });
}
