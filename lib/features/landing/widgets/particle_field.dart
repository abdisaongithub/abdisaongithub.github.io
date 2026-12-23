import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

import '../../../core/design/scroll_fx.dart';
import '../../../core/design/tokens.dart';

/// An interactive particle network behind the landing content.
///
/// Particles drift in a slow current, connect to their neighbours with hairline
/// links, and parallax away from the cursor by depth. As the visitor scrolls,
/// the whole field **detonates outward** from the centre and fades, so the hero
/// gives way to the content below.
///
/// Built from a single [CustomPainter] driven by one [Ticker] — no 3D package,
/// nothing added to the payload budget (see AGENTS.md). Falls back to a single
/// static frame when reduce-motion is on.
class ParticleField extends StatefulWidget {
  /// Cursor position, normalised to the field (0..1 on each axis), or null when
  /// the pointer is away.
  final ValueListenable<Offset?> pointer;

  const ParticleField({super.key, required this.pointer});

  @override
  State<ParticleField> createState() => _ParticleFieldState();
}

class _ParticleFieldState extends State<ParticleField>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _repaint = ValueNotifier<int>(0);

  final _rng = math.Random(42);
  late final List<_Particle> _particles = List.generate(
    72,
    (_) => _Particle(
      pos: Offset(_rng.nextDouble(), _rng.nextDouble()),
      vel: Offset(
        (_rng.nextDouble() - 0.5) * 0.018,
        (_rng.nextDouble() - 0.5) * 0.018,
      ),
      depth: 0.25 + _rng.nextDouble() * 0.75,
    ),
  );

  ScrollController? _scroll;
  double _explode = 0;
  Duration _last = Duration.zero;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) {
      _ticker.stop();
      _repaint.value++;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }

    final next = ScrollStage.of(context);
    if (next != _scroll) {
      _scroll?.removeListener(_onScroll);
      _scroll = next;
      _scroll?.addListener(_onScroll);
      _onScroll();
    }
  }

  void _onScroll() {
    final controller = _scroll;
    if (controller == null || !controller.hasClients) return;
    final height = MediaQuery.maybeOf(context)?.size.height ?? 800;
    _explode = (controller.offset / (height * 0.85)).clamp(0.0, 1.0);
  }

  void _onTick(Duration elapsed) {
    final dt =
        _last == Duration.zero ? 0.016 : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final step = dt.clamp(0.0, 0.05);

    for (final p in _particles) {
      var x = p.pos.dx + p.vel.dx * step * (0.4 + p.depth);
      var y = p.pos.dy + p.vel.dy * step * (0.4 + p.depth);
      if (x < -0.05) x += 1.1;
      if (x > 1.05) x -= 1.1;
      if (y < -0.05) y += 1.1;
      if (y > 1.05) y -= 1.1;
      p.pos = Offset(x, y);
    }
    _repaint.value++;
  }

  @override
  void dispose() {
    _scroll?.removeListener(_onScroll);
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: ValueListenableBuilder<Offset?>(
          valueListenable: widget.pointer,
          builder: (context, pointer, _) => CustomPaint(
            painter: _FieldPainter(
              particles: _particles,
              pointer: pointer,
              explode: Curves.easeIn.transform(_explode),
              repaint: _repaint,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _Particle {
  Offset pos; // normalised 0..1
  final Offset vel; // normalised / second
  final double depth; // 0..1, near = 1

  _Particle({required this.pos, required this.vel, required this.depth});
}

class _FieldPainter extends CustomPainter {
  final List<_Particle> particles;
  final Offset? pointer;
  final double explode;

  _FieldPainter({
    required this.particles,
    required this.pointer,
    required this.explode,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final centre = Offset(size.width / 2, size.height * 0.42);
    final diag = size.shortestSide;
    final linkDist = diag * 0.16;
    final fade = (1 - explode).clamp(0.0, 1.0);
    if (fade <= 0.01) return;

    // Resolve every particle to a screen point, with cursor parallax and the
    // scroll detonation applied.
    final points = List<Offset>.filled(particles.length, Offset.zero);
    for (var i = 0; i < particles.length; i++) {
      final p = particles[i];
      var dx = p.pos.dx * size.width;
      var dy = p.pos.dy * size.height;

      if (pointer != null) {
        final px = pointer!.dx * size.width;
        final py = pointer!.dy * size.height;
        // Parallax: nearer particles shift more with the cursor.
        dx += (px - centre.dx) * 0.04 * p.depth;
        dy += (py - centre.dy) * 0.04 * p.depth;
        // Gentle repulsion within a small radius.
        final toP = Offset(dx - px, dy - py);
        final d = toP.distance;
        const radius = 120.0;
        if (d < radius && d > 0.001) {
          final push = (1 - d / radius) * 26;
          dx += toP.dx / d * push;
          dy += toP.dy / d * push;
        }
      }

      // Detonation: push outward from the centre by depth.
      final outward = Offset(dx - centre.dx, dy - centre.dy);
      dx += outward.dx * explode * (0.6 + p.depth) * 1.4;
      dy += outward.dy * explode * (0.6 + p.depth) * 1.4;

      points[i] = Offset(dx, dy);
    }

    // Links between near neighbours.
    final linkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        final a = points[i], b = points[j];
        final d = (a - b).distance;
        if (d >= linkDist) continue;
        final strength = (1 - d / linkDist) * 0.5 * fade;
        linkPaint.color = AppColors.accentBright.withValues(alpha: strength);
        canvas.drawLine(a, b, linkPaint);
      }
    }

    // Links from the cursor to nearby particles — the field reacts to you.
    if (pointer != null && explode < 0.4) {
      final px = pointer!.dx * size.width;
      final py = pointer!.dy * size.height;
      final cursor = Offset(px, py);
      final cursorLink = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      for (final point in points) {
        final d = (point - cursor).distance;
        if (d >= linkDist * 1.3) continue;
        final strength = (1 - d / (linkDist * 1.3)) * 0.6 * fade;
        cursorLink.color = AppColors.accent.withValues(alpha: strength);
        canvas.drawLine(cursor, point, cursorLink);
      }
    }

    // Nodes, with a soft glow on the nearer ones.
    for (var i = 0; i < points.length; i++) {
      final p = particles[i];
      final r = (0.8 + p.depth * 1.8);
      if (p.depth > 0.7) {
        canvas.drawCircle(
          points[i],
          r * 2.4,
          Paint()
            ..color = AppColors.accentBright.withValues(alpha: 0.18 * fade)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }
      canvas.drawCircle(
        points[i],
        r,
        Paint()
          ..color = Color.lerp(
            AppColors.accent,
            Colors.white,
            p.depth * 0.5,
          )!
              .withValues(alpha: (0.45 + p.depth * 0.5) * fade),
      );
    }
  }

  @override
  bool shouldRepaint(_FieldPainter old) => false; // repaint via Listenable
}
