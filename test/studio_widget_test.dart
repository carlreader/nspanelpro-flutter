import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:nspanel_app/cards/env.dart';
import 'package:nspanel_app/cards/registry.dart';
import 'package:nspanel_app/config/dashboard.dart';
import 'package:nspanel_app/config/settings.dart';
import 'package:nspanel_app/ha/connection.dart';
import 'package:nspanel_app/ha/states.dart';
import 'package:nspanel_app/studio/bedroom_cards.dart';
import 'package:nspanel_app/studio/edge_reach.dart';
import 'package:nspanel_app/studio/light_group_card.dart';
import 'package:nspanel_app/studio/mood_card.dart';
import 'package:nspanel_app/studio/pages.dart';
import 'package:nspanel_app/studio/room_list_card.dart';
import 'package:nspanel_app/ui/theme.dart';

import 'connection_test.dart' show FakeHa, st;

/// The Dressing Room page as the dashboard holds it, drawn the way the app
/// draws a page: the cards in a Column inside the pager's 12 px margin.
const _page = <CardConfig>[
  {
    'type': 'custom:nspanel-pills-card',
    'weather': 'weather.home',
    'height': 50,
  },
  {
    'type': 'horizontal-stack',
    'cards': [
      {
        'type': 'custom:nspanel-light-group-card',
        'entity': 'light.spots',
        'title': 'Spotlights',
        'height': 324,
      },
      {
        'type': 'custom:nspanel-light-group-card',
        'entity': 'light.missing',
        'title': 'Filming',
        'height': 324,
      },
    ],
  },
  {
    'type': 'custom:nspanel-scene-row-card',
    'height': 58,
    'buttons': [
      {'name': 'Home', 'icon': 'mdi:home', 'color': '#FF9F0A', 'text': 'x'},
      {'name': 'Evening', 'icon': 'mdi:weather-sunset', 'text': 'y'},
      {'name': 'Sleep', 'icon': 'mdi:weather-night', 'text': 'z'},
    ],
  },
];

/// The Hallway page: the hall light with its faders on the left, the rest of
/// the house as a column of rows on the right.
const _hall = <CardConfig>[
  {
    'type': 'custom:nspanel-pills-card',
    'weather': 'weather.home',
    'height': 50,
  },
  {
    'type': 'horizontal-stack',
    'cards': [
      {
        'type': 'custom:nspanel-light-group-card',
        'entity': 'light.spots',
        'title': 'Hallway',
        'height': 324,
      },
      {
        'type': 'custom:nspanel-room-list-card',
        'height': 324,
        'rows': [
          {'media': 'media_player.speaker', 'name': 'Music'},
          {
            'entity': 'binary_sensor.living',
            'name': 'Living room',
            'service': 'script.room_lights',
            'data': {'room': 'living_room'},
          },
          {'entity': 'light.spots', 'name': 'Kitchen'},
          {'entity': 'light.missing', 'name': 'Bedroom'},
          {'entity': 'binary_sensor.living', 'name': 'Bathroom'},
        ],
      },
    ],
  },
  {
    'type': 'custom:nspanel-scene-row-card',
    'height': 58,
    'buttons': [
      {'name': 'Home', 'icon': 'mdi:home', 'text': 'x'},
      {'name': 'Evening', 'icon': 'mdi:weather-sunset', 'text': 'y'},
      {'name': 'Sleep', 'icon': 'mdi:weather-night', 'text': 'z'},
    ],
  },
];

/// The Bedroom page: Movie Time over a square music panel on the left, the
/// room's lights as plain on/off rows on the right.
const _bedroom = <CardConfig>[
  {
    'type': 'custom:nspanel-pills-card',
    'weather': 'weather.home',
    'height': 50,
  },
  {
    'type': 'horizontal-stack',
    'cards': [
      {
        'type': 'vertical-stack',
        'cards': [
          {
            'type': 'custom:nspanel-action-tile-card',
            'name': 'Movie Time',
            'entity': 'binary_sensor.living',
            'service': 'script.movie_time',
            'height': 95,
          },
          {
            'type': 'custom:nspanel-music-panel-card',
            'entity': 'media_player.speaker',
            'name': 'Bedroom speaker',
            'height': 217,
          },
        ],
      },
      {
        'type': 'custom:nspanel-room-list-card',
        'height': 324,
        'rows': [
          {'entity': 'binary_sensor.living', 'name': 'Ceiling'},
          {'entity': 'binary_sensor.living', 'name': 'Rear lights'},
          {'entity': 'light.missing', 'name': 'Cinema'},
          {'entity': 'light.missing', 'name': 'Mirror'},
          {'entity': 'light.spots', 'name': 'Lamps', 'faders': 'light.spots'},
        ],
      },
    ],
  },
  {
    'type': 'custom:nspanel-scene-row-card',
    'height': 58,
    'buttons': [
      {'name': 'Home', 'icon': 'mdi:home', 'text': 'x'},
      {'name': 'Evening', 'icon': 'mdi:weather-sunset', 'text': 'y'},
      {'name': 'Sleep', 'icon': 'mdi:weather-night', 'text': 'z'},
    ],
  },
];

