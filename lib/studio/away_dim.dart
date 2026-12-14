import 'dart:async';
import 'dart:math' as math;

/// Dims the screen when nobody is at the panel and brings it back when
/// somebody walks up or touches it. The dashboard stays on show throughout;
/// this is not the screensaver.
///
/// The proximity sensor reads the screen's own light, so its resting level
/// moves when the backlight does. Each brightness therefore has a resting
/// level of its own: after every change the readings are skipped for about
/// two seconds and the dim level is learned afresh, or the dimming itself
/// would read as somebody arriving and the screen would never settle.
class AwayDimmer {
  AwayDimmer({
    required this.setLevel,
    required this.readLevel,
    this.onRestored,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _seen = _now();
  }

  /// Sets the backlight, 0 to 255; false when the panel refused.
  final Future<bool> Function(int level) setLevel;

  /// The backlight as it is now, or null when it cannot be read.
  final Future<int?> Function() readLevel;

  /// Called after the screen is back at its own level.
  final void Function()? onRestored;
  final DateTime Function() _now;

  /// Off, the dimmer never touches the backlight.
  bool enabled = true;

  /// The level to drop to, and how long nobody has to be there first.
  int dimTo = 20;
  int afterSeconds = 30;

  /// How far a reading must move from the resting level to count as a person.
  double delta = 12;

  bool _allowed = true;
  bool _dimmed = false;
  bool _busy = false;
  int _restoreTo = 255;
  late DateTime _seen;

  // readings to skip after the backlight changes, about two seconds at 10 Hz
  static const _settle = 20;
  static const _learn = 20;
  int _skip = _settle;
  final _rest = <bool, double>{};
  final _samples = <double>[];
  int _hits = 0;

  bool get dimmed => _dimmed;
  bool get allowed => _allowed;

  /// False while the screensaver is up or the backlight is off: those own the
  /// screen. A dimmed screen is put back first, so they start from the real
  /// level and a wake comes back bright.
  set allowed(bool value) {
    if (_allowed == value) return;
    _allowed = value;
    if (!value && _dimmed) _restore();
    if (value) _seen = _now();
  }

  /// A finger on the glass.
  void touch() {
    _seen = _now();
    if (_dimmed) _restore();
  }

  /// One proximity reading.
  void feed(double value) {
    if (!value.isFinite || !enabled || !_allowed) return;
    if (_skip > 0) {
      _skip--;
      return;
    }
    var base = _rest[_dimmed];
    if (base == null) {
      _samples.add(value);
      if (_samples.length < _learn) return;
      _samples.sort();
      base = _rest[_dimmed] = _samples[_samples.length ~/ 2];
      _samples.clear();
      return;
    }
    final threshold = math.max(delta, base.abs() * .15);
    final near = (value - base).abs() > threshold;
    _hits = near ? _hits + 1 : 0;
    if (_hits >= 2) {
      _seen = _now();
      if (_dimmed) _restore();
    } else if (!near) {
      // the resting level drifts with the room's light; follow it slowly
      _rest[_dimmed] = base * .99 + value * .01;
    }
  }

  /// Call about once a second.
  void tick() {
    if (!enabled || !_allowed || _dimmed || _busy) return;
    if (_now().difference(_seen).inSeconds >= afterSeconds) _dim();
  }

  void _changed() {
    _skip = _settle;
    _samples.clear();
    _hits = 0;
  }

  Future<void> _dim() async {
    _busy = true;
    try {
      final current = await readLevel() ?? 255;
      // already as dull as it would be made
      if (current <= dimTo) {
        _seen = _now();
        return;
      }
      if (await setLevel(dimTo)) {
        _restoreTo = current;
        _dimmed = true;
        // every evening is a different light; learn the dim level again
        _rest.remove(true);
        _changed();
      } else {
        _seen = _now();
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _restore() async {
    if (!_dimmed) return;
    _dimmed = false;
    _seen = _now();
    _changed();
    await setLevel(_restoreTo);
    onRestored?.call();
  }

  /// Reads `brightness.away` and `brightness.away_after` from the panel's
  /// settings: `away` is the level to dim to (default 20; 0 or false turns
  /// the dimmer off), `away_after` the seconds nobody has to be near
  /// (default 30).
  void configure(Map<String, dynamic>? brightness, {double? delta}) {
    final away = brightness?['away'];
    enabled = !(away == false || away == 0);
    dimTo = (away is num && away > 0 ? away.toInt() : 20).clamp(1, 255);
    afterSeconds = ((brightness?['away_after'] as num?)?.toInt() ?? 30).clamp(
      5,
      86400,
    );
    if (delta != null) this.delta = delta;
    if (!enabled && _dimmed) _restore();
  }
}
