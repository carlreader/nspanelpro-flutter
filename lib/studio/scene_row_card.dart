import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

import '../cards/env.dart';
import '../config/dashboard.dart';
import '../ui/sheet.dart';
import '../ui/theme.dart';
import '../util/color.dart';
import '../util/icons.dart';
import 'edge_reach.dart';
import 'glass.dart';
import 'pages.dart';

/// `custom:nspanel-scene-row-card` (native only): a row of glass buttons,
/// each with a coloured badge.
///
/// Options: `height` (default 58), `buttons`: each `name`, `icon`, `color`,
/// and either `service` (+ `data`) to call, or `text` for a page that opens
/// with that line on it and a way back.
class SceneRowCard extends StatelessWidget {
  const SceneRowCard({super.key, required this.config, required this.env});
  final CardConfig config;
  final PanelEnv env;

  void _tap(BuildContext context, CardConfig b) {
    PanelTouch.note('scene ${b.str('name') ?? ''}');
    final service = b.str('service');
    if (service != null && service.contains('.')) {
      final parts = service.split('.');
      final data = b['data'];
      env.conn.callService(
        parts.first,
        parts.sublist(1).join('.'),
        data is Map ? data.cast<String, dynamic>() : null,
      );
      return;
    }
    showControlSheetBuilder(
      context,
      (_) => LandingPage(
        title: b.str('name') ?? '',
        text: b.str('text') ?? '',
        icon: mdi(b.str('icon'), MdiIcons.home),
        color: parseHex(b.str('color')) ?? Ns.amber,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final buttons = config.maps('buttons');
    return SizedBox(
      height: config.numOr('height', 58),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < buttons.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _tap(context, buttons[i]),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: Glass.box(),
                  child: Row(
                    children: [
                      IconBadge(
                        icon: mdi(buttons[i].str('icon'), MdiIcons.home),
                        color:
                            parseHex(buttons[i].str('color')) ?? Ns.amber,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: OneLine(buttons[i].str('name') ?? '', size: 17),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
