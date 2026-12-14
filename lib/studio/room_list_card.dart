import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

import '../cards/env.dart';
import '../config/dashboard.dart';
import '../ha/states.dart';
import '../l10n/strings.dart';
import '../ui/sheet.dart';
import '../util/color.dart';
import '../util/icons.dart';
import 'edge_reach.dart';
import 'glass.dart';
import 'pages.dart';

/// `custom:nspanel-room-list-card` (native only): a column of equal rows,
/// one per room or thing, for the screen that runs the rest of the house.
///
/// Options: `height` (default 324) and `rows`. A row is one of:
///
/// * a toggle: `entity`, `name`, `icon`. White with a green switch while the
///   entity is on. A tap toggles the entity, or calls `service` with `data`
///   when the row names one (a script that knows what "on" means for a room).
///   With `faders` (a light), holding the row opens that light's brightness
///   and colour faders on a page of their own.
/// * music: `media` (a media_player), `name`, `icon`, `color`. Shows what is
///   playing and opens the player on a page of its own.
class RoomListCard extends StatelessWidget {
  const RoomListCard({super.key, required this.config, required this.env});
  final CardConfig config;
  final PanelEnv env;

  @override
  Widget build(BuildContext context) {
    final rows = config.maps('rows');
    return SizedBox(
      height: config.numOr('height', 324),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Expanded(
              child: rows[i].str('media') != null
                  ? _MusicRow(row: rows[i], env: env)
                  : _ToggleRow(row: rows[i], env: env),
            ),
          ],
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.row, required this.env});
  final CardConfig row;
  final PanelEnv env;

  void _tap(String entity) {
    PanelTouch.note('room ${row.str('name') ?? entity}');
    final service = row.str('service');
    if (service != null && service.contains('.')) {
      final parts = service.split('.');
      final data = row['data'];
      env.conn.callService(
        parts.first,
        parts.sublist(1).join('.'),
        data is Map ? data.cast<String, dynamic>() : null,
      );
      return;
    }
    env.conn.callService('homeassistant', 'toggle', {'entity_id': entity});
  }

  @override
  Widget build(BuildContext context) {
    final entity = row.str('entity') ?? '';
    final faders = row.str('faders');
    return ValueListenableBuilder<HaState?>(
      valueListenable: env.states.listen(entity),
      builder: (context, s, _) {
        final broken = s == null || s.isBroken;
        final on = s != null && !s.isBroken && s.isOn;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: broken ? null : () => _tap(entity),
          onLongPress: faders == null
              ? null
              : () {
                  PanelTouch.note('faders ${row.str('name') ?? faders}');
                  showControlSheetBuilder(
                    context,
                    (_) => LightPage(
                      entity: faders,
                      title: row.str('name') ?? '',
                      icon: row.str('icon'),
                      env: env,
                    ),
                  );
                },
          child: Opacity(
            opacity: broken ? 0.45 : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: Glass.box(on: on),
              child: Row(
                children: [
                  IconBadge(
                    icon: mdi(
                      row.str('icon') ?? s?.attr<String>('icon'),
                      MdiIcons.lightbulb,
                    ),
                    color: on ? Glass.yellow : const Color(0x29FFFFFF),
                    glyph: on ? const Color(0xFF1C1C1E) : Glass.text,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OneLine(
                      row.str('name') ?? friendlyName(s, entity),
                      size: 16,
                      color: on ? Glass.onText : Glass.text,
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
                      alignment: on
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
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
          ),
        );
      },
    );
  }
}

class _MusicRow extends StatelessWidget {
  const _MusicRow({required this.row, required this.env});
  final CardConfig row;
  final PanelEnv env;

  @override
  Widget build(BuildContext context) {
    final tr = L.of(context);
    final entity = row.str('media') ?? '';
    final name = row.str('name') ?? '';
    return ValueListenableBuilder<HaState?>(
      valueListenable: env.states.listen(entity),
      builder: (context, s, _) {
        final broken = s == null || s.isBroken;
        final title = s?.attr<String>('media_title');
        final playing = s?.state == 'playing';
        final sub = broken
            ? tr.unavailable
            : (playing && title != null && title.isNotEmpty)
            ? title
            : tr.mediaNothing;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            PanelTouch.note('music');
            showControlSheetBuilder(
              context,
              (_) => MusicPage(entity: entity, title: name, env: env),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: Glass.box(),
            child: Row(
              children: [
                IconBadge(
                  icon: mdi(row.str('icon'), MdiIcons.music),
                  color: parseHex(row.str('color')) ?? const Color(0xFFFF375F),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OneLine(name, size: 16, height: 1.15),
                      OneLine(
                        sub,
                        size: 13,
                        weight: FontWeight.w500,
                        color: Glass.secondary,
                      ),
                    ],
                  ),
                ),
                Icon(
                  MdiIcons.chevronRight,
                  size: 22,
                  color: const Color(0x80EBEBF5),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
