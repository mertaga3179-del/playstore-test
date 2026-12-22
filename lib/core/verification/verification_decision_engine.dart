// Saf Dart 3 sonuçlu doğrulama karar motoru. Flutter bağımlılığı yoktur.
import '../services/clock.dart';
import 'dhash_calculator.dart';
import 'ocr_provider.dart';
import 'screenshot_metadata.dart';

enum VerificationDecision { passed, suspicious, rejected }

enum VerificationReasonCode {
  ok,
  timestampStale,
  timestampFuture,
  timestampMissing,
  duplicateImage,
  nearDuplicateImage,
  lowVarianceScreen,
  ocrLowText,
  ocrMismatch,
}

extension VerificationReasonCodeL10n on VerificationReasonCode {
  String get l10nKey => 'verify.reason.$name';
}

class VerificationInput {
  const VerificationInput({
    required this.checkpointDay,
    required this.appName,
    required this.dHash,
    required this.metadata,
    required this.ocr,
    this.previousHashes = const [],
    this.expectedKeywords = const [],
    this.sessionCode,
    this.lowTextMode = false,
  });

  final int checkpointDay;
  final String appName;
  final DHashResult dHash;
  final ScreenshotMetadata metadata;
  final OcrResult ocr;
  final List<String> previousHashes;
  final List<String> expectedKeywords;
  final String? sessionCode;
  final bool lowTextMode;
}

class VerificationOutcome {
  const VerificationOutcome({
    required this.decision,
    required this.reasonCode,
    required this.dHash,
    required this.timestampVerdict,
    required this.ocrCharCount,
    required this.screenPromptKey,
    this.minHammingDistance,
    this.allReasons = const [],
  });

  final VerificationDecision decision;
  final VerificationReasonCode reasonCode;

  /// Yalnızca 64-bit hex özet saklanır; ham görsel tutulmaz.
  final String dHash;
  final TimestampVerdict timestampVerdict;
  final int ocrCharCount;
  final String screenPromptKey;
  final int? minHammingDistance;
  final List<VerificationReasonCode> allReasons;
}

class VerificationDecisionEngine {
  VerificationDecisionEngine(this.clock);

  final Clock clock;

  static const int rejectHammingMax = 5;
  static const int suspiciousHammingMax = 10;
  static const int minOcrChars = 8;

  /// Gün bazlı farklı ekran yönlendirmesi (l10n anahtarı).
  static String screenPromptKeyForDay(int day) {
    switch (day) {
      case 1:
        return 'verify.prompt.day1';
      case 4:
        return 'verify.prompt.day4';
      case 7:
        return 'verify.prompt.day7';
      case 11:
        return 'verify.prompt.day11';
      case 14:
        return 'verify.prompt.day14';
      default:
        return 'verify.prompt.day4';
    }
  }

  /// 4 sinyali birleştirir:
  /// 1. Zaman damgası (`Clock` UTC, <= 5 dk uygun, > 5 dk red, eksik şüpheli)
  /// 2. dHash benzerliği (<= 5 red, 6..10 şüpheli, düşük varyans şüpheli)
  /// 3. OCR eşleşmesi (uygulama adı / beklenen kelimeler; düşük metinli oyun şüpheli)
  /// 4. Gün bazlı ekran yönlendirmesi
  VerificationOutcome evaluate(VerificationInput input) {
    final promptKey = screenPromptKeyForDay(input.checkpointDay);
    final rejectedReasons = <VerificationReasonCode>[];
    final suspiciousReasons = <VerificationReasonCode>[];

    // 1. Zaman damgası (Clock UTC)
    final tsVerdict = TimestampPolicy.evaluate(input.metadata, clock);
    switch (tsVerdict) {
      case TimestampVerdict.stale:
        rejectedReasons.add(VerificationReasonCode.timestampStale);
      case TimestampVerdict.future:
        rejectedReasons.add(VerificationReasonCode.timestampFuture);
      case TimestampVerdict.missing:
        suspiciousReasons.add(VerificationReasonCode.timestampMissing);
      case TimestampVerdict.fresh:
        break;
    }

    // 2. dHash benzerliği + düşük varyans
    int? minDist;
    for (final prev in input.previousHashes) {
      if (prev.length != 16) continue;
      final d = DHashCalculator.hamming(input.dHash.hex, prev);
      if (minDist == null || d < minDist) minDist = d;
    }

    if (input.dHash.isLowVariance) {
      suspiciousReasons.add(VerificationReasonCode.lowVarianceScreen);
    } else if (minDist != null) {
      if (minDist <= rejectHammingMax) {
        rejectedReasons.add(VerificationReasonCode.duplicateImage);
      } else if (minDist <= suspiciousHammingMax) {
        suspiciousReasons.add(VerificationReasonCode.nearDuplicateImage);
      }
    }

    // 3. OCR eşleşmesi
    final normalizedText = _normalize(input.ocr.text);
    final targets = <String>[
      if (input.appName.trim().isNotEmpty) _normalize(input.appName),
      if (input.sessionCode != null && input.sessionCode!.trim().isNotEmpty)
        _normalize(input.sessionCode!),
      for (final kw in input.expectedKeywords)
        if (kw.trim().isNotEmpty) _normalize(kw),
    ];

    final matched =
        targets.any((t) => t.isNotEmpty && normalizedText.contains(t));

    if (!matched) {
      if (input.lowTextMode && input.ocr.charCount < minOcrChars) {
        suspiciousReasons.add(VerificationReasonCode.ocrLowText);
      } else if (input.ocr.charCount < minOcrChars) {
        suspiciousReasons.add(VerificationReasonCode.ocrLowText);
      } else {
        suspiciousReasons.add(VerificationReasonCode.ocrMismatch);
      }
    }

    if (rejectedReasons.isNotEmpty) {
      return VerificationOutcome(
        decision: VerificationDecision.rejected,
        reasonCode: rejectedReasons.first,
        dHash: input.dHash.hex,
        timestampVerdict: tsVerdict,
        ocrCharCount: input.ocr.charCount,
        screenPromptKey: promptKey,
        minHammingDistance: minDist,
        allReasons: [...rejectedReasons, ...suspiciousReasons],
      );
    }

    if (suspiciousReasons.isNotEmpty) {
      return VerificationOutcome(
        decision: VerificationDecision.suspicious,
        reasonCode: suspiciousReasons.first,
        dHash: input.dHash.hex,
        timestampVerdict: tsVerdict,
        ocrCharCount: input.ocr.charCount,
        screenPromptKey: promptKey,
        minHammingDistance: minDist,
        allReasons: suspiciousReasons,
      );
    }

    return VerificationOutcome(
      decision: VerificationDecision.passed,
      reasonCode: VerificationReasonCode.ok,
      dHash: input.dHash.hex,
      timestampVerdict: tsVerdict,
      ocrCharCount: input.ocr.charCount,
      screenPromptKey: promptKey,
      minHammingDistance: minDist,
      allReasons: const [VerificationReasonCode.ok],
    );
  }

  static String _normalize(String s) => s
      .replaceAll('İ', 'i')
      .replaceAll('I', 'i')
      .replaceAll('ı', 'i')
      .replaceAll('Ş', 's')
      .replaceAll('ş', 's')
      .replaceAll('Ğ', 'g')
      .replaceAll('ğ', 'g')
      .replaceAll('Ü', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('Ö', 'o')
      .replaceAll('ö', 'o')
      .replaceAll('Ç', 'c')
      .replaceAll('ç', 'c')
      .toLowerCase();
}
