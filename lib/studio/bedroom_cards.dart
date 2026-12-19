import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

import '../cards/env.dart';
import '../config/dashboard.dart';
import '../ha/states.dart';
import '../l10n/strings.dart';
import '../ui/sheet.dart';
import '../util/icons.dart';
import 'edge_reach.dart';
import 'glass.dart';
import 'pages.dart';

/// `custom:nspanel-action-tile-card` (native only): one large button for one
/// thing the room does, such as Movie Time. No switch and no second line: it
/// is white while its `entity` is on and glass while it is off.
///
/// Options: `name`, `icon`, `entity` (what says whether it is on), `service`
/// and `data` (what a tap calls; without them the entity is toggled),
/// `height` (default 95).
class ActionTileCard extends StatelessWidget {
  const ActionTileCard({super.key, required this.config, required this.env});
  final CardConfig config;
  final PanelEnv env;

  void _tap(String entity) {
    PanelTouch.note('action ${config.str('name') ?? entity}');
    final service = config.str('service');
    if (service != null && service.contains('.')) {
      final parts = service.split('.');
      final data = config['data'];
      env.conn.callService(
        parts.first,
        parts.sublist(1).join('.'),
        data is Map ? data.cast<String, dynamic>() : null,
      );
      return;
    }
    if (entity.isEmpty) return;
    env.conn.callService('homeassistant', 'toggle', {'entity_id': entity});
  }

  @override
  Widget build(BuildContext context) {
    final entity = config.str('entity') ?? '';
    return ValueListenableBuilder<HaState?>(
      valueListenable: env.states.listen(entity),
      builder: (context, s, _) {
        final on = s != null && !s.isBroken && s.isOn;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _tap(entity),
          child: Container(
            height: config.numOr('height', 95),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: Glass.box(on: on),
            child: Row(
              children: [
                IconBadge(
                  icon: mdi(config.str('icon'), MdiIcons.projector),
                  size: 46,
                  color: on ? Glass.yellow : const Color(0x29FFFFFF),
                  glyph: on ? const Color(0xFF1C1C1E) : Glass.text,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OneLine(
                    config.str('name') ?? '',
                    size: 22,
                    weight: FontWeight.w700,
                    color: on ? Glass.onText : Glass.text,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// `custom:nspanel-music-panel-card` (native only): what is playing and the
/// three buttons that matter, in a panel about as tall as it is wide.
///
/// Options: `entity` (a media_player), `name` (shown when nothing plays),
/// `height` (default 217; under 200 the artwork and buttons are drawn smaller).
/// The top half opens the full player.
class MusicPanelCard extends StatelessWidget {
  const MusicPanelCard({super.key, required this.config, required this.env});
  final CardConfig config;
  final PanelEnv env;

  @override
  Widget build(BuildContext context) {
    final tr = L.of(context);
    final entity = config.str('entity') ?? '';
    return ValueListenableBuilder<HaState?>(
      valueListenable: env.states.listen(entity),
      builder: (context, s, _) {
        final broken = s == null || s.isBroken;
        final playing = s?.state == 'playing';
        final track = s?.attr<String>('media_title');
        final artist = s?.attr<String>('media_artist');
        final hasTrack = !broken && track != null && track.isNotEmpty;
        final title = broken
            ? tr.unavailable
            : ((track != null && track.isNotEmpty) ? track : tr.mediaNothing);
        final sub = (hasTrack && artist != null && artist.isNotEmpty)
            ? artist
            : (config.str('name') ?? friendlyName(s, entity));

        void call(String service) {
          PanelTouch.note('music $service');
          env.conn.callService('media_player', service, {'entity_id': entity});
        }

        final height = config.numOr('height', 217);
        final small = height < 200;
        final art = small ? 48.0 : 64.0;
        final button = small ? 48.0 : 56.0;
        return Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: small ? 10 : 12),
          decoration: Glass.box(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  PanelTouch.note('music page');
                  showControlSheetBuilder(
                    context,
                    (_) => MusicPage(
                      entity: entity,
                      title: config.str('name') ?? '',
                      env: env,
                    ),
                  );
                },
                child: Row(
                  children: [
                    Container(
                      width: art,
                      height: art,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(small ? 12 : 14),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFF375F), Color(0xFFBF5AF2)],
                        ),
                      ),
                      child: Icon(
                        MdiIcons.music,
                        size: small ? 24 : 30,
                        color: Glass.text,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OneLine(title, size: 16, height: 1.2),
                          OneLine(
                            sub,
                            size: 13,
                            weight: FontWeight.w500,
                            color: Glass.secondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Opacity(
                opacity: broken ? 0.4 : 1,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _Transport(
                      size: button,
                      icon: MdiIcons.skipPrevious,
                      onTap: broken ? null : () => call('media_previous_track'),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: broken ? null : () => call('media_play_pause'),
                      child: Container(
                        width: button,
                        height: button,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          playing ? MdiIcons.pause : MdiIcons.play,
                          size: 30,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    _Transport(
                      size: button,
                      icon: MdiIcons.skipNext,
                      onTap: broken ? null : () => call('media_next_track'),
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

class _Transport extends StatelessWidget {
  const _Transport({required this.icon, required this.onTap, this.size = 56});
  final IconData icon;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: SizedBox(
      width: size,
      height: size,
      child: Icon(icon, size: 30, color: Glass.text),
    ),
  );
}
