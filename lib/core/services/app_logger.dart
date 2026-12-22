import 'package:flutter/foundation.dart' show debugPrint, kReleaseMode;

/// Hafif, maskelemeli uygulama loglayıcısı.
/// E-posta, Bearer/JWT token, apikey ve uzun anahtar benzeri metinleri logdan önce gizler;
/// release modunda stack trace sızdırmaz.
class AppLogger {
  AppLogger._();

  static void Function(String line)? _sink;

  /// Birim testlerinde log çıktısını yakalamak için kullanılır.
  static void setTestSink(void Function(String line)? sink) {
    _sink = sink;
  }

  static final RegExp _emailRe =
      RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b');
  static final RegExp _jwtRe =
      RegExp(r'\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{6,}\b');
  static final RegExp _bearerRe =
      RegExp(r'Bearer\s+[A-Za-z0-9._~+/=-]+', caseSensitive: false);
  static final RegExp _kvSecretRe = RegExp(
    r'\b(apikey|api_key|anon_key|service_role_key|password|secret|token|authorization)\s*([=:])\s*([^\s,&;"]+)',
    caseSensitive: false,
  );
  static final RegExp _longKeyRe = RegExp(r'\b(?=[A-Za-z0-9_-]*[A-Za-z])(?=[A-Za-z0-9_-]*[0-9])[A-Za-z0-9_-]{32,}\b');

  /// Hassas ifadeleri maskeler.
  static String sanitize(String input) {
    var out = input;
    out = out.replaceAll(_bearerRe, 'Bearer [REDACTED_TOKEN]');
    out = out.replaceAll(_jwtRe, '[REDACTED_JWT]');
    out = out.replaceAll(_emailRe, '[REDACTED_EMAIL]');
    out = out.replaceAllMapped(
      _kvSecretRe,
      (m) => '${m.group(1)}${m.group(2)}[REDACTED]',
    );
    out = out.replaceAll(_longKeyRe, '[REDACTED_KEY]');
    return out;
  }

  static void info(String message) => _emit('INFO', message);

  static void warn(String message) => _emit('WARN', message);

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    bool? releaseModeOverride,
  }) {
    final isRelease = releaseModeOverride ?? kReleaseMode;
    final cleanMsg = sanitize(message);
    if (isRelease) {
      // Release modunda ham hata detayı veya stack trace konsola/ekrana sızdırılmaz.
      _write('[ERROR] $cleanMsg');
      return;
    }
    final errPart = error != null ? ' | ${sanitize(error.toString())}' : '';
    final tracePart =
        stackTrace != null ? '\n${sanitize(stackTrace.toString())}' : '';
    _write('[ERROR] $cleanMsg$errPart$tracePart');
  }

  static void _emit(String level, String message) {
    _write('[$level] ${sanitize(message)}');
  }

  static void _write(String line) {
    final sink = _sink;
    if (sink != null) {
      sink(line);
      return;
    }
    if (!kReleaseMode) {
      debugPrint(line);
    }
  }
}
