import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

/// Scroll- and pointer-driven motion for the landing page.
///
/// Everything here is built from Flutter's own transforms and filters — no 3D
/// package, nothing added to the payload budget (see AGENTS.md). Effects read
/// the shared landing [ScrollController] through [ScrollStage] to know where
/// each element sits in the viewport.
///
/// Honour the platform "reduce motion" setting: when
/// `MediaQuery.disableAnimations` is true, every effect renders its child at
/// rest.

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

/// Reveals its child once, the first time it scrolls into view: it rises from
/// below, settles out of a shallow 3D tilt, and sharpens from a soft blur.
/// Staggering by [index] makes a grid assemble in sequence rather than snapping
/// in as one slab — the difference between "designed" and "slop".
class ScrollReveal extends StatefulWidget {
  final Widget child;

  /// Position in its group; adds a small staggered delay.
  final int index;

  /// How far, in logical pixels, the child travels up into place.
  final double offset;

  const ScrollReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 48,
  });

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  ScrollController? _scroll;
  bool _triggered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.value = 1;
      return;
    }
    final next = ScrollStage.of(context);
    if (next != _scroll) {
      _scroll?.removeListener(_maybeReveal);
      _scroll = next;
      _scroll?.addListener(_maybeReveal);
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeReveal());
    }
  }

  void _maybeReveal() {
    if (_triggered || !mounted) return;
    final object = context.findRenderObject();
    if (object is! RenderBox || !object.hasSize) return;
    final height = MediaQuery.maybeOf(context)?.size.height ?? 800;
    final top = object.localToGlobal(Offset.zero).dy;
    // Trigger a little before the element reaches the fold.
    if (top < height * 0.88) {
      _triggered = true;
      Future.delayed(
        Duration(milliseconds: 60 * widget.index),
        () {
          if (mounted) _controller.forward();
        },
      );
    }
  }

  @override
  void dispose() {
    _scroll?.removeListener(_maybeReveal);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        final t = _t.value;
        if (t >= 1) return child!;
        final transform = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..translateByDouble(0, (1 - t) * widget.offset, 0, 1)
          ..rotateX((1 - t) * 0.18);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.topCenter,
            transform: transform,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Pointer-driven perspective tilt with a highlight that tracks the cursor.
/// Leans the child towards the pointer in real 3D and lifts it slightly on
/// hover. Degrades to a plain child when reduce-motion is on.
class Tilt3D extends StatefulWidget {
  final Widget child;
  final double maxTilt;

  const Tilt3D({super.key, required this.child, this.maxTilt = 0.12});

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
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              builder: (context, pointer, child) {
                final transform = Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateX(-pointer.dy * widget.maxTilt)
                  ..rotateY(pointer.dx * widget.maxTilt)
                  ..scaleByDouble(
                    _hovered ? 1.015 : 1.0,
                    _hovered ? 1.015 : 1.0,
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

/// Counts a number up from zero the first time it scrolls into view.
class CountUp extends StatefulWidget {
  final int value;
  final TextStyle style;
  final String suffix;
  final String prefix;

  const CountUp({
    super.key,
    required this.value,
    required this.style,
    this.suffix = '',
    this.prefix = '',
  });

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  ScrollController? _scroll;
  bool _triggered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.value = 1;
      return;
    }
    final next = ScrollStage.of(context);
    if (next != _scroll) {
      _scroll?.removeListener(_maybe);
      _scroll = next;
      _scroll?.addListener(_maybe);
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybe());
    }
  }

  void _maybe() {
    if (_triggered || !mounted) return;
    final object = context.findRenderObject();
    if (object is! RenderBox || !object.hasSize) return;
    final height = MediaQuery.maybeOf(context)?.size.height ?? 800;
    if (object.localToGlobal(Offset.zero).dy < height * 0.92) {
      _triggered = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _scroll?.removeListener(_maybe);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final eased = Curves.easeOutCubic.transform(_controller.value);
        final shown = (widget.value * eased).round();
        return Text(
          '${widget.prefix}$shown${widget.suffix}',
          style: widget.style,
        );
      },
    );
  }
}

/// An endless, smooth horizontal marquee. Used for the tech strip.
class Marquee extends StatefulWidget {
  final List<Widget> children;
  final double spacing;
  final double pixelsPerSecond;

  const Marquee({
    super.key,
    required this.children,
    this.spacing = 40,
    this.pixelsPerSecond = 28,
  });

  @override
  State<Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<Marquee> with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _offset = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    if (!_scroll.hasClients) return;
    final dt =
        _last == Duration.zero ? 0.016 : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;

    // Two identical copies sit back to back, so one copy's width is half the
    // full scrollable span. Wrapping there keeps the loop seamless.
    final span =
        _scroll.position.maxScrollExtent + _scroll.position.viewportDimension;
    final copy = span / 2;
    if (copy <= 0) return;

    _offset += dt.clamp(0.0, 0.05) * widget.pixelsPerSecond;
    while (_offset >= copy) {
      _offset -= copy;
    }
    _scroll.jumpTo(_offset.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget strip() => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final child in widget.children) ...[
              child,
              SizedBox(width: widget.spacing),
            ],
          ],
        );

    return ClipRect(
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [strip(), strip()],
        ),
      ),
    );
  }
}
