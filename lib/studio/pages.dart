import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

import '../cards/calendar_card.dart';
import '../cards/env.dart';
import '../cards/forecast_feed.dart';
import '../cards/media_card.dart';
import '../config/dashboard.dart';
import '../ha/states.dart';
import '../l10n/strings.dart';
import '../util/fmt.dart';
import '../util/icons.dart';
import '../util/weather.dart';
import 'edge_reach.dart';
import 'glass.dart';
import 'light_group_card.dart';
import 'sky.dart';

/// The frame every full page shares: opaque, the wallpaper (or a sky) behind,
/// and the same 14 px margin the mockups were drawn with.
class _PageFrame extends StatelessWidget {
  const _PageFrame({required this.child, this.background});
  final Widget child;
  final Widget? background;

  @override
  Widget build(BuildContext context) => Material(
    color: Glass.ground,
    // a page is a route of its own, outside the dashboard's listener: it
    // reports its touches itself, and its margin is pressable like a card's
    child: Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => PanelTouch.onDown?.call(e.position),
      child: EdgeReach(
        reach: const EdgeInsets.all(18),
        child: Stack(
          children: [
            Positioned.fill(child: background ?? const Wallpaper()),
            Positioned.fill(
              child: Padding(padding: const EdgeInsets.all(14), child: child),
            ),
          ],
        ),
      ),
    ),
  );
}

// ---- weather ---------------------------------------------------------------

