// Saf Dart 64-bit dHash. Flutter ve platform bağımlılığı yoktur.
import 'dart:math' as math;
import 'dart:typed_data';

/// Ham RGBA piksel matrisi (satır sıralı, 4 bayt/piksel).
class RawImage {
  RawImage({required this.width, required this.height, required this.rgba})
      : assert(rgba.length == width * height * 4, 'rgba uzunluğu uyumsuz');

  final int width;
  final int height;
  final Uint8List rgba;
}

class DHashResult {
  const DHashResult({
    required this.hex,
    required this.mean,
    required this.stdDev,
  });

  /// 16 karakterlik hex (64 bit).
  final String hex;

  /// Gri ton ortalaması ve standart sapması (0-255).
  final double mean;
  final double stdDev;

  /// Tek renk / boş / çok karanlık ekran: dHash güvenilir değildir.
  bool get isLowVariance =>
      stdDev < DHashCalculator.blankStdDev ||
      (mean < DHashCalculator.darkMean &&
          stdDev < DHashCalculator.darkStdDev);
}

class DHashCalculator {
  DHashCalculator._();

  static const int gridWidth = 9;
  static const int gridHeight = 8;
  static const double blankStdDev = 3.0;
  static const double darkMean = 20.0;
  static const double darkStdDev = 10.0;

  static DHashResult fromRaw(RawImage image) {
    final n = image.width * image.height;
    final gray = Uint8List(n);
    final p = image.rgba;
    for (var i = 0, j = 0; i < n; i++, j += 4) {
      gray[i] = (0.299 * p[j] + 0.587 * p[j + 1] + 0.114 * p[j + 2]).round();
    }
    return fromGray(gray, image.width, image.height);
  }

  /// [gray]: satır sıralı 0-255 gri değerler.
  static DHashResult fromGray(Uint8List gray, int width, int height) {
    if (width < gridWidth || height < gridHeight) {
      throw ArgumentError('Görsel en az ${gridWidth}x$gridHeight olmalı');
    }
    final sums = List<double>.filled(gridWidth * gridHeight, 0);
    final counts = List<int>.filled(gridWidth * gridHeight, 0);
    var total = 0.0;
    var totalSq = 0.0;
    for (var y = 0; y < height; y++) {
      final gy = y * gridHeight ~/ height;
      final row = y * width;
      for (var x = 0; x < width; x++) {
        final g = gray[row + x];
        final cell = gy * gridWidth + x * gridWidth ~/ width;
        sums[cell] += g;
        counts[cell]++;
        total += g;
        totalSq += g * g;
      }
    }
    final cells = [
      for (var i = 0; i < sums.length; i++) sums[i] / counts[i],
    ];

    final sb = StringBuffer();
    for (var y = 0; y < gridHeight; y++) {
      var byte = 0;
      for (var x = 0; x < gridWidth - 1; x++) {
        final left = cells[y * gridWidth + x];
        final right = cells[y * gridWidth + x + 1];
        byte = (byte << 1) | (left > right ? 1 : 0);
      }
      sb.write(byte.toRadixString(16).padLeft(2, '0'));
    }

    final count = width * height;
    final mean = total / count;
    final variance = math.max(0.0, totalSq / count - mean * mean);
    return DHashResult(
      hex: sb.toString(),
      mean: mean,
      stdDev: math.sqrt(variance),
    );
  }

  /// İki 64-bit hex hash arasındaki Hamming mesafesi (0-64).
  static int hamming(String a, String b) {
    if (a.length != b.length || a.length != 16) {
      throw ArgumentError('dHash 16 karakterlik hex olmalı');
    }
    var dist = 0;
    for (var i = 0; i < a.length; i++) {
      var x = int.parse(a[i], radix: 16) ^ int.parse(b[i], radix: 16);
      while (x != 0) {
        dist += x & 1;
        x >>= 1;
      }
    }
    return dist;
  }
}
