import 'dart:typed_data';

import '../services/clock.dart';
import 'dhash_calculator.dart';
import 'image_decoder.dart';
import 'ocr_provider.dart';
import 'screenshot_metadata.dart';
import 'verification_decision_engine.dart';

/// Yerel test/demo için seçilebilir görsel doğrulama senaryoları.
enum VerificationScenario {
  clean,
  duplicate,
  staleTimestamp,
  lowTextGame,
}

/// Cihaz içi doğrulama boru hattı:
/// dHash -> Zaman Damgası (UTC Clock) -> OCR -> 3 Sonuçlu Karar Motoru.
class VerificationService {
  VerificationService({
    required this.clock,
    required this.ocrProvider,
    required this.metadataReader,
  }) : decisionEngine = VerificationDecisionEngine(clock);

  final Clock clock;
  final OcrProvider ocrProvider;
  final ScreenshotMetadataReader metadataReader;
  final VerificationDecisionEngine decisionEngine;

  /// Gerçek veya mock kaynak dosyasını değerlendirir.
  Future<VerificationOutcome> evaluateSource({
    required String source,
    required DHashResult dHash,
    required int checkpointDay,
    required String appName,
    List<String> previousHashes = const [],
    List<String> expectedKeywords = const [],
    String? sessionCode,
    bool lowTextMode = false,
  }) async {
    final metadata = await _safeReadMetadata(source);
    final ocr = await _safeRecognize(source);
    return decisionEngine.evaluate(
      VerificationInput(
        checkpointDay: checkpointDay,
        appName: appName,
        dHash: dHash,
        metadata: metadata,
        ocr: ocr,
        previousHashes: previousHashes,
        expectedKeywords: expectedKeywords,
        sessionCode: sessionCode,
        lowTextMode: lowTextMode,
      ),
    );
  }

  /// Kullanıcının seçtiği gerçek görsel baytları üzerinden:
  /// 1. 64-bit dHash üretir (ham görseli saklamaz),
  /// 2. Dosya zaman damgasını UTC okur (yoksa `suspicious`),
  /// 3. OCR çalıştırır (hata/desteklenmeyen ortamda çökmeden `suspicious` fallback).
  Future<VerificationOutcome> evaluatePickedImage({
    required String sourcePath,
    required Uint8List imageBytes,
    required int checkpointDay,
    required String appName,
    List<String> previousHashes = const [],
    List<String> expectedKeywords = const [],
    String? sessionCode,
    bool lowTextMode = false,
  }) async {
    final dHash = dHashFromEncoded(imageBytes);
    final metadata = await _safeReadMetadata(sourcePath);
    final ocr = await _safeRecognize(sourcePath);
    return decisionEngine.evaluate(
      VerificationInput(
        checkpointDay: checkpointDay,
        appName: appName,
        dHash: dHash,
        metadata: metadata,
        ocr: ocr,
        previousHashes: previousHashes,
        expectedKeywords: expectedKeywords,
        sessionCode: sessionCode,
        lowTextMode: lowTextMode,
      ),
    );
  }

  Future<ScreenshotMetadata> _safeReadMetadata(String source) async {
    try {
      return await metadataReader.read(source);
    } catch (_) {
      return const ScreenshotMetadata();
    }
  }

  Future<OcrResult> _safeRecognize(String source) async {
    try {
      return await ocrProvider.recognize(source);
    } catch (_) {
      // OCR hatası veya masaüstü/test ortamında çökmeden geliştirici onayına düşür.
      return const OcrResult(text: '', confidence: 0.0, blockCount: 0);
    }
  }

  /// Ekran 3 ve Ekran 5'te canlı test için sentetik görsel + mock OCR/metadata ile
  /// gerçek [DHashCalculator] ve [VerificationDecisionEngine] akışını çalıştırır.
  Future<VerificationOutcome> runScenario({
    required VerificationScenario scenario,
    required int checkpointDay,
    required String appName,
    List<String> previousHashes = const [],
    String? sessionCode,
    bool lowTextMode = false,
  }) async {
    final now = clock.now();
    final source = 'sim://$scenario/$checkpointDay';

    final mockMeta = metadataReader is MockScreenshotMetadataReader
        ? metadataReader as MockScreenshotMetadataReader
        : MockScreenshotMetadataReader();
    final mockOcr = ocrProvider is MockOcrProvider
        ? ocrProvider as MockOcrProvider
        : MockOcrProvider();

    late DHashResult dHash;
    var effectiveLowText = lowTextMode;
    var hashes = List<String>.of(previousHashes);

    switch (scenario) {
      case VerificationScenario.clean:
        dHash = DHashCalculator.fromGray(
          _patternGray(seed: checkpointDay * 17 + previousHashes.length * 31),
          18,
          16,
        );
        mockMeta.put(source, now.subtract(const Duration(minutes: 1)));
        mockOcr.put(
          source,
          OcrResult(
            text: '$appName ${sessionCode ?? ''} Ana Ekran QA',
            confidence: 0.96,
            blockCount: 3,
          ),
        );
      case VerificationScenario.duplicate:
        final baseHash = previousHashes.isNotEmpty
            ? previousHashes.last
            : DHashCalculator.fromGray(_patternGray(seed: 7), 18, 16).hex;
        if (hashes.isEmpty) hashes = [baseHash];
        dHash = DHashResult(hex: baseHash, mean: 128, stdDev: 42);
        mockMeta.put(source, now.subtract(const Duration(seconds: 30)));
        mockOcr.put(
          source,
          OcrResult(text: '$appName tekrar ekran', confidence: 0.94, blockCount: 2),
        );
      case VerificationScenario.staleTimestamp:
        dHash = DHashCalculator.fromGray(_patternGray(seed: checkpointDay * 23), 18, 16);
        mockMeta.put(source, now.subtract(const Duration(minutes: 12)));
        mockOcr.put(
          source,
          OcrResult(text: '$appName eski ekran', confidence: 0.95, blockCount: 2),
        );
      case VerificationScenario.lowTextGame:
        dHash = DHashCalculator.fromGray(_patternGray(seed: checkpointDay * 29 + 5), 18, 16);
        mockMeta.put(source, now.subtract(const Duration(minutes: 1)));
        mockOcr.put(
          source,
          const OcrResult(text: 'LVL 2', confidence: 0.65, blockCount: 1),
        );
        effectiveLowText = true;
    }

    final metadata = await mockMeta.read(source);
    final ocr = await mockOcr.recognize(source);
    return decisionEngine.evaluate(
      VerificationInput(
        checkpointDay: checkpointDay,
        appName: appName,
        dHash: dHash,
        metadata: metadata,
        ocr: ocr,
        previousHashes: hashes,
        sessionCode: sessionCode,
        lowTextMode: effectiveLowText,
      ),
    );
  }

  /// Deterministik, yeterli varyanslı sentetik 18x16 gri görüntü üretir.
  static Uint8List _patternGray({required int seed}) {
    const w = 18;
    const h = 16;
    final out = Uint8List(w * h);
    var state = seed * 1103515245 + 12345;
    for (var i = 0; i < out.length; i++) {
      state = (state * 1664525 + 1013904223) & 0x7fffffff;
      out[i] = 24 + (state % 208);
    }
    return out;
  }
}
