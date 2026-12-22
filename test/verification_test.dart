import 'dart:io';
import 'dart:typed_data';

import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/verification/dhash_calculator.dart';
import 'package:betakilit/core/verification/file_screenshot_metadata.dart';
import 'package:betakilit/core/verification/ocr_provider.dart';
import 'package:betakilit/core/verification/screenshot_metadata.dart';
import 'package:betakilit/core/verification/verification_decision_engine.dart';
import 'package:betakilit/core/verification/verification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List _gradientPattern(int w, int h, {int seed = 1}) {
  final out = Uint8List(w * h);
  var s = seed * 1103515245 + 12345;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      s = (s * 1664525 + 1013904223) & 0x7fffffff;
      out[y * w + x] = 20 + ((s >> 8) % 210);
    }
  }
  return out;
}

/// [hex] değerinin ilk [flips] bitini çevirerek tam istenen Hamming mesafesinde
/// yeni bir 64-bit hex dHash üretir.
String _flipBits(String hex, int flips) {
  final chars = hex.split('');
  var left = flips;
  for (var i = 0; i < chars.length && left > 0; i++) {
    var nibble = int.parse(chars[i], radix: 16);
    for (var bit = 0; bit < 4 && left > 0; bit++) {
      nibble ^= (1 << bit);
      left--;
    }
    chars[i] = nibble.toRadixString(16);
  }
  return chars.join();
}

