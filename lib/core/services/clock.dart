/// Tüm tarih/süre hesapları bu arayüz üzerinden yapılır; cihaz saatine doğrudan bağımlılık yoktur.
abstract class Clock {
  /// Her zaman UTC döner.
  DateTime now();
}

/// Gerçek UTC saat. Aşama 3'te sunucu saatiyle değiştirilebilir.
class SystemUtcClock implements Clock {
  const SystemUtcClock();

  @override
  DateTime now() => DateTime.now().toUtc();
}

/// Test ve simülasyon için elle ilerletilebilen saat.
class FakeClock implements Clock {
  FakeClock(DateTime start) : _now = start.toUtc();

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration d) {
    if (d.isNegative) throw ArgumentError('FakeClock geri sarılamaz: $d');
    _now = _now.add(d);
  }

  void set(DateTime value) {
    _now = value.toUtc();
  }
}
