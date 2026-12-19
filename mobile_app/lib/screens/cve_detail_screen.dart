import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/analysis_result.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';

/// Screen 8: detailed CVE information.
class CveDetailScreen extends StatelessWidget {
  final Vulnerability vuln;
  const CveDetailScreen({super.key, required this.vuln});

  static const _matchText = {
    'confirmed': 'Confirmed: official structured data lists this model and firmware as affected.',
    'potential': 'Potential match: verify manually (firmware / hardware revision not fully matched).',
    'insufficient': 'Insufficient data: no structured product/version information to confirm applicability.',
  };

  @override
  Widget build(BuildContext context) {
    final v = vuln;
    return Scaffold(
      appBar: AppBar(title: Text(v.cveId)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(padding: const EdgeInsets.all(18), children: [
              if (v.isDemo) ...[const DemoBanner(), const SizedBox(height: 12)],
              Row(children: [
                SeverityBadge(severity: v.severity, score: v.cvssScore),
                const SizedBox(width: 8),
                if (v.cvssVersion != null) Chip2('CVSS v${v.cvssVersion}', color: AppColors.blue),
                const SizedBox(width: 8),
                if (v.inKev) Chip2('CISA KEV', color: AppColors.critical, icon: Icons.local_fire_department),
              ]),
              const SizedBox(height: 14),
              Text(v.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SectionTitle('Applicability to your device'),
              CyberCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_matchText[v.matchType] ?? v.matchType, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(v.matchReason, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ])),
              if (v.inKev)
                ...[
                  const SectionTitle('Known exploited'),
                  CyberCard(
                    borderColor: AppColors.critical,
                    child: Text('Listed in the CISA Known Exploited Vulnerabilities catalog${v.kevDueDate != null ? ' (remediation due ${v.kevDueDate})' : ''}.'),
                  ),
                ],
              const SectionTitle('Description'),
              Text(v.description.isEmpty ? 'No description available.' : v.description, style: const TextStyle(height: 1.4)),
              const SectionTitle('Affected products / versions'),
              if (v.affected.isEmpty) const Text('Not specified by the source.', style: TextStyle(color: AppColors.muted)),
              for (final a in v.affected) Text('- $a', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
              const SectionTitle('Remediation'),
              Text(v.remediation ?? 'No official remediation text is available in the queried sources. Check the manufacturer advisory.',
                  style: TextStyle(color: v.remediation == null ? AppColors.muted : AppColors.text)),
              const SectionTitle('Official references'),
              if (v.references.isEmpty) const Text('None listed.', style: TextStyle(color: AppColors.muted)),
              if (v.isDemo && v.references.isNotEmpty) const Text('(Demo links are placeholders.)', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              for (final u in v.references)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.open_in_new, size: 18, color: AppColors.cyan),
                  title: Text(u, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.cyan)),
                  onTap: () => launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication),
                ),
              if (!v.isDemo && v.cveId.startsWith('CVE-'))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.open_in_new, size: 18, color: AppColors.cyan),
                  title: const Text('NVD record', style: TextStyle(color: AppColors.cyan)),
                  onTap: () => launchUrl(Uri.parse('https://nvd.nist.gov/vuln/detail/${v.cveId}'), mode: LaunchMode.externalApplication),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
