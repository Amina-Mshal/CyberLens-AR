import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';

/// Screen 10: settings.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _url = TextEditingController(text: context.read<AppState>().backendUrl);
  String? _testMsg;
  bool _testing = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    final s = context.read<AppState>();
    await s.updateSettings(url: _url.text);
    setState(() {
      _testing = true;
      _testMsg = null;
    });
    final msg = await s.testBackend();
    if (mounted) setState(() {
      _testing = false;
      _testMsg = msg;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.all(18), children: [
              CyberCard(
                  child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.cyan,
                title: const Text('Demo mode', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Use bundled fictional data. Works with no internet. Turn OFF for live NVD / CISA KEV lookups.'),
                value: s.demoMode,
                onChanged: (v) => s.updateSettings(demo: v),
              )),
              const SectionTitle('Backend', subtitle: 'Android emulator: http://10.0.2.2:8000   |   Physical phone: http://<PC-LAN-IP>:8000'),
              TextField(controller: _url, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Backend URL'), onSubmitted: (v) => s.updateSettings(url: v)),
              const SizedBox(height: 10),
              Row(children: [
                OutlinedButton.icon(icon: const Icon(Icons.wifi_tethering), label: const Text('Test connection'), onPressed: _testing ? null : _test),
                const SizedBox(width: 12),
                if (_testing) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              ]),
              if (_testMsg != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_testMsg!, style: const TextStyle(color: AppColors.muted))),
              const SectionTitle('Privacy'),
              CyberCard(
                  child: Column(children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.cyan,
                  title: const Text('Save scan history on this device'),
                  value: s.saveHistory,
                  onChanged: (v) => s.updateSettings(save: v),
                ),
                const Divider(color: Colors.white12),
                const Text(
                    'Images are processed on-device and never uploaded. Only manufacturer, model, hardware and firmware versions are sent to your backend. Serial numbers and MAC addresses are discarded and never stored.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
              ])),
              const SectionTitle('About'),
              const CyberCard(child: Text('CyberLens AR v1.0.0 - university engineering project.\nData: NIST NVD, CISA KEV, CIRCL. Findings may be incomplete; verify with the manufacturer.', style: TextStyle(color: AppColors.muted, fontSize: 12.5))),
            ]),
          ),
        ),
      ),
    );
  }
}
