import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import 'dashboard_screen.dart';

/// Screen 9: scan history (stored locally only).
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  String _fmt(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Scan history'), actions: [
        if (s.history.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear all',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  backgroundColor: AppColors.surface,
                  title: const Text('Clear history?'),
                  content: const Text('All saved scans will be deleted from this device.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                  ],
                ),
              );
              if (ok == true) s.clearHistory();
            },
          ),
      ]),
      body: s.history.isEmpty
          ? const Center(child: Text('No saved scans.', style: TextStyle(color: AppColors.muted)))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: s.history.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final r = s.history[i];
                final sm = r.result.summary;
                return Dismissible(
                  key: ValueKey(r.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(color: AppColors.critical, borderRadius: BorderRadius.circular(18)),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => s.deleteRecord(r),
                  child: CyberCard(
                    onTap: () {
                      s.openFromHistory(r);
                      Navigator.push(context, fadeRoute(const DashboardScreen()));
                    },
                    child: Row(children: [
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.result.device.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${_fmt(r.time)}  |  ${sm.total} findings  |  ${r.result.isDemo ? 'demo' : 'live'}',
                            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ])),
                      SeverityBadge(severity: sm.highestSeverity, score: sm.maxCvss),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}
