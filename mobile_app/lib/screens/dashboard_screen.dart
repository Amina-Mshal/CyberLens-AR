import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/analysis_result.dart';
import '../providers/app_state.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import 'ar_screen.dart';
import 'cve_detail_screen.dart';

/// Screens 5-6: device identification + vulnerability analysis dashboard.
class DashboardScreen extends StatelessWidget {
  /// When true (opened by tapping the AR panel) the "Open AR view" button is hidden.
  final bool fromAr;
  const DashboardScreen({super.key, this.fromAr = false});

  @override
  Widget build(BuildContext context) {
    final r = context.watch<AppState>().result;
    if (r == null) return const Scaffold(body: Center(child: Text('No analysis available.')));
    final sm = r.summary;
    return Scaffold(
      appBar: AppBar(title: const Text('Security report')),
      floatingActionButton: fromAr
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.cyan,
              foregroundColor: Colors.black,
              icon: const Icon(Icons.view_in_ar),
              label: const Text('AR view'),
              onPressed: () => Navigator.push(context, fadeRoute(const ArScreen())),
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 90), children: [
              if (r.isDemo) ...[const DemoBanner(), const SizedBox(height: 12)],
              if (!r.complete) ...[
                _Warn('Analysis incomplete: one or more data sources failed. An empty list does NOT mean the device is safe.'),
                const SizedBox(height: 12),
              ],
              // ---- identification
              CyberCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.router, color: AppColors.cyan, size: 30),
                  const SizedBox(width: 12),
                  Expanded(child: Text(r.device.displayName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
                  Chip2('user-confirmed', color: AppColors.low, icon: Icons.verified_user_outlined),
                ]),
                const SizedBox(height: 12),
                _kv('Manufacturer', r.device.manufacturer),
                _kv('Model', r.device.model),
                _kv('Hardware revision', r.device.hardwareVersion ?? 'not provided'),
                _kv('Firmware', r.device.firmwareVersion ?? 'not provided'),
              ])),
              // ---- summary tiles
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _Tile('Findings', '${sm.total}', AppColors.blue)),
                const SizedBox(width: 10),
                Expanded(child: _Tile('Highest', sm.highestSeverity, AppColors.severity(sm.highestSeverity))),
                const SizedBox(width: 10),
                Expanded(child: _Tile('Max CVSS', sm.maxCvss?.toStringAsFixed(1) ?? 'n/a', AppColors.severity(sm.highestSeverity))),
                const SizedBox(width: 10),
                Expanded(child: _Tile('Exploited', '${sm.kevCount}', sm.kevCount > 0 ? AppColors.critical : AppColors.low)),
              ]),
              if (sm.excluded > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('${sm.excluded} additional record(s) were excluded because your firmware version is outside their affected range.',
                      style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ),
              // ---- firmware
              const SectionTitle('Firmware status'),
              _Firmware(r.firmware),
              // ---- recommendations
              const SectionTitle('Recommendations'),
              for (final rec in r.recommendations) _Rec(rec),
              // ---- vulnerabilities
              _group(context, r, 'confirmed', 'Confirmed vulnerabilities', 'Official data lists this exact model and firmware as affected.', AppColors.critical),
              _group(context, r, 'potential', 'Potential matches - verify manually', 'Model matches, but firmware or revision could not be fully matched.', AppColors.medium),
              _group(context, r, 'insufficient', 'Insufficient product/version data', 'Mentioned for this product, but no structured version data exists.', AppColors.unknown),
              if (sm.total == 0 && r.complete)
                const Padding(
                  padding: EdgeInsets.only(top: 18),
                  child: CyberCard(child: Text('No matching records were found in the queried sources. This is not proof that the device is secure.', style: TextStyle(color: AppColors.muted))),
                ),
              // ---- sources + disclaimers
              const SectionTitle('Data sources'),
              for (final s in r.sources)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(s['ok'] == true ? Icons.check_circle : Icons.error, color: s['ok'] == true ? AppColors.low : AppColors.critical, size: 20),
                  title: Text('${s['name']}'),
                  subtitle: Text('${s['detail']}', style: const TextStyle(fontSize: 12)),
                ),
              const SizedBox(height: 10),
              for (final d in r.disclaimers) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('- $d', style: const TextStyle(color: AppColors.muted, fontSize: 11.5))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 130, child: Text(k, style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );

  Widget _group(BuildContext context, AnalysisResult r, String type, String title, String sub, Color c) {
    final items = r.byType(type);
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle('$title (${items.length})', subtitle: sub),
      for (final v in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: CyberCard(
            borderColor: c.withOpacity(0.5),
            onTap: () => Navigator.push(context, fadeRoute(CveDetailScreen(vuln: v))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(v.cveId, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                SeverityBadge(severity: v.severity, score: v.cvssScore),
              ]),
              const SizedBox(height: 6),
              Text(v.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                if (v.inKev) Chip2('CISA KEV - exploited', color: AppColors.critical, icon: Icons.local_fire_department),
                if (v.isDemo) Chip2('DEMO', color: AppColors.medium),
                Chip2(v.source.toUpperCase(), color: AppColors.blue),
              ]),
            ]),
          ),
        ),
    ]);
  }
}

class _Warn extends StatelessWidget {
  final String text;
  const _Warn(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.critical.withOpacity(0.14), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.critical)),
        child: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.critical),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ]),
      );
}

class _Tile extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Tile(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(color: color.withOpacity(0.13), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.5))),
        child: Column(children: [
          FittedBox(child: Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: color))),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        ]),
      );
}

class _Firmware extends StatelessWidget {
  final FirmwareStatus f;
  const _Firmware(this.f);
  @override
  Widget build(BuildContext context) {
    final color = f.status == 'update_available' ? AppColors.high : f.status == 'up_to_date' ? AppColors.low : AppColors.unknown;
    final label = f.status == 'update_available' ? 'Update available' : f.status == 'up_to_date' ? 'Up to date' : 'Cannot be verified';
    return CyberCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Chip2(label, color: color, icon: Icons.system_update_alt), const Spacer()]),
      const SizedBox(height: 10),
      Text('Detected: ${f.detected ?? 'unknown'}   |   Latest verified: ${f.latest ?? 'unknown'}', style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Text(f.note, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
      for (final l in f.links)
        TextButton.icon(
          style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
          icon: const Icon(Icons.open_in_new, size: 16),
          label: Text('${l['title']}', style: const TextStyle(fontSize: 13)),
          onPressed: () => launchUrl(Uri.parse('${l['url']}'), mode: LaunchMode.externalApplication),
        ),
    ]));
  }
}

class _Rec extends StatelessWidget {
  final Recommendation r;
  const _Rec(this.r);
  @override
  Widget build(BuildContext context) {
    final c = r.priority == 'urgent' ? AppColors.critical : r.priority == 'high' ? AppColors.high : r.priority == 'medium' ? AppColors.medium : AppColors.blue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CyberCard(
        padding: const EdgeInsets.all(12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.chevron_right, color: c),
          const SizedBox(width: 6),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(r.detail, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            const SizedBox(height: 4),
            Text('Basis: ${r.basis}', style: TextStyle(color: c, fontSize: 11)),
          ])),
        ]),
      ),
    );
  }
}
