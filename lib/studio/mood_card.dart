import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

import '../cards/env.dart';
import '../config/dashboard.dart';
import '../ha/states.dart';
import '../util/color.dart';
import '../util/icons.dart';
import 'edge_reach.dart';
import 'glass.dart';

/// `custom:nspanel-mood-card` (native and web): a small grid of buttons for
/// the moods of a room, such as Bright, Dim, Warm, White and All off.
///
/// Options: `columns` (default 2), `height` (default: 46 per row), `buttons`.
/// Each button has `name`, `service` and `data` (what a tap calls), and either
/// `icon` (with an optional `tint` colour) or `dot` (a colour swatch). A
/// button with `entity` and `state` is white while that entity is in that
/// state, which is how Bright or Dim shows as the one in force. `span` makes
/// a button as wide as that many columns.
class MoodCard extends StatelessWidget {
  const MoodCard({super.key, required this.config, required this.env});
  final CardConfig config;
  final PanelEnv env;

  static const _row = 46.0;
  static const _gap = 8.0;

  void _tap(CardConfig b) {
    PanelTouch.note('mood ${b.str('name') ?? ''}');
    final service = b.str('service');
    if (service == null || !service.contains('.')) return;
    final parts = service.split('.');
    final data = b['data'];
    env.conn.callService(
      parts.first,
      parts.sublist(1).join('.'),
      data is Map ? data.cast<String, dynamic>() : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final buttons = config.maps('buttons');
    if (buttons.isEmpty) return const SizedBox.shrink();
    final columns = config.numOr('columns', 2).round().clamp(1, 4);
    int spanOf(CardConfig b) {
      final v = b['span'];
      return (v is num ? v.round() : 1).clamp(1, columns);
    }

    final rows = <List<CardConfig>>[];
    var used = 0;
    for (final b in buttons) {
      final span = spanOf(b);
      if (rows.isEmpty || used + span > columns) {
        rows.add(<CardConfig>[]);
        used = 0;
      }
      rows.last.add(b);
      used += span;
    }
    final natural = rows.length * _row + (rows.length - 1) * _gap;
    return SizedBox(
      height: config.numOr('height', natural),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: _gap),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < rows[i].length; j++) ...[
                    if (j > 0) const SizedBox(width: _gap),
                    Expanded(
                      flex: spanOf(rows[i][j]),
                      child: _MoodButton(
                        button: rows[i][j],
                        env: env,
                        onTap: () => _tap(rows[i][j]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MoodButton extends StatelessWidget {
  const _MoodButton({
    required this.button,
    required this.env,
    required this.onTap,
  });
  final CardConfig button;
  final PanelEnv env;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final entity = button.str('entity') ?? '';
    final wanted = button['state']?.toString();
    return ValueListenableBuilder<HaState?>(
      valueListenable: env.states.listen(entity),
      builder: (context, s, _) {
        final on =
            entity.isNotEmpty &&
            wanted != null &&
            s != null &&
            !s.isBroken &&
            s.state == wanted;
        final dot = parseHex(button.str('dot'));
        final iconName = button.str('icon');
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: Glass.box(on: on, radius: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (dot != null) ...[
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: dot,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x40000000)),
                    ),
                  ),
                  const SizedBox(width: 7),
                ] else if (iconName != null && iconName.isNotEmpty) ...[
                  Icon(
                    mdi(iconName, MdiIcons.lightbulb),
                    size: 18,
                    color: on
                        ? Glass.onText
                        : (parseHex(button.str('tint')) ?? Glass.text),
                  ),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: OneLine(
                    button.str('name') ?? '',
                    size: 16,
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
