import 'package:flutter_test/flutter_test.dart';
import 'package:cyberlens_ar/services/label_parser.dart';

void main() {
  test('parses a full label and redacts serial/MAC', () {
    final r = LabelParser.parse('AcmeNet\nModel: AX-3000\nHW Ver: 1.2\nFW: 1.3.0\nS/N: ACX30001234567\nMAC: 00:1A:2B:3C:4D:5E');
    expect(r.manufacturer, 'AcmeNet');
    expect(r.model, 'AX-3000');
    expect(r.hardwareVersion, '1.2');
    expect(r.firmwareVersion, '1.3.0');
    expect(r.serialDetected, true);
    expect(r.redactedText.contains('ACX30001234567'), false);
    expect(r.redactedText.contains('00:1A:2B'), false);
  });

  test('firmware number is not mistaken for hardware revision', () {
    final r = LabelParser.parse('Globex\nModel: GX-100\nFW Ver: 2.0.1');
    expect(r.hardwareVersion, null);
    expect(r.firmwareVersion, '2.0.1');
  });

  test('guessed model has low confidence', () {
    final r = LabelParser.parse('Cisco\nSomething WS-C2960 blah');
    expect(r.confidence['model']! < 0.5, true);
  });
}
