import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Scroll-driven 3D effects for the landing page.
///
/// Everything here is built from Flutter's own `Matrix4` and `CustomPainter`
/// primitives — no 3D package, nothing added to the payload budget (see
/// AGENTS.md). The effects read the shared landing [ScrollController] through
/// [ScrollStage] and compute each element's position in the viewport, so a
/// widget assembles out of 3D space as it scrolls in and flies apart as it
/// leaves.
///
/// Honour the platform "reduce motion" setting: when
/// `MediaQuery.disableAnimations` is true, every effect renders its child flat.

/// Exposes the landing [ScrollController] to descendant effect widgets.
class ScrollStage extends InheritedWidget {
  final ScrollController controller;

  const ScrollStage({
    super.key,
    required this.controller,
    required super.child,
  });

  static ScrollController? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ScrollStage>()?.controller;

  @override
  bool updateShouldNotify(ScrollStage oldWidget) =>
      controller != oldWidget.controller;
}

/// Stable pseudo-random in `[0, 1)` from an integer seed, so each wrapped
/// element keeps the same scatter direction across rebuilds.
double _hash(int seed) {
  final x = math.sin(seed * 127.1 + 311.7) * 43758.5453;
  return x - x.floorToDouble();
}

/// Wraps a single element and flies it in from 3D space as it scrolls into the
/// viewport, then scatters it again as it leaves the top — an assemble /
/// explode effect keyed to scroll position.
///
/// [index] seeds the scatter direction so neighbouring cards fan out instead
/// of moving as one block.
class Explode3D extends StatefulWidget {
  final Widget child;
  final int index;

  /// How far, in logical pixels, a fully scattered element travels.
  final double distance;

  const Explode3D({
    super.key,
    required this.child,
    this.index = 0,
    this.distance = 120,
  });

  @override
  State<Explode3D> createState() => _Explode3DState();
}

class _Explode3DState extends State<Explode3D> {
  ScrollController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ScrollStage.of(context);
    if (next != _controller) {
      _controller?.removeListener(_onScroll);
      _controller = next;
      _controller?.addListener(_onScroll);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _onScroll() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.removeListener(_onScroll);
    super.dispose();
  }

  /// 1 when the element sits in the comfortable reading band, falling to 0 as
  /// it approaches either edge of the viewport.
  double _focus() {
    final object = context.findRenderObject();
    if (object is! RenderBox || !object.hasSize) return 1;
    final media = MediaQuery.maybeOf(context);
    if (media == null) return 1;

    final height = media.size.height;
    final top = object.localToGlobal(Offset.zero).dy;
    final centre = top + object.size.height / 2;

    // Assemble as the centre rises from the bottom edge to mid-screen.
    final enter = ((height - centre) / (height * 0.5)).clamp(0.0, 1.0);
    // Scatter again as the centre passes the top quarter and exits.
    final exit = (centre / (height * 0.28)).clamp(0.0, 1.0);
    return math.min(enter, exit);
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null ||
        (MediaQuery.maybeOf(context)?.disableAnimations ?? false)) {
      return widget.child;
    }

    final focus = _focus();
    if (focus >= 0.999) return widget.child;

    final eased = Curves.easeOutCubic.transform(focus);
    final scatter = 1 - eased;

    final angle = _hash(widget.index) * math.pi * 2;
    final dx = math.cos(angle) * widget.distance * scatter;
    final dy =
        (_hash(widget.index + 53) - 0.5) * widget.distance * 0.8 * scatter;
    final dz = (_hash(widget.index + 17) * 320 + 120) * scatter;
    final rotX = (_hash(widget.index + 7) - 0.5) * 1.2 * scatter;
    final rotY = (_hash(widget.index + 29) - 0.5) * 1.2 * scatter;

    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.0015)
      ..translateByDouble(dx, dy, -dz, 1)
      ..rotateX(rotX)
      ..rotateY(rotY);

    return Opacity(
      opacity: eased.clamp(0.0, 1.0),
      child: Transform(
        alignment: Alignment.center,
        transform: transform,
        child: widget.child,
      ),
    );
  }
}

/// Pointer-driven perspective tilt. The child leans towards the cursor in real
/// 3D, with a soft highlight tracking the pointer. Degrades to a plain child on
/// touch devices and when reduce-motion is on.
class Tilt3D extends StatefulWidget {
  final Widget child;
  final double maxTilt;

  const Tilt3D({super.key, required this.child, this.maxTilt = 0.18});

  @override
  State<Tilt3D> createState() => _Tilt3DState();
}

class _Tilt3DState extends State<Tilt3D> {
  Offset _pointer = Offset.zero; // -1..1 on each axis
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return widget.child;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pointer = Offset.zero;
      }),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          return Listener(
            onPointerHover: (event) {
              if (size.isEmpty) return;
              setState(() {
                _pointer = Offset(
                  (event.localPosition.dx / size.width) * 2 - 1,
                  (event.localPosition.dy / size.height) * 2 - 1,
                );
              });
            },
            child: TweenAnimationBuilder<Offset>(
              tween: Tween(end: _pointer),
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              builder: (context, pointer, child) {
                final transform = Matrix4.identity()
                  ..setEntry(3, 2, 0.0014)
                  ..rotateX(-pointer.dy * widget.maxTilt)
                  ..rotateY(pointer.dx * widget.maxTilt)
                  ..scaleByDouble(
                    _hovered ? 1.02 : 1.0,
                    _hovered ? 1.02 : 1.0,
                    1,
                    1,
                  );
                return Transform(
                  alignment: Alignment.center,
                  transform: transform,
                  child: child,
                );
              },
              child: widget.child,
            ),
          );
        },
      ),
    );
  }
}
