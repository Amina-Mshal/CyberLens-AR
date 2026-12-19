import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'image_preprocessor.dart';
import 'label_parser.dart';

class OcrOutcome {
  final ParsedLabel parsed;
  final bool usedPreprocessed;
  OcrOutcome(this.parsed, this.usedPreprocessed);
}

/// On-device OCR (Google ML Kit, Latin script). Works offline.
/// Strategy: OCR the original AND the preprocessed image, parse both, keep the better parse.
class OcrService {
  Future<String> _recognise(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(path));
      return result.text;
    } finally {
      await recognizer.close();
    }
  }

  Future<OcrOutcome> scan(String imagePath) async {
    final originalText = await _recognise(imagePath);
    final originalParsed = LabelParser.parse(originalText);

    final prePath = await ImagePreprocessor.prepare(imagePath);
    if (prePath == imagePath) return OcrOutcome(originalParsed, false);
    final preParsed = LabelParser.parse(await _recognise(prePath));

    return preParsed.score > originalParsed.score
        ? OcrOutcome(preParsed, true)
        : OcrOutcome(originalParsed, false);
  }
}