/// The Lounge page: the moods and All off over a short music panel on the
/// left, the five zones as rows on the right.
const _lounge = <CardConfig>[
  {
    'type': 'custom:nspanel-pills-card',
    'weather': 'weather.home',
    'height': 50,
  },
  {
    'type': 'horizontal-stack',
    'cards': [
      {
        'type': 'vertical-stack',
        'cards': [
          {
            'type': 'custom:nspanel-mood-card',
            'columns': 2,
            'height': 154,
            'buttons': [
              {
                'name': 'Bright',
                'icon': 'mdi:white-balance-sunny',
                'service': 'script.lounge_lights',
                'data': {'action': 'bright'},
                'entity': 'binary_sensor.living',
                'state': 'on',
              },
              {
                'name': 'Dim',
                'icon': 'mdi:weather-sunset',
                'service': 'script.lounge_lights',
                'data': {'action': 'dim'},
                'entity': 'binary_sensor.living',
                'state': 'dim',
              },
              {'name': 'Warm', 'dot': '#FFA94D', 'service': 'script.lounge_lights'},
              {'name': 'White', 'dot': '#F4F8FF', 'service': 'script.lounge_lights'},
              {
                'name': 'All off',
                'icon': 'mdi:power',
                'tint': '#FF6961',
                'span': 2,
                'service': 'script.lounge_lights',
                'data': {'action': 'off'},
              },
            ],
          },
          {
            'type': 'custom:nspanel-music-panel-card',
            'entity': 'media_player.speaker',
            'name': 'Lounge speaker',
            'height': 158,
          },
        ],
      },
      {
        'type': 'custom:nspanel-room-list-card',
        'height': 324,
        'rows': [
          {'entity': 'light.spots', 'name': 'Entrance'},
          {'entity': 'light.missing', 'name': 'Lamps'},
          {'entity': 'binary_sensor.living', 'name': 'Lounge'},
          {'entity': 'binary_sensor.living', 'name': 'Dining'},
          {'entity': 'light.spots', 'name': 'Kitchen'},
        ],
      },
    ],
  },
  {
    'type': 'custom:nspanel-scene-row-card',
    'height': 58,
    'buttons': [
      {'name': 'Home', 'icon': 'mdi:home', 'text': 'x'},
      {'name': 'Evening', 'icon': 'mdi:weather-sunset', 'text': 'y'},
      {'name': 'Sleep', 'icon': 'mdi:weather-night', 'text': 'z'},
    ],
  },
];

