import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/analysis_result.dart';
import '../providers/app_state.dart';
import '../services/label_parser.dart';
import '../services/ocr_service.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import '../widgets/reticle.dart';
import 'confirm_screen.dart';
import 'dashboard_screen.dart';

/// Screen 7: AR-style overlay on the live camera feed.
///
/// IMPORTANT (documented limitation): this is a camera-overlay "AR-style" HUD, not
/// ARCore world-tracking. The panel is screen-anchored and connected to an animated
/// reticle; it is not pinned to the physical device in 3D space.
/// Optional "Live re-scan" periodically OCRs the camera and tells the user whether
/// the label in view still matches the analysed device.
class ArScreen extends StatefulWidget {
  const ArScreen({super.key});
  @override
  State<ArScreen> createState() => _ArScreenState();
}

class _ArScreenState extends State<ArScreen> {
  CameraController? _cam;
  String? _err;
  bool _expanded = false;
  bool _live = false;
  bool _matching = false;
  bool _busyOcr = false;
  Timer? _timer;
  ParsedLabel? _other;
  String? _otherPath;
  final _ocr = OcrService();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) throw CameraException('none', 'No camera');
      final c = CameraController(cams.first, ResolutionPreset.high, enableAudio: false);
      await c.initialize();
      if (mounted) setState(() => _cam = c);
    } on CameraException catch (e) {
      setState(() => _err = 'Camera unavailable (${e.description ?? e.code}). The overlay is shown on a plain background instead.');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cam?.dispose();
    super.dispose();
  }

  void _toggleLive(bool on) {
    setState(() {
      _live = on;
      _other = null;
    });
    _timer?.cancel();
    if (on) _timer = Timer.periodic(const Duration(seconds: 4), (_) => _liveTick());
  }

  Future<void> _liveTick() async {
    final c = _cam;
    final r = context.read<AppState>().result;
    if (c == null || r == null || _busyOcr || !c.value.isInitialized || c.value.isTakingPicture) return;
    _busyOcr = true;
    try {
      final shot = await c.takePicture();
      final out = await _ocr.scan(shot.path);
      final p = out.parsed;
      if (!mounted) return;
      final same = p.model != null && LabelParser.norm(p.model!) == LabelParser.norm(r.device.model);
      setState(() {
        _matching = same;
        _other = (!same && (p.confidence['model'] ?? 0) >= 0.8) ? p : null;
        _otherPath = shot.path;
      });
    } catch (_) {
      /* transient camera / OCR errors are ignored in the background loop */
    } finally {
      _busyOcr = false;
    }
  }

  Future<void> _analyzeOther() async {
    final s = context.read<AppState>();
    if (_otherPath == null) return;
    _toggleLive(false);
    if (await s.processImage(_otherPath!) && mounted) {
      Navigator.push(context, fadeRoute(const ConfirmScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.watch<AppState>().result;
    if (r == null) return const Scaffold(body: Center(child: Text('Nothing to display.')));
    final c = _cam;
    return Scaffold(
      backgroundColor: const Color(0xFF05080F),
      body: Stack(fit: StackFit.expand, children: [
        if (c != null && c.value.isInitialized) Center(child: CameraPreview(c)),
        if (_err != null) Center(child: Padding(padding: const EdgeInsets.all(30), child: Text(_err!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)))),
        Reticle(locked: _matching),
        // dim top so the HUD stays readable on bright scenes
        const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [Colors.black54, Colors.transparent])), child: SizedBox.expand())),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(children: [
                IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
                const Text('AR view', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                const Spacer(),
                if (r.isDemo) Chip2('DEMO', color: AppColors.medium),
                const SizedBox(width: 6),
                const Text('Live re-scan', style: TextStyle(fontSize: 12)),
                Switch(value: _live, activeColor: AppColors.cyan, onChanged: c == null ? null : _toggleLive),
              ]),
            ),
            if (_other != null) _otherBanner(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutBack,
                builder: (_, t, child) => Opacity(opacity: t.clamp(0, 1), child: Transform.translate(offset: Offset(0, -30 * (1 - t)), child: child)),
                child: _Panel(
                  r: r,
                  expanded: _expanded,
                  locked: _matching,
                  onToggle: () => setState(() => _expanded = !_expanded),
                  onOpen: () => Navigator.push(context, fadeRoute(const DashboardScreen(fromAr: true))),
                ),
              ),
            ),
          ]),
        ),
        // floating severity tag under the reticle
        Align(
          alignment: const Alignment(0, 0.42),
          child: GestureDetector(
            onTap: () => Navigator.push(context, fadeRoute(const DashboardScreen(fromAr: true))),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: AppColors.severity(r.summary.highestSeverity).withOpacity(0.9), borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(r.summary.kevCount > 0 ? Icons.local_fire_department : Icons.shield, size: 18, color: Colors.white),
                const SizedBox(width: 6),
                Text(r.summary.total == 0 ? 'No matches found' : '${r.summary.total} findings - ${r.summary.highestSeverity}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _otherBanner() => Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        child: CyberCard(
          onTap: _analyzeOther,
          padding: const EdgeInsets.all(10),
          borderColor: AppColors.blue,
          child: Row(children: [
            const Icon(Icons.swap_horiz, color: AppColors.blue),
            const SizedBox(width: 8),
            Expanded(child: Text('Different label detected: ${_other!.manufacturer ?? '?'} ${_other!.model}. Tap to analyze it.', style: const TextStyle(fontSize: 13))),
          ]),
        ),
      );
}

