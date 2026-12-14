import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

import '../cards/env.dart';
import '../cards/light_capabilities.dart';
import '../config/dashboard.dart';
import '../ha/states.dart';
import '../l10n/strings.dart';
import '../util/icons.dart';
import 'glass.dart';

/// `custom:nspanel-light-group-card` (native only): one light as an on/off
/// tile with two tall faders under it, brightness and colour temperature.
///
/// Options: `entity`, `title`, `icon`, `height` (default 324), `tile`
/// (default true; false shows the faders without the on/off tile).
///
/// A fader follows the finger and sends one command when it lifts, like every
/// other card here. For a moment after that the local value wins over what HA
/// reports, so a slow round trip never pulls the bar back under a hand.
class LightGroupCard extends StatefulWidget {
  const LightGroupCard({super.key, required this.config, required this.env});
  final CardConfig config;
  final PanelEnv env;

  @override
  State<LightGroupCard> createState() => _LightGroupCardState();
}

/// The colour scale both faders share: warm amber at 0, clean white at 1.
/// Lightness only ever rises, so "whiter" is always "lighter".
Color warmthTint(double t) {
  const stops = [0.0, 0.35, 0.7, 1.0];
  const colors = [
    Color(0xFFFF9F3D),
    Color(0xFFFFD699),
    Color(0xFFFFF4E0),
    Color(0xFFF6FAFF),
  ];
  final v = t.clamp(0.0, 1.0);
  for (var i = 0; i < stops.length - 1; i++) {
    if (v <= stops[i + 1]) {
      final f = (v - stops[i]) / (stops[i + 1] - stops[i]);
      return Color.lerp(colors[i], colors[i + 1], f)!;
    }
  }
  return colors.last;
}

class _LightGroupCardState extends State<LightGroupCard> {
  static const _echo = Duration(milliseconds: 1500);
  static final _epoch = DateTime.fromMillisecondsSinceEpoch(0);

  CardConfig get c => widget.config;
  String get entity => c.str('entity') ?? '';

  // the value under a finger, or just let go of
  double? _bri, _warm;
  DateTime _briUntil = _epoch, _warmUntil = _epoch;
  bool _briDrag = false, _warmDrag = false;

  // what the light was at when it was last on, so an off light still shows
  // where its faders will come back to
  double _lastBri = 0.6, _lastWarm = 0.5;

  double _resolve(double? local, bool drag, DateTime until, double fromHa) =>
      (local != null && (drag || DateTime.now().isBefore(until)))
      ? local
      : fromHa;

  Future<void> _call(String service, [Map<String, dynamic>? data]) =>
      widget.env.conn.callService(
        entity.startsWith('light.') ? 'light' : 'homeassistant',
        service,
        {'entity_id': entity, ...?data},
      );

  void _commitBri(double v) {
    final pct = (v * 100).round().clamp(1, 100);
    _call('turn_on', {'brightness_pct': pct});
  }

  void _commitWarm(double v, double minK, double maxK) {
    final k = minK + (maxK - minK) * v;
    _call('turn_on', {'color_temp_kelvin': (k / 50).round() * 50});
  }

