import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final recent = s.history.take(3).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('CyberLens AR'),
        actions: [
          IconButton(icon: const Icon(Icons.history), tooltip: 'History', onPressed: () => Navigator.push(context, fadeRoute(const HistoryScreen()))),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: 'Settings', onPressed: () => Navigator.push(context, fadeRoute(const SettingsScreen()))),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.all(18), children: [
              CyberCard(
                padding: const EdgeInsets.all(22),
                borderColor: AppColors.cyan.withOpacity(0.4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Chip2(s.demoMode ? 'DEMO MODE' : 'LIVE MODE', color: s.demoMode ? AppColors.medium : AppColors.low, icon: s.demoMode ? Icons.science_outlined : Icons.cloud_done_outlined),
                  ]),
                  const SizedBox(height: 14),
                  const Text('Scan a router or switch label', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Point the camera at the sticker. CyberLens reads the model, checks public vulnerability databases and overlays the findings.',
                      style: TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Start scanning'),
                      onPressed: () => Navigator.push(context, fadeRoute(const ScanScreen())),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _Stat(icon: Icons.document_scanner_outlined, label: 'Scans saved', value: '${s.history.length}')),
                const SizedBox(width: 12),
                Expanded(
                    child: _Stat(
                        icon: Icons.warning_amber_rounded,
                        label: 'Last highest severity',
                        value: s.history.isEmpty ? '-' : s.history.first.result.summary.highestSeverity)),
              ]),
              const SectionTitle('Recent scans'),
              if (recent.isEmpty)
                const CyberCard(child: Text('No scans yet. Try the bundled sample labels from the scan screen.', style: TextStyle(color: AppColors.muted))),
              for (final r in recent) ...[
                CyberCard(
                  onTap: () {
                    s.openFromHistory(r);
                    Navigator.push(context, fadeRoute(const DashboardScreen()));
                  },
                  child: Row(children: [
                    const Icon(Icons.router_outlined, color: AppColors.cyan),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r.result.device.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${r.result.summary.total} findings${r.result.isDemo ? ' - demo' : ''}', style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                    ])),
                    SeverityBadge(severity: r.result.summary.highestSeverity, score: r.result.summary.maxCvss),
                  ]),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 14),
              const Text(
                'CyberLens is an educational tool. Findings come from public databases and may be incomplete. Always verify with the manufacturer.',
                style: TextStyle(color: AppColors.muted, fontSize: 11.5),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _Stat({required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => CyberCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: AppColors.blue),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
        ]),
      );
}
