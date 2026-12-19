import '../models/device_info.dart';

/// Result of parsing OCR text. Serial numbers / MAC addresses are detected, then redacted.
class ParsedLabel {
  final String? manufacturer, model, hardwareVersion, firmwareVersion;
  final bool serialDetected;
  final Map<String, double> confidence;
  final List<String> warnings;
  final String redactedText;

  const ParsedLabel({
    this.manufacturer,
    this.model,
    this.hardwareVersion,
    this.firmwareVersion,
    this.serialDetected = false,
    this.confidence = const {},
    this.warnings = const [],
    this.redactedText = '',
  });

  /// Quality score used to pick the better of two OCR passes (original vs preprocessed).
  double get score => confidence.values.fold(0.0, (a, b) => a + b);

  DeviceInfo toDevice() => DeviceInfo(
        manufacturer: manufacturer ?? '',
        model: model ?? '',
        hardwareVersion: hardwareVersion,
        firmwareVersion: firmwareVersion,
      );
}

/// Dart twin of backend/services/parser.py - keep both in sync.
class LabelParser {
  static const Map<String, List<String>> manufacturers = {
    'TP-Link': ['tplink', 'tpl1nk'],
    'Cisco': ['cisco'],
    'Netgear': ['netgear'],
    'D-Link': ['dlink'],
    'Huawei': ['huawei'],
    'ASUS': ['asus', 'asustek'],
    'Linksys': ['linksys'],
    'Ubiquiti': ['ubiquiti', 'unifi'],
    'MikroTik': ['mikrotik'],
    'Zyxel': ['zyxel'],
    'Juniper': ['juniper'],
    'Aruba': ['aruba'],
    'ZTE': ['zte'],
    'Tenda': ['tenda'],
    'Belkin': ['belkin'],
    'Fortinet': ['fortinet', 'fortigate'],
    // Fictional demo vendors used by the bundled sample labels
    'AcmeNet': ['acmenet'],
    'Contoso Networks': ['contoso'],
    'Globex': ['globex'],
  };

  static final _fw = RegExp(
      r'(?:\bfw\b|firmware|\bsw\b|software)\s*(?:ver(?:sion)?\.?)?\s*[:#]?\s*v?(\d+(?:\.\d+){1,3}[A-Za-z0-9._\-]*)',
      caseSensitive: false);
  static final _hw = RegExp(
      r'(?:\bh/?w\b|hardware)?\s*\b(?:ver(?:sion)?|rev(?:ision)?)\b\.?\s*[:#]?\s*v?(\d+(?:\.\d+)*)',
      caseSensitive: false);
  static final _hwV = RegExp(r'\bv(\d+\.\d+)\b', caseSensitive: false);
  static final _modelKey = RegExp(
      r'(?:\bmodel(?:\s*(?:no\.?|number|name))?|\bmod\.|\bp/n|\bpart\s*(?:no\.?|number))\s*[:#]?\s*([A-Za-z0-9][A-Za-z0-9\-_/. ]{1,40})',
      caseSensitive: false);
  static final _modelCut = RegExp(
      r'\b(?:h/?w|ver(?:sion)?|rev(?:ision)?|fw|firmware|input|output|power)\b',
      caseSensitive: false);
  static final _modelFallback = RegExp(r'\b[A-Z]{1,6}[- ]?\d{2,5}[A-Z0-9\-]{0,6}\b');
  static final _serial = RegExp(
      r'(?:\bs/?n\b|serial(?:\s*(?:no\.?|number))?)\s*[:#.]?\s*([A-Z0-9\-]{6,})',
      caseSensitive: false);
  static final _mac = RegExp(r'\b(?:[0-9A-F]{2}[:\-]){5}[0-9A-F]{2}\b', caseSensitive: false);
  static final _noise = RegExp(
      r'^(?:DC|AC|IP|IEEE|LAN|WAN|USB|MAC|WPS|SSID|FCC|CE|RoHS)\d*$|^\d+V$|^DC\d+V?$',
      caseSensitive: false);

  static String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static ParsedLabel parse(String text) {
    final warnings = <String>[];
    final conf = <String, double>{};
    final serialDetected = _serial.hasMatch(text);
    var clean = text.replaceAllMapped(_serial, (m) => m.group(0)!.replaceFirst(m.group(1)!, '***'));
    clean = clean.replaceAll(_mac, '**:**:**:**:**:**');
    final lines =
        clean.split(RegExp(r'[\r\n]+')).map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

    // Manufacturer
    String? manufacturer;
    final blob = norm(clean);
    for (final e in manufacturers.entries) {
      if (e.value.any(blob.contains)) {
        manufacturer = e.key;
        conf['manufacturer'] = 0.9;
        break;
      }
    }
    if (manufacturer == null) warnings.add('Manufacturer not recognised - please select or type it.');

    // Firmware first, so its number is not mistaken for a hardware revision
    String? firmware;
    final fwLines = <int>{};
    for (var i = 0; i < lines.length; i++) {
      final m = _fw.firstMatch(lines[i]);
      if (m != null) {
        firmware = m.group(1)!.replaceAll(RegExp(r'[.\-_]+$'), '');
        conf['firmware_version'] = 0.8;
        fwLines.add(i);
        break;
      }
    }

    // Model
    String? model;
    for (final l in lines) {
      final m = _modelKey.firstMatch(l);
      if (m != null) {
        final val = m.group(1)!.split(_modelCut).first.replaceAll(RegExp(r'^[\s\-_/.:]+|[\s\-_/.:]+$'), '');
        if (val.length >= 2) {
          model = val;
          conf['model'] = 0.85;
          break;
        }
      }
    }
    if (model == null) {
      outer:
      for (final l in lines) {
        for (final mm in _modelFallback.allMatches(l)) {
          final tok = mm.group(0)!.trim();
          if (!_noise.hasMatch(tok)) {
            model = tok;
            conf['model'] = 0.4;
            warnings.add('Model was guessed from free text - verify it before analysis.');
            break outer;
          }
        }
      }
    }
    if (model == null) warnings.add('Model not found - please enter it manually.');
    if (manufacturer != null && model != null) {
      final mn = norm(manufacturer), mo = norm(model);
      if (mo.startsWith(mn) && mo.length > mn.length + 1) {
        model = model.replaceFirst(RegExp('^\\s*${RegExp.escape(manufacturer)}[\\s\\-_]*', caseSensitive: false), '');
        if (model.isEmpty) model = null;
      }
    }

    // Hardware revision
    String? hw;
    for (var i = 0; i < lines.length && hw == null; i++) {
      if (fwLines.contains(i)) continue;
      final m = _hw.firstMatch(lines[i]);
      if (m != null) {
        hw = m.group(1);
        conf['hardware_version'] = 0.8;
      }
    }
    for (var i = 0; i < lines.length && hw == null; i++) {
      if (fwLines.contains(i)) continue;
      final m = _hwV.firstMatch(lines[i]);
      if (m != null) {
        hw = m.group(1);
        conf['hardware_version'] = 0.5;
      }
    }
    if (hw == null) warnings.add("Hardware revision not found - results will be 'potential' only.");
    if (firmware == null) {
      warnings.add('No firmware version on label - firmware status cannot be determined.');
    }

    return ParsedLabel(
      manufacturer: manufacturer,
      model: model,
      hardwareVersion: hw,
      firmwareVersion: firmware,
      serialDetected: serialDetected,
      confidence: conf,
      warnings: warnings,
      redactedText: clean,
    );
  }
}