  @override
  Widget build(BuildContext context) {
    final tr = L.of(context);
    return ValueListenableBuilder<HaState?>(
      valueListenable: widget.env.states.listen(entity),
      builder: (context, s, _) {
        final caps = LightCapabilities(s);
        final broken = !caps.available;
        final on = !broken && (s?.isOn ?? false);
        final minK = s?.numAttr('min_color_temp_kelvin') ?? 2000.0;
        final maxK = s?.numAttr('max_color_temp_kelvin') ?? 6500.0;
        final span = (maxK - minK).abs() < 1 ? 1.0 : maxK - minK;

        final haBri = s?.numAttr('brightness');
        if (on && haBri != null) _lastBri = (haBri / 255).clamp(0.0, 1.0);
        final haK = s?.numAttr('color_temp_kelvin');
        if (on && haK != null) {
          _lastWarm = ((haK - minK) / span).clamp(0.0, 1.0);
        }

        final bri = _resolve(_bri, _briDrag, _briUntil, _lastBri);
        final warm = _resolve(_warm, _warmDrag, _warmUntil, _lastWarm);
        final kelvin = ((minK + span * warm) / 50).round() * 50;
        final tint = warmthTint(warm);
        final canDim = !broken && caps.brightness;
        final canWarm = !broken && caps.temperature;

        return SizedBox(
          height: c.numOr('height', 324),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // `tile: false` leaves the two faders on their own, for a
              // screen whose on/off button for this light lives elsewhere
              if (c.boolOr('tile', true)) ...[
              _Tile(
                title: c.titleOr(friendlyName(s, entity)),
                sub: broken ? tr.unavailable : (on ? tr.on : tr.off),
                icon: mdi(
                  c.str('icon') ?? s?.attr<String>('icon'),
                  MdiIcons.lightbulb,
                ),
                on: on,
                onTap: broken ? null : () => _call('toggle'),
              ),
              const SizedBox(height: 8),
              ],
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _Labelled(
                        label: tr.faderBrightness,
                        value: '${(bri * 100).round()}%',
                        dim: !on,
                        child: Fader(
                          value: bri,
                          enabled: canDim,
                          dim: !on,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [tint, tint, Colors.black],
                            stops: const [0, 0.14, 1],
                          ),
                          onChanged: (v) => setState(() {
                            _briDrag = true;
                            _bri = v;
                          }),
                          onDone: () {
                            final v = _bri ?? bri;
                            setState(() {
                              _briDrag = false;
                              _bri = v;
                              _briUntil = DateTime.now().add(_echo);
                            });
                            _commitBri(v);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Labelled(
                        label: tr.faderColour,
                        value: '${kelvin}K',
                        dim: !on,
                        child: Fader(
                          value: warm,
                          enabled: canWarm,
                          dim: !on,
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFFF6FAFF),
                              Color(0xFFFFF4E0),
                              Color(0xFFFFD699),
                              Color(0xFFFF9F3D),
                            ],
                            stops: [0, 0.3, 0.65, 1],
                          ),
                          onChanged: (v) => setState(() {
                            _warmDrag = true;
                            _warm = v;
                          }),
                          onDone: () {
                            final v = _warm ?? warm;
                            setState(() {
                              _warmDrag = false;
                              _warm = v;
                              _warmUntil = DateTime.now().add(_echo);
                            });
                            _commitWarm(v, minK, maxK);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The on/off tile: white when on, dark glass when off, with a switch that
/// says the same thing a third way.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.sub,
    required this.icon,
    required this.on,
    required this.onTap,
  });
  final String title, sub;
  final IconData icon;
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: Glass.box(on: on),
      child: Row(
        children: [
          IconBadge(
            icon: icon,
            size: 36,
            color: on ? Glass.yellow : const Color(0x29FFFFFF),
            glyph: on ? const Color(0xFF1C1C1E) : Glass.text,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OneLine(
                  title,
                  size: 17,
                  color: on ? Glass.onText : Glass.text,
                  height: 1.15,
                ),
                OneLine(
                  sub,
                  size: 13,
                  weight: FontWeight.w500,
                  color: on ? Glass.onSecondary : Glass.secondary,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 46,
            height: 28,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: on ? Glass.green : Glass.switchOff,
              borderRadius: BorderRadius.circular(14),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 140),
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Labelled extends StatelessWidget {
  const _Labelled({
    required this.label,
    required this.value,
    required this.dim,
    required this.child,
  });
  final String label, value;
  final bool dim;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: child),
      const SizedBox(height: 5),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: OneLine(
                label,
                size: 13,
                weight: FontWeight.w500,
                color: dim ? const Color(0x66EBEBF5) : Glass.secondary,
              ),
            ),
            const SizedBox(width: 4),
            OneLine(
              value,
              size: 13,
              tabular: true,
              color: dim ? const Color(0x80FFFFFF) : Glass.text,
            ),
          ],
        ),
      ),
    ],
  );
}

/// A tall fader: a gradient track and a thick white bar at the value, 0 at
/// the bottom. Drag or tap anywhere on it. [onChanged] follows the finger and
/// [onDone] fires once when it lifts.
class Fader extends StatelessWidget {
  const Fader({
    super.key,
    required this.value,
    required this.gradient,
    required this.enabled,
    required this.onChanged,
    required this.onDone,
    this.dim = false,
  });
  final double value;
  final Gradient gradient;
  final bool enabled;
  final bool dim;
  final ValueChanged<double> onChanged;
  final VoidCallback onDone;

  static const _bar = 10.0;
  static const _inset = 6.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final h = box.maxHeight;
      final travel = (h - _bar - 2 * _inset).clamp(1.0, double.infinity);
      double at(Offset p) =>
          (1 - (p.dy - _inset - _bar / 2) / travel).clamp(0.0, 1.0);
      final top = _inset + (1 - value.clamp(0.0, 1.0)) * travel;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: enabled ? (d) => onChanged(at(d.localPosition)) : null,
        onVerticalDragUpdate: enabled ? (d) => onChanged(at(d.localPosition)) : null,
        onVerticalDragEnd: enabled ? (_) => onDone() : null,
        onVerticalDragCancel: enabled ? onDone : null,
        onTapUp: enabled
            ? (d) {
                onChanged(at(d.localPosition));
                onDone();
              }
            : null,
        child: Container(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(Glass.radius),
            border: Border.all(color: const Color(0x29FFFFFF)),
          ),
          foregroundDecoration: dim
              ? BoxDecoration(
                  color: const Color(0xA60A0A0E),
                  borderRadius: BorderRadius.circular(Glass.radius),
                )
              : null,
          child: Stack(
            children: [
              Positioned(
                left: 8,
                right: 8,
                top: top,
                height: _bar,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(_bar / 2),
                    border: Border.all(color: const Color(0x40000000), width: 0.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
