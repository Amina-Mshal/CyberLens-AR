import 'device_info.dart';

class Vulnerability {
  final String cveId, title, description, severity, matchType, matchReason, source;
  final double? cvssScore;
  final String? cvssVersion, kevDueDate, remediation;
  final List<String> affected, references;
  final bool inKev, isDemo;

  Vulnerability.fromJson(Map<String, dynamic> j)
      : cveId = j['cve_id'],
        title = j['title'] ?? '',
        description = j['description'] ?? '',
        severity = j['severity'] ?? 'Unknown',
        matchType = j['match_type'] ?? 'insufficient',
        matchReason = j['match_reason'] ?? '',
        source = j['source'] ?? '',
        cvssScore = (j['cvss_score'] as num?)?.toDouble(),
        cvssVersion = j['cvss_version'],
        kevDueDate = j['kev_due_date'],
        remediation = j['remediation'],
        affected = List<String>.from(j['affected'] ?? const []),
        references = List<String>.from(j['references'] ?? const []),
        inKev = j['in_kev'] ?? false,
        isDemo = j['is_demo'] ?? false;
}

class FirmwareStatus {
  final String? detected, latest;
  final bool? updateAvailable;
  final String status, note;
  final List<Map<String, dynamic>> links;

  FirmwareStatus.fromJson(Map<String, dynamic> j)
      : detected = j['detected_version'],
        latest = j['latest_version'],
        updateAvailable = j['update_available'],
        status = j['status'] ?? 'unverified',
        note = j['note'] ?? '',
        links = List<Map<String, dynamic>>.from(j['links'] ?? const []);
}

class Summary {
  final int total, confirmed, potential, insufficient, excluded, kevCount;
  final String highestSeverity;
  final double? maxCvss;

  Summary.fromJson(Map<String, dynamic> j)
      : total = j['total'] ?? 0,
        confirmed = j['confirmed'] ?? 0,
        potential = j['potential'] ?? 0,
        insufficient = j['insufficient'] ?? 0,
        excluded = j['excluded_not_affected'] ?? 0,
        kevCount = j['kev_count'] ?? 0,
        highestSeverity = j['highest_severity'] ?? 'None',
        maxCvss = (j['max_cvss'] as num?)?.toDouble();
}

class Recommendation {
  final String priority, title, detail, basis;
  Recommendation.fromJson(Map<String, dynamic> j)
      : priority = j['priority'] ?? '',
        title = j['title'] ?? '',
        detail = j['detail'] ?? '',
        basis = j['basis'] ?? '';
}

class AnalysisResult {
  final DeviceInfo device;
  final String mode, generatedAt;
  final bool complete;
  final List<Map<String, dynamic>> sources;
  final Summary summary;
  final List<Vulnerability> vulnerabilities;
  final FirmwareStatus firmware;
  final List<Recommendation> recommendations;
  final List<String> disclaimers;
  final Map<String, dynamic> raw; // kept so history can re-open results offline

  AnalysisResult.fromJson(Map<String, dynamic> j)
      : raw = j,
        device = DeviceInfo.fromJson(j['device']),
        mode = j['mode'] ?? 'live',
        generatedAt = j['generated_at'] ?? '',
        complete = j['analysis_complete'] ?? false,
        sources = List<Map<String, dynamic>>.from(j['sources'] ?? const []),
        summary = Summary.fromJson(j['summary']),
        vulnerabilities = (j['vulnerabilities'] as List).map((v) => Vulnerability.fromJson(v)).toList(),
        firmware = FirmwareStatus.fromJson(j['firmware']),
        recommendations = (j['recommendations'] as List).map((v) => Recommendation.fromJson(v)).toList(),
        disclaimers = List<String>.from(j['disclaimers'] ?? const []);

  bool get isDemo => mode == 'demo';
  List<Vulnerability> byType(String t) => vulnerabilities.where((v) => v.matchType == t).toList();
}
