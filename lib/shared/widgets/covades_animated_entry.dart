import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

/// Smooth fade + gentle upward slide entry animation for list items and cards.
class CovadesAnimatedEntry extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration? duration;
  final Offset beginOffset;

  const CovadesAnimatedEntry({
    super.key,
    required this.child,
    this.index = 0,
    this.duration,
    this.beginOffset = const Offset(0, 0.04),
  });

  @override
  State<CovadesAnimatedEntry> createState() => _CovadesAnimatedEntryState();
}

class _CovadesAnimatedEntryState extends State<CovadesAnimatedEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    final delayMs = (widget.index.clamp(0, 8)) * AppMotion.stagger.inMilliseconds;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration ?? AppMotion.normal,
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.standardCurve,
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _offset = Tween<Offset>(begin: widget.beginOffset, end: Offset.zero).animate(curved);

    if (delayMs == 0) {
      _controller.forward();
    } else {
      _delayTimer = Timer(Duration(milliseconds: delayMs), () {
        if (mounted) {
          _controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _offset,
        child: widget.child,
      ),
    );
  }
}

/// Subtle tactile scale feedback for interactive cards and action tiles.
class CovadesTapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final BorderRadius? borderRadius;

  const CovadesTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.borderRadius,
  });

  @override
  State<CovadesTapScale> createState() => _CovadesTapScaleState();
}

class _CovadesTapScaleState extends State<CovadesTapScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: AppMotion.fast,
        curve: AppMotion.standardCurve,
        child: widget.child,
      ),
    );
  }
}
