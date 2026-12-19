import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/device_info.dart';
import '../providers/app_state.dart';
import '../services/label_parser.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import 'dashboard_screen.dart';

/// Screens 4 + 5: OCR extraction result and device identification.
/// Nothing is analysed until the user explicitly confirms the identity.
class ConfirmScreen extends StatefulWidget {
  const ConfirmScreen({super.key});
  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  late final TextEditingController _man, _model, _hw, _fw;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppState>().parsed!;
    _man = TextEditingController(text: p.manufacturer ?? '');
    _model = TextEditingController(text: p.model ?? '');
    _hw = TextEditingController(text: p.hardwareVersion ?? '');
    _fw = TextEditingController(text: p.firmwareVersion ?? '');
    for (final c in [_man, _model, _hw, _fw]) {
      c.addListener(() => setState(() => _confirmed = false)); // any edit requires re-confirmation
    }
  }

  @override
  void dispose() {
    for (final c in [_man, _model, _hw, _fw]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _valid => _man.text.trim().isNotEmpty && _model.text.trim().isNotEmpty;

  Future<void> _analyze() async {
    final s = context.read<AppState>();
    String? nz(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final ok = await s.analyze(DeviceInfo(
      manufacturer: _man.text.trim(),
      model: _model.text.trim(),
      hardwareVersion: nz(_hw),
      firmwareVersion: nz(_fw),
    ));
    if (!mounted) return;
    if (ok) {
      Navigator.push(context, fadeRoute(const DashboardScreen()));
    } else {
      showError(context, s.error ?? 'Analysis failed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.parsed!;
    if (s.busy == Busy.analyzing) {
      return const Scaffold(body: LoadingPulse('Querying vulnerability databases...'));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm device')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.all(18), children: [
              if (s.imagePath != null)
                ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(height: 140, child: Image.file(File(s.imagePath!), fit: BoxFit.cover))),
              const SizedBox(height: 12),
              Row(children: [
                Chip2('OCR: on-device', icon: Icons.memory),
                const SizedBox(width: 8),
                if (s.usedPreprocessed) Chip2('Enhanced image used', color: AppColors.blue, icon: Icons.auto_fix_high),
              ]),
              const SizedBox(height: 14),
              if (p.serialDetected)
                _note(Icons.lock_outline, AppColors.low, 'A serial number / MAC address was seen on the label. It was ignored and is never stored or sent.'),
              for (final w in p.warnings) _note(Icons.info_outline, AppColors.medium, w),
              const SectionTitle('Extracted details', subtitle: 'OCR can be wrong. Correct anything before continuing.'),
              _field('Manufacturer', _man, p.confidence['manufacturer'], suffix: PopupMenuButton<String>(
                icon: const Icon(Icons.arrow_drop_down),
                color: AppColors.surfaceHi,
                onSelected: (v) => _man.text = v,
                itemBuilder: (_) => [for (final m in LabelParser.manufacturers.keys) PopupMenuItem(value: m, child: Text(m))],
              )),
              _field('Model', _model, p.confidence['model']),
              _field('Hardware revision (optional)', _hw, p.confidence['hardware_version']),
              _field('Firmware version (optional)', _fw, p.confidence['firmware_version']),
              const SizedBox(height: 8),
              CyberCard(
                borderColor: _confirmed ? AppColors.low : Colors.white10,
                onTap: _valid ? () => setState(() => _confirmed = !_confirmed) : null,
                child: Row(children: [
                  Icon(_confirmed ? Icons.check_circle : Icons.radio_button_unchecked, color: _confirmed ? AppColors.low : AppColors.muted),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('I have checked these details against the physical label.', style: TextStyle(fontSize: 14))),
                ]),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.shield_outlined),
                label: const Text('Analyze vulnerabilities'),
                onPressed: (_valid && _confirmed) ? _analyze : null,
              ),
              const SizedBox(height: 8),
              Text(s.demoMode ? 'Demo mode is ON: only bundled fictional data will be used.' : 'Live mode: NVD and CISA KEV will be queried via ${s.backendUrl}',
                  textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _note(IconData i, Color c, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 18, color: c),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: TextStyle(color: c, fontSize: 13))),
        ]),
      );

  Widget _field(String label, TextEditingController c, double? conf, {Widget? suffix}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: suffix ??
                (conf == null
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Chip2(conf >= 0.7 ? 'likely' : 'uncertain', color: conf >= 0.7 ? AppColors.low : AppColors.medium),
                      )),
            suffixIconConstraints: const BoxConstraints(minHeight: 0, minWidth: 0),
          ),
        ),
      );
}