class _Panel extends StatelessWidget {
  final AnalysisResult r;
  final bool expanded, locked;
  final VoidCallback onToggle, onOpen;
  const _Panel({required this.r, required this.expanded, required this.locked, required this.onToggle, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final sm = r.summary;
    final sev = AppColors.severity(sm.highestSeverity);
    return GestureDetector(
      onTap: onOpen, // tap anywhere on the security panel -> detailed report
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bg.withOpacity(0.86),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: (locked ? AppColors.low : AppColors.cyan).withOpacity(0.7)),
          boxShadow: [BoxShadow(color: AppColors.cyan.withOpacity(0.25), blurRadius: 24)],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Icon(Icons.router, color: AppColors.cyan),
            const SizedBox(width: 8),
            Expanded(child: Text(r.device.displayName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
            if (locked) Chip2('label matched', color: AppColors.low, icon: Icons.link),
          ]),
          Text('Model ${r.device.model}  |  HW ${r.device.hardwareVersion ?? 'n/a'}  |  FW ${r.device.firmwareVersion ?? 'n/a'}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          const Divider(height: 18, color: Colors.white12),
          Row(children: [
            _Metric('Vulns', '${sm.total}', AppColors.blue),
            _Metric('Highest', sm.highestSeverity, sev),
            _Metric('CVSS', sm.maxCvss?.toStringAsFixed(1) ?? 'n/a', sev),
            _Metric('Exploited', sm.kevCount > 0 ? 'YES (${sm.kevCount})' : 'No', sm.kevCount > 0 ? AppColors.critical : AppColors.low),
          ]),
          if (!r.complete)
            const Padding(padding: EdgeInsets.only(top: 8), child: Text('Incomplete analysis - not proof of safety', style: TextStyle(color: AppColors.critical, fontSize: 12, fontWeight: FontWeight.w700))),
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(children: [
                const Text('Recommendations', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const Spacer(),
                Icon(expanded ? Icons.expand_less : Icons.expand_more, color: AppColors.cyan),
              ]),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            child: expanded
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final rec in r.recommendations.take(4))
                      Padding(padding: const EdgeInsets.only(top: 6), child: Text('- ${rec.title}', style: const TextStyle(fontSize: 12.5))),
                  ])
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 8),
          const Text('Tap the panel for the full report', style: TextStyle(color: AppColors.cyan, fontSize: 11.5)),
        ]),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Metric(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          FittedBox(child: Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16))),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        ]),
      );
}
