import 'dart:convert';
import 'package:flutter/foundation.dart' show kReleaseMode;

class IntegrityVerdict {
  const IntegrityVerdict({
    required this.meetsDeviceIntegrity,
    required this.deviceHash,
    required this.isBypassed,
    required this.reasonCode,
  });

  final bool meetsDeviceIntegrity;

  /// 1 fiziksel cihaz = 1 aktif testçi kilidi için tek yönlü cihaz özeti.
  final String deviceHash;

  /// Yalnızca yerel geliştirmede true olabilir; release/üretimde asla true olmaz.
  final bool isBypassed;

  final String reasonCode;
}

/// Google Play Integrity + cihaz kilidi soyutlaması.
/// Gerçek Play Integrity SDK (V2) yalnızca bu arayüzü uygular.
abstract class PlayIntegrityService {
  Future<IntegrityVerdict> verifyDevice({required String nonce});

  /// Fiziksel cihazı tek yönlü özetle temsil eder (1 cihaz = 1 aktif testçi).
  String computeDeviceHash({
    required String installationId,
    required String deviceFingerprint,
  });
}

/// Yerel geliştirme ve birim testleri için mock servis.
/// Üretim/release modunda ([isProduction] veya [kReleaseMode]) bypass kesin olarak kapalıdır.
class MockPlayIntegrityService implements PlayIntegrityService {
  MockPlayIntegrityService({
    this.allowDevBypass = true,
    this.isProduction = kReleaseMode,
    this.simulatedInstallationId = 'dev-install-001',
    this.simulatedFingerprint = 'dev-device-fingerprint',
  });

  final bool allowDevBypass;
  final bool isProduction;
  final String simulatedInstallationId;
  final String simulatedFingerprint;

  bool get effectiveProduction => kReleaseMode || isProduction;

  bool get canBypass => !effectiveProduction && allowDevBypass;

  @override
  Future<IntegrityVerdict> verifyDevice({required String nonce}) async {
    final hash = computeDeviceHash(
      installationId: simulatedInstallationId,
      deviceFingerprint: simulatedFingerprint,
    );

    if (effectiveProduction) {
      return IntegrityVerdict(
        meetsDeviceIntegrity: false,
        deviceHash: hash,
        isBypassed: false,
        reasonCode: 'release_bypass_blocked',
      );
    }

    if (nonce.trim().isEmpty) {
      return IntegrityVerdict(
        meetsDeviceIntegrity: false,
        deviceHash: hash,
        isBypassed: false,
        reasonCode: 'invalid_nonce',
      );
    }

    if (!allowDevBypass) {
      return IntegrityVerdict(
        meetsDeviceIntegrity: false,
        deviceHash: hash,
        isBypassed: false,
        reasonCode: 'integrity_verification_required',
      );
    }

    return IntegrityVerdict(
      meetsDeviceIntegrity: true,
      deviceHash: hash,
      isBypassed: true,
      reasonCode: 'dev_bypass_ok',
    );
  }

  /// Ek paket gerektirmeden deterministik 64-bit x 2 (32 hex karakter) cihaz özeti üretir.
  /// Üretimde sunucu tarafında SHA-256 + sunucu tuzu (salt) ile saklanır.
  @override
  String computeDeviceHash({
    required String installationId,
    required String deviceFingerprint,
  }) {
    final bytes = utf8.encode('$installationId|$deviceFingerprint');
    var h1 = 0xcbf29ce4;
    var h2 = 0x84222325;
    var h3 = 0x243f6a88;
    var h4 = 0x85a308d3;
    for (final b in bytes) {
      h1 = ((h1 ^ b) * 0x01000193) & 0xffffffff;
      h2 = ((h2 ^ (b + 17)) * 0x01000193) & 0xffffffff;
      h3 = ((h3 ^ (b * 3 + 7)) * 0x01000193) & 0xffffffff;
      h4 = ((h4 ^ (b * 5 + 31)) * 0x01000193) & 0xffffffff;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}'
        '${h3.toRadixString(16).padLeft(8, '0')}'
        '${h4.toRadixString(16).padLeft(8, '0')}';
  }
}
