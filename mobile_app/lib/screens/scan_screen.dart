import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import '../widgets/reticle.dart';
import 'confirm_screen.dart';

/// Screen 3: live camera + capture / gallery / bundled sample labels, with preview step.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  CameraController? _cam;
  String? _cameraError;
  String? _preview; // captured / imported image awaiting confirmation

  static const _samples = {
    'AcmeNet AX-3000 (demo)': 'label_acmenet_ax3000.png',
    'AcmeNet AX-3000 - noisy/rotated (demo)': 'label_acmenet_ax3000_noisy.png',
    'Contoso CS-2408 switch (demo)': 'label_contoso_cs2408.png',
    'Globex GX-100, no firmware (demo)': 'label_globex_gx100.png',
    'TP-Link Archer C7 (test label, for live mode)': 'label_tplink_archer_c7_TESTLABEL.png',
  };

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) throw CameraException('none', 'No camera found on this device.');
      final c = CameraController(cams.first, ResolutionPreset.high, enableAudio: false);
      await c.initialize();
      if (!mounted) return;
      setState(() => _cam = c);
    } on CameraException catch (e) {
      setState(() => _cameraError = e.code == 'CameraAccessDenied'
          ? 'Camera permission denied. Enable it in system settings, or import an image / use a sample label.'
          : 'Camera unavailable (${e.description ?? e.code}). You can still import an image or use a sample label.');
    } catch (e) {
      setState(() => _cameraError = 'Camera unavailable: $e');
    }
  }

  @override
  void dispose() {
    _cam?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    final c = _cam;
    if (c == null || !c.value.isInitialized || c.value.isTakingPicture) return;
    try {
      HapticFeedback.mediumImpact();
      final f = await c.takePicture();
      setState(() => _preview = f.path);
    } on CameraException catch (e) {
      if (mounted) showError(context, 'Capture failed: ${e.description ?? e.code}');
    }
  }

  Future<void> _gallery() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f != null) setState(() => _preview = f.path);
  }

  Future<void> _sample() async {
    final pick = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('Bundled sample labels', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
          for (final e in _samples.entries)
            ListTile(leading: const Icon(Icons.label_outline, color: AppColors.cyan), title: Text(e.key), onTap: () => Navigator.pop(context, e.value)),
        ]),
      ),
    );
    if (pick == null) return;
    final data = await rootBundle.load('assets/sample_labels/$pick');
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$pick');
    await f.writeAsBytes(data.buffer.asUint8List(), flush: true);
    setState(() => _preview = f.path);
  }

  Future<void> _useImage() async {
    final s = context.read<AppState>();
    final ok = await s.processImage(_preview!);
    if (!mounted) return;
    if (ok) {
      Navigator.push(context, fadeRoute(const ConfirmScreen()));
    } else {
      showError(context, s.error ?? 'Could not read the image.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AppState>().busy == Busy.ocr;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.transparent, title: const Text('Scan label')),
      extendBodyBehindAppBar: true,
      body: busy
          ? const LoadingPulse('Reading label text...')
          : _preview != null
              ? _previewView()
              : _cameraView(),
    );
  }

  Widget _previewView() => SafeArea(
        child: Column(children: [
          const SizedBox(height: 56),
          Expanded(child: Padding(padding: const EdgeInsets.all(12), child: ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.file(File(_preview!), fit: BoxFit.contain)))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
            child: Row(children: [
              Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.refresh), label: const Text('Retake'), onPressed: () => setState(() => _preview = null))),
              const SizedBox(width: 12),
              Expanded(child: FilledButton.icon(icon: const Icon(Icons.text_snippet_outlined), label: const Text('Extract text'), onPressed: _useImage)),
            ]),
          ),
        ]),
      );

  Widget _cameraView() {
    final c = _cam;
    return Stack(fit: StackFit.expand, children: [
      if (c != null && c.value.isInitialized)
        Center(child: CameraPreview(c))
      else
        Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: _cameraError != null
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.no_photography_outlined, size: 54, color: AppColors.muted),
                    const SizedBox(height: 12),
                    Text(_cameraError!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
                  ])
                : const CircularProgressIndicator(color: AppColors.cyan),
          ),
        ),
      if (c != null) const Reticle(),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black87, Colors.transparent])),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Fit the whole label inside the frame. Avoid glare.', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _RoundBtn(icon: Icons.photo_library_outlined, label: 'Gallery', onTap: _gallery),
                GestureDetector(
                  onTap: _capture,
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.cyan, width: 4), color: Colors.white24),
                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 32),
                  ),
                ),
                _RoundBtn(icon: Icons.label_outline, label: 'Samples', onTap: _sample),
              ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _RoundBtn({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
      );
}
