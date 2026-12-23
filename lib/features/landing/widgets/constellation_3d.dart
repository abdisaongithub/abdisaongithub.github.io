import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/scroll_fx.dart';
import '../../../core/design/tokens.dart';

/// A rotating 3D wireframe icosahedron wrapped in a drifting particle field,
/// projected by hand with a perspective divide. It idles with a slow spin and
/// **explodes outward as the visitor scrolls** — vertices push away from the
/// centre, edges stretch and fade, particles scatter.
///
/// Built from a single [CustomPainter], so it adds nothing to the dependency
/// budget (see AGENTS.md). It paints behind the hero, ignores pointers, and
/// falls back to a single static frame when reduce-motion is on.
class Constellation3D extends StatefulWidget {
  const Constellation3D({super.key});

  @override
  State<Constellation3D> createState() => _Constellation3DState();
}

class _Constellation3DState extends State<Constellation3D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 48),
  )..repeat();

  ScrollController? _scroll;
  double _explode = 0;

  static final _mesh = _IcoMesh.build();
  static final _particles = _buildParticles();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion && _spin.isAnimating) {
      _spin.stop();
      _spin.value = 0.12;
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
    // Fully exploded one viewport-height into the scroll.
    final next = (controller.offset / (height * 0.9)).clamp(0.0, 1.0);
    if ((next - _explode).abs() > 0.001) {
      setState(() => _explode = next);
    }
  }

  @override
  void dispose() {
    _scroll?.removeListener(_onScroll);
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _spin,
          builder: (context, _) => CustomPaint(
            painter: _ConstellationPainter(
              time: _spin.value * math.pi * 2,
              explode: Curves.easeInOut.transform(_explode),
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }

  static List<_V3> _buildParticles() {
    final rng = math.Random(7);
    return List.generate(46, (_) {
      // Points roughly on a shell, so they read as a cloud around the shape.
      final theta = rng.nextDouble() * math.pi * 2;
      final phi = math.acos(2 * rng.nextDouble() - 1);
      final r = 1.6 + rng.nextDouble() * 1.4;
      return _V3(
        r * math.sin(phi) * math.cos(theta),
        r * math.sin(phi) * math.sin(theta),
        r * math.cos(phi),
      );
    });
  }
}

/// A plain 3D vector.
class _V3 {
  final double x, y, z;
  const _V3(this.x, this.y, this.z);
}

/// Icosahedron vertices and edges, derived once from the golden ratio.
class _IcoMesh {
  final List<_V3> vertices;
  final List<(int, int)> edges;

  const _IcoMesh(this.vertices, this.edges);

  static _IcoMesh build() {
    final phi = (1 + math.sqrt(5)) / 2;
    final raw = <_V3>[
      _V3(-1, phi, 0),
      _V3(1, phi, 0),
      _V3(-1, -phi, 0),
      _V3(1, -phi, 0),
      _V3(0, -1, phi),
      _V3(0, 1, phi),
      _V3(0, -1, -phi),
      _V3(0, 1, -phi),
      _V3(phi, 0, -1),
      _V3(phi, 0, 1),
      _V3(-phi, 0, -1),
      _V3(-phi, 0, 1),
    ];
    // Normalise to the unit sphere.
    final norm = raw.map((v) {
      final len = math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z);
      return _V3(v.x / len, v.y / len, v.z / len);
    }).toList();

    // Connect every pair at the icosahedron's edge length (the two shortest
    // distances between normalised vertices).
    final edges = <(int, int)>[];
    double shortest = double.infinity;
    for (var i = 0; i < norm.length; i++) {
      for (var j = i + 1; j < norm.length; j++) {
        final d = _dist(norm[i], norm[j]);
        if (d < shortest) shortest = d;
      }
    }
    for (var i = 0; i < norm.length; i++) {
      for (var j = i + 1; j < norm.length; j++) {
        if ((_dist(norm[i], norm[j]) - shortest).abs() < 0.001) {
          edges.add((i, j));
        }
      }
    }
    return _IcoMesh(norm, edges);
  }

  static double _dist(_V3 a, _V3 b) {
    final dx = a.x - b.x, dy = a.y - b.y, dz = a.z - b.z;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }
}

class _ConstellationPainter extends CustomPainter {
  final double time;
  final double explode;

  _ConstellationPainter({required this.time, required this.explode});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final centre = Offset(size.width * 0.5, size.height * 0.42);
    final scale = math.min(size.width, size.height) * 0.26;

    final rotY = time;
    final rotX = 0.42 + math.sin(time * 0.6) * 0.12;
    final cosY = math.cos(rotY), sinY = math.sin(rotY);
    final cosX = math.cos(rotX), sinX = math.sin(rotX);

    // Explosion pushes everything outward and spreads the camera a touch.
    final spread = 1 + explode * 1.9;
    const camera = 4.2;

    Offset? project(_V3 v, {required double push}) {
      final scaled = push;
      var x = v.x * scaled, y = v.y * scaled, z = v.z * scaled;
      // Rotate Y then X.
      final x1 = x * cosY + z * sinY;
      final z1 = -x * sinY + z * cosY;
      final y1 = y * cosX - z1 * sinX;
      final z2 = y * sinX + z1 * cosX;
      x = x1;
      y = y1;
      final depth = camera - z2;
      if (depth <= 0.1) return null;
      final p = camera / depth;
      return Offset(centre.dx + x * p * scale, centre.dy + y * p * scale);
    }

    final mesh = _Constellation3DState._mesh;

    // Edges — brighten and fade as the shape blows apart.
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = AppColors.accentBright.withValues(
        alpha: (0.34 * (1 - explode * 0.7)).clamp(0.0, 1.0),
      );
    for (final (a, b) in mesh.edges) {
      final pa = project(mesh.vertices[a], push: spread);
      final pb = project(mesh.vertices[b], push: spread);
      if (pa != null && pb != null) canvas.drawLine(pa, pb, edgePaint);
    }

    // Vertices — glowing nodes.
    for (final v in mesh.vertices) {
      final p = project(v, push: spread);
      if (p == null) continue;
      canvas.drawCircle(
        p,
        3.2,
        Paint()
          ..color = AppColors.accentBright.withValues(alpha: 0.9)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(p, 1.8, Paint()..color = Colors.white);
    }

    // Particle cloud — scatters further and dims as the scene explodes.
    final dust = Paint()
      ..color = AppColors.accent.withValues(
        alpha: (0.5 * (1 - explode * 0.5)).clamp(0.0, 1.0),
      );
    final particles = _Constellation3DState._particles;
    for (var i = 0; i < particles.length; i++) {
      final p = project(particles[i], push: 1 + explode * 2.4);
      if (p == null) continue;
      final r = 0.8 + (i % 3) * 0.5;
      canvas.drawCircle(p, r, dust);
    }
  }

  @override
  bool shouldRepaint(_ConstellationPainter old) =>
      old.time != time || old.explode != explode;
}
