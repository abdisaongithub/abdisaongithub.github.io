import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

/// What the landing page shares with everything that moves on it.
class LandingScope extends InheritedWidget {
  final ScrollController scroll;

  /// Cursor position over the viewport, -1..1 on each axis.
  final ValueNotifier<Offset> pointer;

  const LandingScope({
    super.key,
    required this.scroll,
    required this.pointer,
    required super.child,
  });

  static LandingScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LandingScope>()!;

  @override
  bool updateShouldNotify(LandingScope old) =>
      scroll != old.scroll || pointer != old.pointer;
}

@immutable
class SolidFrame {
  /// Scroll-driven value, smoothed so wheel notches do not show.
  final double value;

  /// Smoothed cursor, -1..1.
  final Offset pointer;

  /// Seconds since this view first appeared. Zero under reduced motion.
  final double time;

  /// 1 on the first frame, easing to 0 as the entrance plays out.
  final double intro;

  const SolidFrame(this.value, this.pointer, this.time, this.intro);
}

/// A canvas that animates only while it is on screen.
class SolidView extends StatefulWidget {
  /// Reads the current scroll-driven value.
  final double Function() target;
  final void Function(Canvas canvas, Size size, SolidFrame frame) paint;
  final bool playIntro;

  const SolidView({
    super.key,
    required this.target,
    required this.paint,
    this.playIntro = false,
  });

  @override
  State<SolidView> createState() => _SolidViewState();
}

class _SolidViewState extends State<SolidView>
    with SingleTickerProviderStateMixin {
  static const double _introSeconds = 1.7;

  late final Ticker _ticker;
  final _frame = ValueNotifier(const SolidFrame(0, Offset.zero, 0, 1));
  ScrollController? _scroll;
  Duration _last = Duration.zero;
  bool _started = false;
  bool _still = false;

  /// Consecutive ticks spent off screen. A long jump looks off screen for one
  /// frame, until [Pinned] catches up, so one miss is not enough to sleep.
  int _missed = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    final scroll = LandingScope.of(context).scroll;
    if (scroll != _scroll) {
      _scroll?.removeListener(_wake);
      _scroll = scroll..addListener(_wake);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _wake());
  }

  bool get _visible {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    final top = box.localToGlobal(Offset.zero).dy;
    return top < MediaQuery.sizeOf(context).height && top + box.size.height > 0;
  }

  void _wake() {
    if (!mounted) return;
    if (_still) {
      _frame.value = SolidFrame(widget.target(), Offset.zero, 0, 0);
      return;
    }
    if (_ticker.isActive) return;
    // Measured after layout, once any pinned ancestor has moved.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _still || _ticker.isActive || !_visible) return;
      _last = Duration.zero;
      _missed = 0;
      _ticker.start();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _tick(Duration elapsed) {
    _missed = _visible ? 0 : _missed + 1;
    if (_missed > 3) {
      _ticker.stop();
      return;
    }
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;

    final old = _frame.value;
    final target = widget.target();
    final follow = (dt * 11).clamp(0.0, 1.0);
    final time = old.time + dt;
    _frame.value = SolidFrame(
      _started ? old.value + (target - old.value) * follow : target,
      Offset.lerp(
        old.pointer,
        LandingScope.of(context).pointer.value,
        (dt * 5).clamp(0.0, 1.0),
      )!,
      time,
      widget.playIntro ? 1 - (time / _introSeconds).clamp(0.0, 1.0) : 0,
    );
    _started = true;
  }

  @override
  void dispose() {
    _scroll?.removeListener(_wake);
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: _SolidPainter(_frame, widget.paint),
          size: Size.infinite,
        ),
      );
}

class _SolidPainter extends CustomPainter {
  final ValueNotifier<SolidFrame> frame;
  final void Function(Canvas, Size, SolidFrame) draw;

  _SolidPainter(this.frame, this.draw) : super(repaint: frame);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    draw(canvas, size, frame.value);
  }

  @override
  bool shouldRepaint(_SolidPainter old) => true;
}

/// Holds [child] still for [screens] viewport-heights of scrolling, then lets
/// it go. [builder] receives how far through the section the page is, in
/// viewport heights: negative while approaching, 0 when the section reaches
/// the top.
class Pinned extends StatefulWidget {
  final double screens;
  final double viewport;
  final Widget Function(BuildContext context, ValueNotifier<double> progress)
      builder;

  const Pinned({
    super.key,
    required this.screens,
    required this.viewport,
    required this.builder,
  });

  @override
  State<Pinned> createState() => _PinnedState();
}

class _PinnedState extends State<Pinned> {
  final _progress = ValueNotifier<double>(-1);
  ScrollController? _scroll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scroll = LandingScope.of(context).scroll;
    if (scroll != _scroll) {
      _scroll?.removeListener(_measure);
      _scroll = scroll..addListener(_measure);
    }
    _measureSoon();
  }

  @override
  void didUpdateWidget(Pinned old) {
    super.didUpdateWidget(old);
    _measureSoon();
  }

  void _measureSoon() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());

  void _measure() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    _progress.value = -box.localToGlobal(Offset.zero).dy / widget.viewport;
  }

  @override
  void dispose() {
    _scroll?.removeListener(_measure);
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final travel = widget.screens;
    return SizedBox(
      height: (travel + 1) * widget.viewport,
      child: Align(
        alignment: Alignment.topCenter,
        child: ValueListenableBuilder<double>(
          valueListenable: _progress,
          builder: (context, progress, child) => Transform.translate(
            offset: Offset(0, progress.clamp(0.0, travel) * widget.viewport),
            child: child,
          ),
          child: SizedBox(
            height: widget.viewport,
            width: double.infinity,
            child: widget.builder(context, _progress),
          ),
        ),
      ),
    );
  }
}
