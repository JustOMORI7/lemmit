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
/// Dragging right ("start to end") triggers [startToEnd]; dragging left
/// triggers [endToStart]. The child springs back after release; the action
/// fires only past [thresholdFactor] of the widget width. Vertical scrolling
/// is unaffected because the drag recognizer only wins horizontal gestures.
class SwipeActions extends StatefulWidget {
  const SwipeActions({
    super.key,
    required this.child,
    this.startToEnd,
    this.endToStart,
    this.enabled = true,
    this.thresholdFactor = 0.35,
  });

  final Widget child;
  final SwipeActionSpec? startToEnd;
  final SwipeActionSpec? endToStart;
  final bool enabled;
  final double thresholdFactor;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions>
    with SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  double _offset = 0;
  double _resetFrom = 0;
  bool _crossed = false;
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

  double get _threshold => _width * widget.thresholdFactor;

  void _onDragStart(DragStartDetails _) {
    _resetController.stop();
    _offset = _currentOffset;
    _crossed = _offset.abs() > _threshold;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final next = _offset + details.delta.dx;
    final maxRight = widget.startToEnd == null ? 0.0 : _width * 0.6;
    final maxLeft = widget.endToStart == null ? 0.0 : -_width * 0.6;
    setState(() {
      _offset = next.clamp(maxLeft, maxRight).toDouble();
    });
    final crossed = _offset.abs() > _threshold;
    if (crossed && !_crossed) {
      HapticFeedback.selectionClick();
    }
    _crossed = crossed;
  }

  void _onDragEnd(DragEndDetails _) {
    final offset = _offset;
    final triggered = offset > _threshold
        ? widget.startToEnd
        : offset < -_threshold
            ? widget.endToStart
            : null;
    _resetFrom = offset;
    _offset = 0;
    _crossed = false;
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
        final spec = offset >= 0 ? widget.startToEnd : widget.endToStart;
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
