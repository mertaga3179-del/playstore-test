import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'ocr_provider.dart';

/// Google ML Kit cihaz içi OCR adaptörü.
/// Yerel birim testlerinde ve masaüstü/web ortamlarında [MockOcrProvider] kullanılır.
class MlKitOcrProvider implements OcrProvider {
  MlKitOcrProvider({TextRecognitionScript script = TextRecognitionScript.latin})
      : _recognizer = TextRecognizer(script: script);

  final TextRecognizer _recognizer;

  @override
  bool get isReal => true;

  @override
  Future<OcrResult> recognize(String source) async {
    final input = InputImage.fromFilePath(source);
    final recognized = await _recognizer.processImage(input);

    var confSum = 0.0;
    var confCount = 0;
    for (final block in recognized.blocks) {
      for (final line in block.lines) {
        final c = line.confidence;
        if (c != null) {
          confSum += c;
          confCount++;
        }
      }
    }

    final hasText = recognized.text.trim().isNotEmpty;
    final confidence =
        confCount > 0 ? (confSum / confCount).clamp(0.0, 1.0) : (hasText ? 1.0 : 0.0);

    return OcrResult(
      text: recognized.text,
      confidence: confidence,
      blockCount: recognized.blocks.length,
    );
  }

  Future<void> dispose() => _recognizer.close();
}
