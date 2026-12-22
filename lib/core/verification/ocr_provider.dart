class OcrResult {
  const OcrResult({
    required this.text,
    this.confidence = 1.0,
    this.blockCount = 0,
  });

  final String text;

  /// 0-1 arası ortalama güven.
  final double confidence;
  final int blockCount;

  /// Boşluksuz karakter sayısı: metin yoğunluğu göstergesi.
  int get charCount => text.replaceAll(RegExp(r'\s+'), '').length;
}

abstract class OcrProvider {
  /// Gerçek (cihaz içi) sağlayıcı mı, mock mu.
  bool get isReal;

  Future<OcrResult> recognize(String source);
}

class MockOcrProvider implements OcrProvider {
  MockOcrProvider({this.fallback = const OcrResult(text: '')});

  final Map<String, OcrResult> _entries = {};
  OcrResult fallback;

  void put(String source, OcrResult result) => _entries[source] = result;

  @override
  bool get isReal => false;

  @override
  Future<OcrResult> recognize(String source) async =>
      _entries[source] ?? fallback;
}
