import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'dhash_calculator.dart';

/// PNG/JPEG baytlarını [RawImage] matrisine çevirir (`image` paketi, saf Dart).
RawImage decodeToRaw(Uint8List encoded) {
  final decoded = img.decodeImage(encoded);
  if (decoded == null) {
    throw const FormatException('Görsel çözümlenemedi (PNG/JPEG bekleniyor)');
  }
  final rgba = decoded.convert(numChannels: 4, format: img.Format.uint8);
  final bytes = rgba.getBytes(order: img.ChannelOrder.rgba);
  return RawImage(width: rgba.width, height: rgba.height, rgba: bytes);
}

DHashResult dHashFromEncoded(Uint8List encoded) =>
    DHashCalculator.fromRaw(decodeToRaw(encoded));
