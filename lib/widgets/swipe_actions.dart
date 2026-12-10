import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// One direction of a horizontal swipe.
class SwipeActionSpec {
  const SwipeActionSpec({
    required this.icon,
    required this.label,
    required this.onTrigger,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTrigger;
  final Color? color;
}

/// Wraps a child so horizontal swipes reveal and trigger actions.
///
/// Two-tier gestures: dragging right past [lightFactor] triggers
/// [startToEnd]; dragging further past [heavyFactor] swaps the revealed
/// action to [startToEndHeavy] (falling back to [startToEnd]). Mirrored for
/// left swipes. The child springs back after release. Vertical scrolling is
/// unaffected because the drag recognizer only wins horizontal gestures.
class SwipeActions extends StatefulWidget {
  const SwipeActions({
    super.key,
    required this.child,
    this.startToEnd,
    this.endToStart,
    this.startToEndHeavy,
    this.endToStartHeavy,
    this.enabled = true,
    this.lightFactor = 0.25,
    this.heavyFactor = 0.5,
  });

  final Widget child;
  final SwipeActionSpec? startToEnd;
  final SwipeActionSpec? endToStart;
  final SwipeActionSpec? startToEndHeavy;
  final SwipeActionSpec? endToStartHeavy;
  final bool enabled;
  final double lightFactor;
  final double heavyFactor;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions>
    with SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  double _offset = 0;
  double _resetFrom = 0;
  bool _crossedLight = false;
  bool _crossedHeavy = false;
  double _width = 0;

  bool get _animating => _resetController.isAnimating;

  double get _currentOffset =>
      _animating ? _resetFrom * (1 - _resetController.value) : _offset;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  double get _light => _width * widget.lightFactor;
  double get _heavy => _width * widget.heavyFactor;

  SwipeActionSpec? _specFor(double offset, {required bool heavy}) {
    if (offset >= 0) {
      return heavy && widget.startToEndHeavy != null
          ? widget.startToEndHeavy
          : widget.startToEnd;
    }
    return heavy && widget.endToStartHeavy != null
        ? widget.endToStartHeavy
        : widget.endToStart;
  }

  void _onDragStart(DragStartDetails _) {
    _resetController.stop();
    _offset = _currentOffset;
    _crossedLight = _offset.abs() > _light;
    _crossedHeavy = _offset.abs() > _heavy;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final next = _offset + details.delta.dx;
    final maxRight = widget.startToEnd == null ? 0.0 : _width * 0.75;
    final maxLeft = widget.endToStart == null ? 0.0 : -_width * 0.75;
    setState(() {
      _offset = next.clamp(maxLeft, maxRight).toDouble();
    });
    final light = _offset.abs() > _light;
    final heavy = _offset.abs() > _heavy;
    if (light && !_crossedLight) {
      HapticFeedback.selectionClick();
    }
    if (heavy && !_crossedHeavy) {
      HapticFeedback.lightImpact();
    }
    _crossedLight = light;
    _crossedHeavy = heavy;
  }

  void _onDragEnd(DragEndDetails _) {
    final offset = _offset;
    SwipeActionSpec? triggered;
    if (offset.abs() > _light) {
      triggered = _specFor(offset, heavy: offset.abs() > _heavy);
    }
    _resetFrom = offset;
    _offset = 0;
    _crossedLight = false;
    _crossedHeavy = false;
    if (mounted) {
      setState(() {});
      _resetController.forward(from: 0);
    }
    triggered?.onTrigger();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled ||
        (widget.startToEnd == null && widget.endToStart == null)) {
      return widget.child;
    }
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        final offset = _currentOffset;
        final spec = _specFor(offset, heavy: offset.abs() > _heavy);
        final active = offset.abs() > 8 && spec != null;
        final color = spec?.color ?? colors.accent;

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: _onDragStart,
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          onHorizontalDragCancel: () => _onDragEnd(DragEndDetails()),
          child: Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: active
                      ? color.withValues(alpha: 0.18)
                      : colors.surfaceRaised,
                  child: active
                      ? Align(
                          alignment: offset >= 0
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (offset >= 0) ...[
                                  Icon(spec.icon, size: 22, color: color),
                                  const SizedBox(width: 8),
                                  Text(
                                    spec.label,
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ] else ...[
                                  Text(
                                    spec.label,
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(spec.icon, size: 22, color: color),
                                ],
                              ],
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              Transform.translate(
                offset: Offset(offset, 0),
                child: Material(
                  color: colors.background,
                  child: widget.child,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