Future<FakeHa> mount(
  WidgetTester tester, {
  List<CardConfig> page = _page,
}) async {
  tester.view.physicalSize = const Size(480, 480);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final fake = FakeHa({
    'light.spots': st('light.spots', 'on', {
      'friendly_name': 'Spots',
      'supported_color_modes': ['color_temp', 'hs'],
      'brightness': 128,
      'color_temp_kelvin': 4000,
      'min_color_temp_kelvin': 2000,
      'max_color_temp_kelvin': 6500,
    }),
    'weather.home': st('weather.home', 'cloudy', {'temperature': 11}),
    'binary_sensor.living': st('binary_sensor.living', 'on', {}),
    'media_player.speaker': st('media_player.speaker', 'idle', {}),
  });
  final states = HaStates();
  final conn = HaConnection(
    transportFactory: () async => fake,
    token: 'good',
    states: states,
  );
  final ready = Completer<void>();
  conn.onReady = ready.complete;
  await conn.start();
  await ready.future;
  addTearDown(() {
    unawaited(conn.dispose());
  });
  final env = PanelEnv(
    states: states,
    conn: conn,
    settings: Settings(url: 'http://fake', token: 'test'),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: Ns.theme(),
      home: Scaffold(
        // as the pager holds a page: the margin is pressable
        body: EdgeReach(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < page.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  buildCard(page[i], env),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return fake;
}

/// The pills card ticks and a full page arms a close timer; taking the tree
/// down ends both, so no timer outlives the test.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  testWidgets('the Dressing Room page fits 480x480 without an exception', (
    tester,
  ) async {
    await mount(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Spotlights'), findsOneWidget);
    expect(find.text('Filming'), findsOneWidget);
    expect(find.text('Evening'), findsOneWidget);
    expect(find.byType(Fader), findsNWidgets(4));
    await unmount(tester);
  });

  testWidgets('tapping the tile toggles the light', (tester) async {
    final fake = await mount(tester);
    await tester.tap(find.text('Spotlights'));
    await tester.pump();
    expect(
      fake.sent.any(
        (m) => m['type'] == 'call_service' && m['service'] == 'toggle',
      ),
      isTrue,
    );
    await unmount(tester);
  });

  testWidgets('a scene button opens its page and Back closes it', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.text('Evening'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LandingPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LandingPage), findsNothing);
    await unmount(tester);
  });

  // Measured on the panel: a finger aimed at the bottom row lands at
  // y 465 to 472 and one aimed at the top left at y 9 to 27, on a screen
  // whose cards stop 12 px (pages: 14 px) short of the glass.
  testWidgets('a press on the rim of the glass reaches the button beside it', (
    tester,
  ) async {
    await mount(tester);
    await tester.tapAt(const Offset(85, 471));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LandingPage), findsOneWidget);
    await tester.tapAt(const Offset(62, 10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LandingPage), findsNothing);
    await tester.tapAt(const Offset(68, 9));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DiaryPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('a second tap while a page opens does not close it again', (
    tester,
  ) async {
    await mount(tester);
    await tester.tapAt(const Offset(85, 471));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // the same spot is now the page's "Back to panel" bar
    await tester.tapAt(const Offset(85, 471));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LandingPage), findsOneWidget);
    await tester.tapAt(const Offset(85, 471));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LandingPage), findsNothing);
    await unmount(tester);
  });

  testWidgets('the Hallway page fits 480x480 and its rows do their jobs', (
    tester,
  ) async {
    final fake = await mount(tester, page: _hall);
    expect(tester.takeException(), isNull);
    expect(find.byType(RoomListCard), findsOneWidget);
    expect(find.text('Living room'), findsOneWidget);
    expect(find.text('Nothing playing'), findsOneWidget);

    // a row that names a service calls it, with its data
    await tester.tap(find.text('Living room'));
    await tester.pump();
    expect(
      fake.sent.any(
        (m) =>
            m['type'] == 'call_service' &&
            m['domain'] == 'script' &&
            m['service'] == 'room_lights',
      ),
      isTrue,
    );

    // a plain row toggles its entity
    await tester.tap(find.text('Kitchen'));
    await tester.pump();
    expect(
      fake.sent.any(
        (m) =>
            m['type'] == 'call_service' &&
            m['domain'] == 'homeassistant' &&
            m['service'] == 'toggle',
      ),
      isTrue,
    );

    // a row whose entity is missing does nothing
    final before = fake.sent.length;
    await tester.tap(find.text('Bedroom'));
    await tester.pump();
    expect(fake.sent.length, before);

    await tester.tap(find.text('Music'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MusicPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('the Bedroom page fits 480x480 and its parts do their jobs', (
    tester,
  ) async {
    final fake = await mount(tester, page: _bedroom);
    expect(tester.takeException(), isNull);
    expect(find.byType(ActionTileCard), findsOneWidget);
    expect(find.byType(MusicPanelCard), findsOneWidget);
    expect(find.text('Nothing playing'), findsOneWidget);
    expect(find.text('Bedroom speaker'), findsOneWidget);

    await tester.tap(find.text('Movie Time'));
    await tester.pump();
    expect(
      fake.sent.any(
        (m) =>
            m['type'] == 'call_service' &&
            m['domain'] == 'script' &&
            m['service'] == 'movie_time',
      ),
      isTrue,
    );

    await tester.tap(find.byIcon(MdiIcons.play));
    await tester.pump();
    expect(
      fake.sent.any(
        (m) =>
            m['type'] == 'call_service' &&
            m['service'] == 'media_play_pause',
      ),
      isTrue,
    );

    // holding the Lamps row opens its faders; a tap only toggles it
    await tester.longPress(find.text('Lamps'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LightPage), findsOneWidget);
    expect(find.byType(Fader), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('the Lounge page fits 480x480 and its moods call the script', (
    tester,
  ) async {
    final fake = await mount(tester, page: _lounge);
    expect(tester.takeException(), isNull);
    expect(find.byType(MoodCard), findsOneWidget);
    expect(find.byType(MusicPanelCard), findsOneWidget);
    expect(find.text('All off'), findsOneWidget);
    expect(find.text('Lounge speaker'), findsOneWidget);

    await tester.tap(find.text('Dim'));
    await tester.pump();
    final dim = fake.sent.where(
      (m) =>
          m['type'] == 'call_service' &&
          m['domain'] == 'script' &&
          m['service'] == 'lounge_lights',
    );
    expect(dim.length, 1);
    expect((dim.first['service_data'] as Map?)?['action'], 'dim');

    await tester.tap(find.text('All off'));
    await tester.pump();
    expect(
      fake.sent.where((m) => m['service'] == 'lounge_lights').length,
      2,
    );
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('a light group without its tile is the two faders alone', (
    tester,
  ) async {
    await mount(
      tester,
      page: const [
        {
          'type': 'custom:nspanel-light-group-card',
          'entity': 'light.spots',
          'title': 'Hallway',
          'tile': false,
          'height': 324,
        },
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Hallway'), findsNothing);
    expect(find.byType(Fader), findsNWidgets(2));
    await unmount(tester);
  });

  test('the warmth scale only ever gets lighter', () {
    double light(Color c) => c.computeLuminance();
    var last = light(warmthTint(0));
    for (var i = 1; i <= 20; i++) {
      final l = light(warmthTint(i / 20));
      expect(l, greaterThanOrEqualTo(last));
      last = l;
    }
  });
}