void main() {
  final t0 = DateTime.utc(2026, 2, 10, 12, 0);

  group('DHashCalculator', () {
    test('aynı görsel için deterministik 16 karakter hex üretir', () {
      final gray = _gradientPattern(36, 32, seed: 42);
      final h1 = DHashCalculator.fromGray(gray, 36, 32);
      final h2 = DHashCalculator.fromGray(Uint8List.fromList(gray), 36, 32);
      expect(h1.hex.length, 16);
      expect(h1.hex, h2.hex);
      expect(DHashCalculator.hamming(h1.hex, h2.hex), 0);
      expect(h1.isLowVariance, isFalse);
    });

    test('hafif piksel değişiminde küçük Hamming mesafesi verir', () {
      final base = _gradientPattern(36, 32, seed: 11);
      final slightlyChanged = Uint8List.fromList(base);
      // Yalnızca birkaç piksele çok küçük parlaklık değişimi uygula.
      for (var i = 0; i < 6; i++) {
        slightlyChanged[i] = (slightlyChanged[i] + 2).clamp(0, 255);
      }
      final h1 = DHashCalculator.fromGray(base, 36, 32);
      final h2 = DHashCalculator.fromGray(slightlyChanged, 36, 32);
      expect(DHashCalculator.hamming(h1.hex, h2.hex), lessThanOrEqualTo(5));
    });

    test('farklı görsellerde büyük Hamming mesafesi verir', () {
      final a = DHashCalculator.fromGray(_gradientPattern(36, 32, seed: 1), 36, 32);
      final b = DHashCalculator.fromGray(_gradientPattern(36, 32, seed: 99), 36, 32);
      expect(DHashCalculator.hamming(a.hex, b.hex), greaterThan(10));
    });

    test('tek renk/boş ve çok karanlık ekran düşük varyans tespit edilir', () {
      final blank = Uint8List.fromList(List<int>.filled(36 * 32, 200));
      final blankRes = DHashCalculator.fromGray(blank, 36, 32);
      expect(blankRes.isLowVariance, isTrue);

      final dark = Uint8List(36 * 32);
      for (var i = 0; i < dark.length; i++) {
        dark[i] = i.isEven ? 4 : 9;
      }
      final darkRes = DHashCalculator.fromGray(dark, 36, 32);
      expect(darkRes.isLowVariance, isTrue);
    });
  });

  group('VerificationDecisionEngine', () {
    late FakeClock clock;
    late VerificationDecisionEngine engine;
    late DHashResult goodHash;

    setUp(() {
      clock = FakeClock(t0);
      engine = VerificationDecisionEngine(clock);
      goodHash = DHashCalculator.fromGray(_gradientPattern(36, 32, seed: 7), 36, 32);
    });

    test('taze zaman damgası + benzersiz dHash + OCR eşleşmesi => passed', () {
      final out = engine.evaluate(
        VerificationInput(
          checkpointDay: 4,
          appName: 'Bütçem',
          dHash: goodHash,
          metadata: ScreenshotMetadata(
            createdAtUtc: t0.subtract(const Duration(minutes: 2)),
          ),
          ocr: const OcrResult(text: 'Bütçem Aylık Özet 1200 TL', blockCount: 3),
          previousHashes: [_flipBits(goodHash.hex, 24)],
        ),
      );
      expect(out.decision, VerificationDecision.passed);
      expect(out.reasonCode, VerificationReasonCode.ok);
      expect(out.screenPromptKey, 'verify.prompt.day4');
    });

    test('5 dakikadan eski zaman damgası => rejected', () {
      final out = engine.evaluate(
        VerificationInput(
          checkpointDay: 1,
          appName: 'Bütçem',
          dHash: goodHash,
          metadata: ScreenshotMetadata(
            createdAtUtc: t0.subtract(const Duration(minutes: 6)),
          ),
          ocr: const OcrResult(text: 'Bütçem Ana Ekran', blockCount: 2),
        ),
      );
      expect(out.decision, VerificationDecision.rejected);
      expect(out.reasonCode, VerificationReasonCode.timestampStale);
    });

    test('eksik metadata doğrudan reddedilmez => suspicious', () {
      final out = engine.evaluate(
        VerificationInput(
          checkpointDay: 7,
          appName: 'Bütçem',
          dHash: goodHash,
          metadata: const ScreenshotMetadata(),
          ocr: const OcrResult(text: 'Bütçem Özellik Ekranı', blockCount: 2),
        ),
      );
      expect(out.decision, VerificationDecision.suspicious);
      expect(out.reasonCode, VerificationReasonCode.timestampMissing);
    });

    test('aynı veya <=5 Hamming dHash => rejected', () {
      final near5 = _flipBits(goodHash.hex, 5);
      final out = engine.evaluate(
        VerificationInput(
          checkpointDay: 4,
          appName: 'Bütçem',
          dHash: goodHash,
          metadata: ScreenshotMetadata(
            createdAtUtc: t0.subtract(const Duration(seconds: 40)),
          ),
          ocr: const OcrResult(text: 'Bütçem Sekme', blockCount: 2),
          previousHashes: [near5],
        ),
      );
      expect(out.decision, VerificationDecision.rejected);
      expect(out.reasonCode, VerificationReasonCode.duplicateImage);
      expect(out.minHammingDistance, 5);
    });

    test('sınırda dHash (6-10 Hamming) => suspicious', () {
      final borderline = _flipBits(goodHash.hex, 8);
      final out = engine.evaluate(
        VerificationInput(
          checkpointDay: 11,
          appName: 'Bütçem',
          dHash: goodHash,
          metadata: ScreenshotMetadata(
            createdAtUtc: t0.subtract(const Duration(minutes: 1)),
          ),
          ocr: const OcrResult(text: 'Bütçem Kullanım', blockCount: 2),
          previousHashes: [borderline],
        ),
      );
      expect(out.decision, VerificationDecision.suspicious);
      expect(out.reasonCode, VerificationReasonCode.nearDuplicateImage);
      expect(out.minHammingDistance, 8);
    });

    test('düşük varyans tek renk ekran => suspicious', () {
      final blank = DHashCalculator.fromGray(
        Uint8List.fromList(List<int>.filled(36 * 32, 128)),
        36,
        32,
      );
      final out = engine.evaluate(
        VerificationInput(
          checkpointDay: 4,
          appName: 'Bütçem',
          dHash: blank,
          metadata: ScreenshotMetadata(
            createdAtUtc: t0.subtract(const Duration(seconds: 20)),
          ),
          ocr: const OcrResult(text: 'Bütçem', blockCount: 1),
        ),
      );
      expect(out.decision, VerificationDecision.suspicious);
      expect(out.reasonCode, VerificationReasonCode.lowVarianceScreen);
    });

    test('düşük metinli oyun ekranı => suspicious (geliştirici onayına düşer)', () {
      final out = engine.evaluate(
        VerificationInput(
          checkpointDay: 7,
          appName: 'Kelime Avı',
          dHash: goodHash,
          metadata: ScreenshotMetadata(
            createdAtUtc: t0.subtract(const Duration(minutes: 1)),
          ),
          ocr: const OcrResult(text: 'LVL 3', confidence: 0.7, blockCount: 1),
          lowTextMode: true,
        ),
      );
      expect(out.decision, VerificationDecision.suspicious);
      expect(out.reasonCode, VerificationReasonCode.ocrLowText);
    });

    test('gün bazlı ekran yönlendirmeleri tüm kontrol günlerini kapsar', () {
      expect(VerificationDecisionEngine.screenPromptKeyForDay(1),
          'verify.prompt.day1');
      expect(VerificationDecisionEngine.screenPromptKeyForDay(4),
          'verify.prompt.day4');
      expect(VerificationDecisionEngine.screenPromptKeyForDay(7),
          'verify.prompt.day7');
      expect(VerificationDecisionEngine.screenPromptKeyForDay(11),
          'verify.prompt.day11');
      expect(VerificationDecisionEngine.screenPromptKeyForDay(14),
          'verify.prompt.day14');
    });

    test('VerificationService senaryoları uçtan uca doğru karar üretir', () async {
      final service = VerificationService(
        clock: clock,
        ocrProvider: MockOcrProvider(),
        metadataReader: MockScreenshotMetadataReader(),
      );
      final clean = await service.runScenario(
        scenario: VerificationScenario.clean,
        checkpointDay: 1,
        appName: 'Bütçem',
      );
      expect(clean.decision, VerificationDecision.passed);

      final dup = await service.runScenario(
        scenario: VerificationScenario.duplicate,
        checkpointDay: 4,
        appName: 'Bütçem',
        previousHashes: [clean.dHash],
      );
      expect(dup.decision, VerificationDecision.rejected);

      final stale = await service.runScenario(
        scenario: VerificationScenario.staleTimestamp,
        checkpointDay: 4,
        appName: 'Bütçem',
      );
      expect(stale.decision, VerificationDecision.rejected);

      final game = await service.runScenario(
        scenario: VerificationScenario.lowTextGame,
        checkpointDay: 7,
        appName: 'Kelime Avı',
      );
      expect(game.decision, VerificationDecision.suspicious);
    });
  });

  group('FileScreenshotMetadataReader & gerçek görsel akışı', () {
    test('eksik veya boş dosya yolunda çökmez, null metadata döner', () async {
      const reader = FileScreenshotMetadataReader();
      final empty = await reader.read('');
      expect(empty.isMissing, isTrue);

      final missing = await reader.read('olmayan_dosya_123456789.png');
      expect(missing.isMissing, isTrue);
    });

    test('gerçek dosya için UTC zaman damgası okur', () async {
      final dir = await Directory.systemTemp.createTemp('betakilit_meta_');
      try {
        final f = File('${dir.path}/sample.png');
        await f.writeAsBytes([1, 2, 3]);
        const reader = FileScreenshotMetadataReader();
        final meta = await reader.read(f.path);
        expect(meta.isMissing, isFalse);
        expect(meta.createdAtUtc!.isUtc, isTrue);
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('OCR hata verirse çökmeden suspicious fallback döner', () async {
      final clock = FakeClock(t0);
      final meta = MockScreenshotMetadataReader()
        ..put('real.png', t0.subtract(const Duration(seconds: 30)));
      final service = VerificationService(
        clock: clock,
        ocrProvider: _ThrowingOcrProvider(),
        metadataReader: meta,
      );

      final synthetic = img.Image(width: 24, height: 24);
      for (var y = 0; y < 24; y++) {
        for (var x = 0; x < 24; x++) {
          final v = ((x * 11 + y * 19) % 220) + 20;
          synthetic.setPixelRgb(x, y, v, (v * 2) % 255, (v * 3) % 255);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(synthetic));

      final out = await service.evaluatePickedImage(
        sourcePath: 'real.png',
        imageBytes: pngBytes,
        checkpointDay: 4,
        appName: 'Bütçem',
      );
      expect(out.dHash.length, 16);
      expect(out.decision, VerificationDecision.suspicious);
      expect(out.reasonCode, VerificationReasonCode.ocrLowText);
    });
  });
}

class _ThrowingOcrProvider implements OcrProvider {
  @override
  bool get isReal => true;

  @override
  Future<OcrResult> recognize(String source) =>
      Future.error(StateError('Platform channel unavailable'));
}