/// The forecast page behind the weather pill: the sky for the condition, the
/// temperature large, and the next five days with a range bar each.
class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key, required this.entity, required this.env});
  final String entity;
  final PanelEnv env;

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage>
    with ForecastFeed<WeatherPage> {
  @override
  PanelEnv get forecastEnv => widget.env;

  @override
  CardConfig get forecastConfig => {
    'entity': widget.entity,
    'forecast_type': 'daily',
    'forecast_count': 5,
  };

  @override
  Widget build(BuildContext context) {
    final tr = L.of(context);
    return ValueListenableBuilder<HaState?>(
      valueListenable: widget.env.states.listen(widget.entity),
      builder: (context, s, _) {
        final broken = s == null || s.isBroken;
        final condition = (s == null || s.isBroken) ? 'cloudy' : s.state;
        final temp = s?.numAttr('temperature');
        final days = [
          for (final f in forecastList(s))
            if (f is Map) f,
        ];
        final today = days.isEmpty ? null : days.first;
        final hi = (today?['temperature'] as num?)?.toDouble();
        final lo = (today?['templow'] as num?)?.toDouble();

        // one scale for every bar, so the bars compare across days
        double? minT, maxT;
        for (final f in days) {
          for (final k in const ['temperature', 'templow']) {
            final v = (f[k] as num?)?.toDouble();
            if (v == null) continue;
            minT = minT == null || v < minT ? v : minT;
            maxT = maxT == null || v > maxT ? v : maxT;
          }
        }

        return _PageFrame(
          background: Sky(condition: condition, dim: 0.12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  BackPill(label: tr.back),
                  const Spacer(),
                  OneLine(
                    tr.shortDate(DateTime.now()),
                    size: 15,
                    weight: FontWeight.w500,
                    color: const Color(0xCCFFFFFF),
                    shadow: true,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Center(
                child: OneLine(
                  broken || temp == null ? '--' : '${fmt(temp, 0)}°',
                  size: 88,
                  weight: FontWeight.w200,
                  height: 1.0,
                  spacing: -3,
                  shadow: true,
                ),
              ),
              Center(
                child: OneLine(
                  broken ? tr.unavailable : conditionLabel(condition, tr),
                  size: 20,
                  weight: FontWeight.w500,
                  shadow: true,
                ),
              ),
              if (hi != null)
                Center(
                  child: OneLine(
                    lo == null
                        ? 'H:${fmt(hi, 0)}°'
                        : 'H:${fmt(hi, 0)}°  L:${fmt(lo, 0)}°',
                    size: 17,
                    weight: FontWeight.w500,
                    shadow: true,
                  ),
                ),
              const Spacer(),
              if (days.isNotEmpty)
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                  decoration: BoxDecoration(
                    color: const Color(0x94141A22),
                    borderRadius: BorderRadius.circular(Glass.radius),
                    border: Border.all(color: const Color(0x29FFFFFF)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < days.length; i++)
                        _DayRow(
                          f: days[i],
                          tr: tr,
                          min: minT,
                          max: maxT,
                          last: i == days.length - 1,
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

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.f,
    required this.tr,
    required this.min,
    required this.max,
    required this.last,
  });
  final Map<dynamic, dynamic> f;
  final Strings tr;
  final double? min, max;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = DateTime.tryParse(f['datetime']?.toString() ?? '')?.toLocal();
    final hi = (f['temperature'] as num?)?.toDouble();
    final lo = (f['templow'] as num?)?.toDouble();
    final chance = f['precipitation_probability'];
    final rain = chance is num ? '${chance.round()}%' : rainOf(f)?.text;
    final span = (min == null || max == null || max! - min! < 0.5)
        ? null
        : max! - min!;
    return Container(
      height: 37,
      decoration: last
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0x24FFFFFF))),
            ),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            child: OneLine(t == null ? '' : tr.dayShort(t), size: 17),
          ),
          Icon(
            mdi(weatherIcons[f['condition']] ?? 'mdi:weather-cloudy'),
            size: 22,
            color: Glass.text,
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 58,
            child: rain == null
                ? const SizedBox.shrink()
                : Row(
                    children: [
                      Icon(MdiIcons.water, size: 12, color: Glass.rain),
                      const SizedBox(width: 2),
                      Expanded(
                        child: OneLine(rain, size: 13, color: Glass.rain),
                      ),
                    ],
                  ),
          ),
          SizedBox(
            width: 34,
            child: Align(
              alignment: Alignment.centerRight,
              child: OneLine(
                lo == null ? '' : '${fmt(lo, 0)}°',
                size: 17,
                weight: FontWeight.w500,
                color: Glass.secondary,
                tabular: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: span == null || hi == null || lo == null
                ? const SizedBox.shrink()
                : _RangeBar(
                    from: (lo - min!) / span,
                    to: (hi - min!) / span,
                  ),
          ),
          SizedBox(
            width: 38,
            child: Align(
              alignment: Alignment.centerRight,
              child: OneLine(
                hi == null ? '' : '${fmt(hi, 0)}°',
                size: 17,
                tabular: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where one day's low and high sit in the week's range.
class _RangeBar extends StatelessWidget {
  const _RangeBar({required this.from, required this.to});
  final double from, to;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth;
      final a = from.clamp(0.0, 1.0) * w;
      final b = to.clamp(0.0, 1.0) * w;
      final width = (b - a) < 8 ? 8.0 : b - a;
      final left = (a + width > w) ? w - width : a;
      return SizedBox(
        height: 5,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0x47000000),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Positioned(
              left: left < 0 ? 0 : left,
              width: width > w ? w : width,
              top: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7FD4E0), Color(0xFFF4D35E)],
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

// ---- diary -----------------------------------------------------------------

/// The diary page behind the time pill: today's date, then the calendar card
/// the app already has, fed by whichever calendars the dashboard names.
class DiaryPage extends StatelessWidget {
  const DiaryPage({super.key, required this.calendars, required this.env});
  final List<CardConfig> calendars;
  final PanelEnv env;

  @override
  Widget build(BuildContext context) {
    final tr = L.of(context);
    final now = DateTime.now();
    return _PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [BackPill(label: tr.back), const Spacer()]),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OneLine(
                  tr.daysLong[now.weekday - 1].toUpperCase(),
                  size: 13,
                  weight: FontWeight.w700,
                  color: Glass.red,
                  spacing: 0.5,
                ),
                OneLine(
                  '${now.day} ${tr.months[now.month - 1]}',
                  size: 30,
                  weight: FontWeight.w700,
                  height: 1.1,
                  spacing: -0.6,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: calendars.isEmpty
                ? Container(
                    decoration: Glass.box(),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr.diaryNotConnected,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.35,
                        color: Glass.secondary,
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, box) => CalendarCard(
                      config: {
                        'entities': calendars,
                        'days': 2,
                        'max_events': 8,
                        'height': box.maxHeight,
                      },
                      env: env,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ---- landing ---------------------------------------------------------------

/// A page that is not designed yet: its name, a line about it, and the way
/// back. Home, Evening and Sleep start here.
class LandingPage extends StatelessWidget {
  const LandingPage({
    super.key,
    required this.title,
    required this.text,
    required this.icon,
    required this.color,
  });
  final String title, text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tr = L.of(context);
    return _PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [BackPill(label: tr.back), const Spacer()]),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconBadge(icon: icon, color: color, size: 76),
                const SizedBox(height: 16),
                OneLine(
                  title,
                  size: 30,
                  weight: FontWeight.w700,
                  spacing: -0.6,
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.35,
                      color: Glass.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            // this bar is where the button that opened the page was: a
            // second tap meant for that button must not close the page
            onTap: () {
              final opening = ModalRoute.of(context)?.animation;
              if (opening != null &&
                  opening.status != AnimationStatus.completed) {
                PanelTouch.note('back to panel ignored, page still opening');
                return;
              }
              PanelTouch.note('back to panel');
              Navigator.of(context).maybePop();
            },
            child: Container(
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Glass.onTile,
                borderRadius: BorderRadius.circular(27),
              ),
              child: OneLine(tr.backToPanel, size: 17, color: Glass.onText),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- music -----------------------------------------------------------------

/// The player behind the music row: the media card the app already has, at
/// the height of the page, so transport, volume and artwork are all there.
class MusicPage extends StatelessWidget {
  const MusicPage({
    super.key,
    required this.entity,
    required this.title,
    required this.env,
  });
  final String entity, title;
  final PanelEnv env;

  @override
  Widget build(BuildContext context) {
    final tr = L.of(context);
    return _PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              BackPill(label: tr.back),
              const SizedBox(width: 12),
              Expanded(
                child: OneLine(title, size: 22, weight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => MediaCard(
                config: {
                  'entity': entity,
                  'height': box.maxHeight,
                  'tap': 'play_pause',
                },
                env: env,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- one light -------------------------------------------------------------

/// The faders for one light on a page of their own, behind a held row.
class LightPage extends StatelessWidget {
  const LightPage({
    super.key,
    required this.entity,
    required this.title,
    required this.env,
    this.icon,
  });
  final String entity, title;
  final String? icon;
  final PanelEnv env;

  @override
  Widget build(BuildContext context) {
    final tr = L.of(context);
    return _PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [BackPill(label: tr.back), const Spacer()]),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => LightGroupCard(
                config: {
                  'entity': entity,
                  'title': title,
                  'icon': ?icon,
                  'height': box.maxHeight,
                },
                env: env,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
