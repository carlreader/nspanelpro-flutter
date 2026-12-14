import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

import 'edge_reach.dart';

/// The fork's look: translucent tiles over a dark wallpaper.
///
/// No blur anywhere. A tint is one alpha blend; a BackdropFilter is the frame
/// budget on this GPU, which is why the app has none outside the screensaver.
abstract final class Glass {
  static const ground = Color(0xFF0A0A0E);
  static const tile = Color(0x1AFFFFFF);
  static const line = Color(0x24FFFFFF);
  static const onTile = Color(0xF0FFFFFF);
  static const text = Color(0xFFFFFFFF);
  static const secondary = Color(0xA3EBEBF5);
  static const onText = Color(0xFF000000);
  static const onSecondary = Color(0xC73C3C43);
  static const yellow = Color(0xFFFFD60A);
  static const green = Color(0xFF34C759);
  static const switchOff = Color(0x5C787880);
  static const red = Color(0xFFFF453A);
  static const rain = Color(0xFF7CC3FF);
  static const radius = 22.0;

  static BoxDecoration box({bool on = false, double radius = Glass.radius}) =>
      BoxDecoration(
        color: on ? onTile : tile,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: on ? onTile : line),
      );

  static const tabular = [FontFeature.tabularFigures()];
}

/// The dark wallpaper behind the pages: three soft colour fields on near
/// black. Painted once and cached; nothing in it ever changes.
class Wallpaper extends StatelessWidget {
  const Wallpaper({super.key});

  @override
  Widget build(BuildContext context) => const RepaintBoundary(
    child: CustomPaint(painter: _WallpaperPainter(), size: Size.infinite),
  );
}

class _WallpaperPainter extends CustomPainter {
  const _WallpaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(all, Paint()..color = Glass.ground);
    void field(Alignment at, Color c, double reach) {
      final centre = at.alongSize(size);
      final r = size.shortestSide * reach;
      canvas.drawRect(
        all,
        Paint()
          ..shader = RadialGradient(
            colors: [c, c.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: centre, radius: r)),
      );
    }

    field(const Alignment(-0.64, -0.84), const Color(0xFF3B2F63), 0.50);
    field(const Alignment(0.76, -0.44), const Color(0xFF1C4A60), 0.56);
    field(const Alignment(0, 1.08), const Color(0xFF6A3F27), 0.62);
  }

  @override
  bool shouldRepaint(_WallpaperPainter old) => false;
}

/// One text line that never wraps or overflows its tile.
class OneLine extends StatelessWidget {
  const OneLine(
    this.data, {
    super.key,
    required this.size,
    this.weight = FontWeight.w600,
    this.color = Glass.text,
    this.tabular = false,
    this.shadow = false,
    this.spacing,
    this.height,
  });
  final String data;
  final double size;
  final FontWeight weight;
  final Color color;
  final bool tabular;
  final bool shadow;
  final double? spacing;
  final double? height;

  @override
  Widget build(BuildContext context) => Text(
    data,
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing ?? -0.1,
      fontFeatures: tabular ? Glass.tabular : null,
      shadows: shadow
          ? const [
              Shadow(
                offset: Offset(0, 1),
                blurRadius: 3,
                color: Color(0x80000000),
              ),
            ]
          : null,
    ),
  );
}

/// A coloured round badge with a glyph in it.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 34,
    this.glyph = Glass.text,
  });
  final IconData icon;
  final Color color;
  final double size;
  final Color glyph;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: Icon(icon, size: size * 0.56, color: glyph),
  );
}

/// The Back pill at the top of every full page.
class BackPill extends StatelessWidget {
  const BackPill({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () {
      PanelTouch.note('back');
      Navigator.of(context).maybePop();
    },
    child: Container(
      height: 40,
      padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
      decoration: Glass.box(radius: 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(MdiIcons.chevronLeft, size: 22, color: Glass.text),
          OneLine(label, size: 16),
        ],
      ),
    ),
  );
}
