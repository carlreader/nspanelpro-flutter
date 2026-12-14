import 'dart:async';

import 'package:flutter/material.dart';

import '../cards/env.dart';
import '../cards/forecast_feed.dart';
import '../config/dashboard.dart';
import '../ha/states.dart';
import '../l10n/strings.dart';
import '../ui/sheet.dart';
import '../util/fmt.dart';
import '../util/icons.dart';
import 'edge_reach.dart';
import 'glass.dart';
import 'pages.dart';

/// `custom:nspanel-pills-card` (native only): the row at the top of a page.
/// The time and date on the left open the diary; the weather on the right
/// opens the forecast.
///
/// Options: `weather` (a weather entity), `calendars` (calendar entities, as
/// the calendar card's `entities`), `height` (default 50).
class PillsCard extends StatefulWidget {
  const PillsCard({super.key, required this.config, required this.env});
  final CardConfig config;
  final PanelEnv env;

  @override
  State<PillsCard> createState() => _PillsCardState();
}

class _PillsCardState extends State<PillsCard> with ForecastFeed<PillsCard> {
  Timer? _tick;

  CardConfig get c => widget.config;
  String get weather => c.str('weather') ?? '';

  @override
  PanelEnv get forecastEnv => widget.env;

  @override
  CardConfig get forecastConfig => {
    'entity': weather,
    'forecast_type': 'daily',
    'forecast_count': 1,
    'show_forecast': weather.isNotEmpty,
  };

  @override
  void initState() {
    super.initState();
    // the minute turns over at most ten seconds late; nothing here animates
    _tick = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _openDiary() {
    PanelTouch.note('diary');
    showControlSheetBuilder(
      context,
      (_) => DiaryPage(calendars: c.maps('calendars'), env: widget.env),
    );
  }

  void _openWeather() {
    if (weather.isEmpty) return;
    PanelTouch.note('weather');
    showControlSheetBuilder(
      context,
      (_) => WeatherPage(entity: weather, env: widget.env),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = L.of(context);
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final h = c.numOr('height', 50);
    return SizedBox(
      height: h,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _openDiary,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: Glass.box(radius: h / 2),
                child: Row(
                  children: [
                    OneLine(
                      '${two(now.hour)}:${two(now.minute)}',
                      size: 24,
                      tabular: true,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OneLine(
                        tr.shortDate(now),
                        size: 15,
                        weight: FontWeight.w500,
                        color: Glass.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ValueListenableBuilder<HaState?>(
              valueListenable: widget.env.states.listen(weather),
              builder: (context, s, _) {
                final broken = s == null || s.isBroken;
                final condition = (s == null || s.isBroken)
                    ? 'cloudy'
                    : s.state;
                final temp = s?.numAttr('temperature');
                final list = forecastList(s);
                final today = list.isNotEmpty && list.first is Map
                    ? list.first as Map
                    : null;
                final hi = (today?['temperature'] as num?)?.toDouble();
                final lo = (today?['templow'] as num?)?.toDouble();
                final range = hi == null
                    ? ''
                    : (lo == null
                          ? 'H:${fmt(hi, 0)}°'
                          : 'H:${fmt(hi, 0)}° L:${fmt(lo, 0)}°');
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _openWeather,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: Glass.box(radius: h / 2),
                    child: Row(
                      children: [
                        Icon(
                          mdi(weatherIcons[condition] ?? 'mdi:weather-cloudy'),
                          size: 24,
                          color: Glass.text,
                        ),
                        const SizedBox(width: 8),
                        OneLine(
                          broken || temp == null ? '--' : '${fmt(temp, 0)}°',
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OneLine(
                            range,
                            size: 15,
                            weight: FontWeight.w500,
                            color: Glass.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
