import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What the pages opened over the dashboard tell the app about a touch.
///
/// Those pages are routes of their own, so they sit outside the listener the
/// dashboard has: without this a touch on one made no click and did not count
/// as somebody being at the panel.
class PanelTouch {
  /// Set by the app: called for every finger that lands on a page.
  static void Function(Offset position)? onDown;

  /// One line in the log for what a tap did. `adb logcat -s flutter`.
  static void note(String what) => debugPrint('tap: $what');
}

/// Lets the controls next to the rim of the glass be pressed on the rim.
///
/// The cards stop 12 px short of the edge of the screen, and a finger that
/// aims at a button down there lands on the margin as often as on the button
/// (measured on the panel: presses at y 465 to 472 for a button that ends at
/// 468). A touch inside [reach] of an edge is hit-tested as if it had landed
/// [reach] in, so it finds the control beside it. Only the hit test moves:
/// the gesture still gets the finger's real position.
class EdgeReach extends SingleChildRenderObjectWidget {
  const EdgeReach({
    super.key,
    this.reach = const EdgeInsets.all(16),
    super.child,
  });

  final EdgeInsets reach;

  @override
  RenderEdgeReach createRenderObject(BuildContext context) =>
      RenderEdgeReach(reach);

  @override
  void updateRenderObject(BuildContext context, RenderEdgeReach renderObject) {
    renderObject.reach = reach;
  }
}

class RenderEdgeReach extends RenderProxyBox {
  RenderEdgeReach(this.reach);

  EdgeInsets reach;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    final inner = reach.deflateRect(Offset.zero & size);
    if (inner.width < 2 || inner.height < 2) {
      return super.hitTest(result, position: position);
    }
    final moved = Offset(
      position.dx.clamp(inner.left, inner.right - 1).toDouble(),
      position.dy.clamp(inner.top, inner.bottom - 1).toDouble(),
    );
    return super.hitTest(result, position: moved);
  }
}
