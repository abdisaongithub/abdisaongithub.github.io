import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import 'solid.dart';

/// The landing page's centrepiece: a computer whose five layers are the five
/// layers of the stack. Its chips, discs and keycaps are labelled with the
/// real tools, so pulling it apart is also reading the skills list.
class Machine {
  Machine._();

  static const double _w = 3.5;
  static const double _h = 2.6;

  /// Front to back — the order the page takes them off in.
  static final List<List<Prism>> layers = [
    _screen(),
    _app(),
    _api(),
    _data(),
    _infra(),
  ];

  static final Atlas atlas = Atlas(layers.expand((layer) => layer));

  static List<Placed> place(MachinePose pose) {
    final view = Matrix4.identity()
      ..rotateX(pose.pitch)
      ..rotateY(pose.yaw);

    final spacing = mix(0.37, 1.25, pose.open);
    final loose = pose.blast > 0.015;
    // The camera follows the layer being discussed down the stack.
    final target = (2 - pose.focus.clamp(0.0, 4.0)) * spacing * pose.follow;

    final placed = <Placed>[];
    for (var layer = 0; layer < layers.length; layer++) {
      final away = pose.focus - layer;
      final peel = span(away, 0.05, 1, Curves.easeInCubic) * pose.follow;
      final fade = (-away).clamp(0.0, 1.0) * 0.86 * pose.follow;
      final z = (2 - layer) * spacing - target;

      final base = view.multiplied(
        Matrix4.identity()
          ..translateByDouble(peel * 2.5, -peel * 7, z + peel * 1.5, 1)
          ..rotateZ(peel * 0.5)
          ..rotateX(peel * 0.9),
      );

      // Gone past the visitor.
      if (peel >= 0.995 && !loose) continue;
      final parts = layers[layer];
      // Shut, only the edges of the plates behind the screen can be seen.
      final shut = pose.open < 0.03 && !loose && layer > 0;
      for (var i = 0; i < (shut ? 1 : parts.length); i++) {
        final prism = parts[i];
        var model = base;
        if (loose) {
          final seed = layer * 50 + i;
          final c = prism.center;
          final b = pose.blast;
          final out = Offset(c.dx + noise(seed) * 1.3, c.dy + noise(seed + 7));
          final direction = out / math.max(out.distance, 0.4);
          final reach = b * (5 + 4 * noise(seed + 3).abs());
          model = view.multiplied(
            Matrix4.identity()
              ..translateByDouble(
                c.dx + direction.dx * reach * 1.25,
                c.dy + direction.dy * reach * 0.9,
                z + b * (noise(seed + 11) * 7 + 2.5),
                1,
              )
              ..rotateX(noise(seed + 13) * b * 5)
              ..rotateY(noise(seed + 17) * b * 5)
              ..rotateZ(noise(seed + 19) * b * 3)
              ..translateByDouble(-c.dx, -c.dy, 0, 1),
          );
        }
        placed.add(
          Placed(
            prism,
            model,
            // While stacked, a plate always sits under its own components.
            order: loose ? 0 : (4 - layer) * 2.0 + (i == 0 ? 0 : 1),
            fade: fade,
          ),
        );
      }
    }
    return placed;
  }

  // --- parts --------------------------------------------------------------

  static Prism _plate(Color color, {Decal? decal}) => Prism.box(
        Offset.zero,
        _w,
        _h,
        -0.06,
        0.06,
        color,
        radius: 0.16,
        decal: decal,
      );

  static Prism _label(
    Offset center,
    double w,
    double h,
    double height,
    Color color,
    String text,
    Color ink, {
    double radius = 0.07,
    double size = 0.21,
  }) =>
      Prism.box(
        center,
        w,
        h,
        0.06,
        0.06 + height,
        color,
        radius: radius,
        decal: (canvas) => DecalText.paint(
          canvas,
          text,
          center,
          size,
          ink,
          family: SheetText.family,
          maxWidth: w * 0.84,
        ),
      );

  static List<Prism> _screen() {
    const bezel = SheetColors.bone;
    const top = -_h / 2 + 0.14;
    return [
      Prism.box(
        const Offset(0, -0.12),
        _w - 0.3,
        _h - 0.5,
        -0.1,
        0.07,
        SheetColors.ink,
        decal: _desktop,
      ),
      Prism.box(const Offset(0, top), _w, 0.28, -0.14, 0.2, bezel, radius: 0.1),
      Prism.box(
        const Offset(0, _h / 2 - 0.22),
        _w,
        0.44,
        -0.14,
        0.2,
        bezel,
        radius: 0.1,
      ),
      Prism.box(
        const Offset(-_w / 2 + 0.12, -0.1),
        0.24,
        _h - 0.5,
        -0.14,
        0.2,
        bezel,
      ),
      Prism.box(
        const Offset(_w / 2 - 0.12, -0.1),
        0.24,
        _h - 0.5,
        -0.14,
        0.2,
        bezel,
      ),
      Prism.disc(
        const Offset(_w / 2 - 0.34, _h / 2 - 0.22),
        0.13,
        0.2,
        0.36,
        SheetColors.signal,
      ),
      for (var i = 0; i < 5; i++)
        Prism.box(
          Offset(-_w / 2 + 0.34 + i * 0.13, _h / 2 - 0.22),
          0.05,
          0.2,
          0.2,
          0.23,
          SheetColors.ink,
        ),
    ];
  }

  /// A miniature of the OS the button actually boots into.
  static void _desktop(Canvas canvas) {
    final paint = Paint();
    void rect(double l, double t, double w, double h, Color color) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(l, t, w, h),
            const Radius.circular(0.05),
          ),
          paint..color = color,
        );

    canvas.drawRect(
      const Rect.fromLTWH(-2, -2, 4, 4),
      paint..color = SheetColors.cobalt,
    );
    canvas.drawCircle(
      const Offset(0.75, -0.2),
      0.95,
      paint..color = SheetColors.signal,
    );
    rect(-1.35, -0.92, 1.75, 1.12, SheetColors.bone);
    rect(-1.35, -0.92, 1.75, 0.17, SheetColors.ink);
    for (final (i, c) in const [
      SheetColors.signal,
      SheetColors.yellow,
      SheetColors.green,
    ].indexed) {
      canvas.drawCircle(
        Offset(-1.24 + i * 0.11, -0.835),
        0.035,
        paint..color = c,
      );
    }
    for (final (i, w) in const [1.2, 0.9, 1.35, 0.6].indexed) {
      rect(-1.22, -0.6 + i * 0.18, w, 0.07, SheetColors.boneSoft);
    }
    rect(-0.25, -0.28, 1.6, 0.92, SheetColors.ink);
    DecalText.paint(
      canvas,
      r'$ whoami',
      const Offset(0.16, -0.08),
      0.17,
      SheetColors.yellow,
      family: SheetText.family,
    );
    DecalText.paint(
      canvas,
      'abdisa tsegaye',
      const Offset(0.36, 0.16),
      0.17,
      SheetColors.bone,
      family: SheetText.family,
    );
    rect(-0.12, 0.33, 0.1, 0.17, SheetColors.bone);
    rect(-0.75, 0.76, 1.5, 0.15, SheetColors.bone);
    for (var i = 0; i < 6; i++) {
      rect(-0.62 + i * 0.22, 0.79, 0.09, 0.09, SheetColors.ink);
    }
  }

  static List<Prism> _app() => [
        _plate(SheetColors.cobalt),
        _label(
          const Offset(-0.72, -0.62),
          1.7,
          0.94,
          0.2,
          SheetColors.bone,
          'Flutter',
          SheetColors.cobalt,
          size: 0.44,
        ),
        _label(
          const Offset(0.9, -0.86),
          1.24,
          0.46,
          0.14,
          SheetColors.yellow,
          'Dart',
          SheetColors.ink,
          size: 0.27,
        ),
        _label(
          const Offset(0.9, -0.3),
          1.24,
          0.46,
          0.2,
          SheetColors.signal,
          'React',
          SheetColors.bone,
          size: 0.27,
        ),
        _label(
          const Offset(-1.1, 0.5),
          0.94,
          0.94,
          0.14,
          SheetColors.ink,
          'Bloc',
          SheetColors.bone,
          size: 0.3,
        ),
        _label(
          const Offset(0.47, 0.32),
          2.02,
          0.56,
          0.2,
          SheetColors.bone,
          'Riverpod',
          SheetColors.ink,
          size: 0.28,
        ),
        for (var i = 0; i < 4; i++)
          Prism.box(
            Offset(-0.36 + i * 0.55, 0.88),
            0.42,
            0.28,
            0.06,
            0.24,
            i.isEven ? SheetColors.yellow : SheetColors.bone,
            radius: 0.06,
          ),
      ];

  static List<Prism> _api() => [
        _plate(SheetColors.green, decal: _traces),
        _label(
          const Offset(-0.15, -0.2),
          1.5,
          1.0,
          0.22,
          SheetColors.ink,
          'TypeScript',
          SheetColors.bone,
          size: 0.3,
        ),
        _label(
          const Offset(-1.22, -0.88),
          0.86,
          0.42,
          0.14,
          SheetColors.ink,
          'Express',
          SheetColors.yellow,
        ),
        _label(
          const Offset(1.15, -0.82),
          0.96,
          0.5,
          0.14,
          SheetColors.bone,
          'Node.js',
          SheetColors.green,
        ),
        _label(
          const Offset(1.18, 0.06),
          0.86,
          0.42,
          0.14,
          SheetColors.ink,
          'Laravel',
          SheetColors.signal,
        ),
        _label(
          const Offset(0.86, 0.86),
          1.5,
          0.46,
          0.18,
          SheetColors.signal,
          'Serverpod',
          SheetColors.bone,
          size: 0.25,
        ),
        for (var i = 0; i < 4; i++)
          Prism.disc(
            Offset(-1.38 + i * 0.36, 0.88),
            0.13,
            0.06,
            0.42,
            i == 2 ? SheetColors.yellow : SheetColors.bone,
          ),
      ];

  static void _traces(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.03
      ..color = SheetColors.bone.withValues(alpha: 0.5);
    for (var i = 0; i < 6; i++) {
      final y = -0.55 + i * 0.13;
      canvas.drawPath(
        Path()
          ..moveTo(-1.7, y - 0.25)
          ..lineTo(-1.3, y - 0.25)
          ..lineTo(-1.05, y)
          ..lineTo(1.0, y)
          ..lineTo(1.3, y + 0.35)
          ..lineTo(1.7, y + 0.35),
        paint,
      );
      canvas.drawLine(
        Offset(-0.7 + i * 0.2, 0.2),
        Offset(-0.7 + i * 0.2, 1.26),
        paint,
      );
    }
  }

  static List<Prism> _data() {
    List<Prism> stack(Offset c, double r, Color color, String name, Color ink) {
      return [
        for (var i = 0; i < 3; i++)
          Prism.disc(
            c,
            r,
            0.06 + i * 0.17,
            0.19 + i * 0.17,
            i == 1 ? SheetColors.ink : color,
            decal: i < 2
                ? null
                : (canvas) => DecalText.paint(
                      canvas,
                      name,
                      c,
                      r * 0.42,
                      ink,
                      family: SheetText.family,
                      maxWidth: r * 1.6,
                    ),
          ),
      ];
    }

    return [
      _plate(SheetColors.yellow),
      ...stack(
        const Offset(-0.78, -0.12),
        0.82,
        SheetColors.bone,
        'PostgreSQL',
        SheetColors.ink,
      ),
      ...stack(
        const Offset(0.62, -0.64),
        0.52,
        SheetColors.signal,
        'Redis',
        SheetColors.bone,
      ),
      ...stack(
        const Offset(1.08, 0.5),
        0.54,
        SheetColors.cobalt,
        'MySQL',
        SheetColors.bone,
      ),
      _label(
        const Offset(0.0, 0.98),
        1.0,
        0.34,
        0.14,
        SheetColors.ink,
        'MongoDB',
        SheetColors.yellow,
        size: 0.19,
      ),
    ];
  }

  static List<Prism> _infra() => [
        _plate(const Color(0xFF2A3036)),
        Prism.disc(
          const Offset(-0.82, -0.22),
          0.84,
          0.06,
          0.24,
          SheetColors.signal,
          decal: (canvas) {
            const c = Offset(-0.82, -0.22);
            canvas.drawCircle(c, 0.74, Paint()..color = SheetColors.ink);
            final blade = Paint()..color = SheetColors.bone;
            for (var i = 0; i < 7; i++) {
              canvas.save();
              canvas.translate(c.dx, c.dy);
              canvas.rotate(i * 2 * math.pi / 7);
              canvas.drawPath(
                Path()
                  ..moveTo(0.1, -0.06)
                  ..quadraticBezierTo(0.42, -0.3, 0.7, -0.1)
                  ..quadraticBezierTo(0.42, 0.0, 0.1, 0.08)
                  ..close(),
                blade,
              );
              canvas.restore();
            }
          },
        ),
        Prism.disc(
          const Offset(-0.82, -0.22),
          0.2,
          0.24,
          0.34,
          SheetColors.yellow,
        ),
        for (var i = 0; i < 6; i++)
          Prism.box(
            Offset(0.42 + i * 0.22, -0.62),
            0.09,
            0.98,
            0.06,
            0.5,
            SheetColors.bone,
          ),
        _label(
          const Offset(0.98, 0.22),
          1.3,
          0.42,
          0.2,
          SheetColors.cobalt,
          'Docker',
          SheetColors.bone,
          size: 0.25,
        ),
        _label(
          const Offset(0.62, 0.86),
          2.02,
          0.46,
          0.2,
          SheetColors.bone,
          'GitHub Actions',
          SheetColors.ink,
          size: 0.25,
        ),
        _label(
          const Offset(-1.1, 0.96),
          1.0,
          0.36,
          0.14,
          SheetColors.yellow,
          'Tests',
          SheetColors.ink,
        ),
      ];
}

@immutable
class MachinePose {
  final double yaw;
  final double pitch;

  /// 0 assembled, 1 fully pulled apart along its axis.
  final double open;

  /// Which layer is up front, 0 (screen) to 4 (infrastructure).
  final double focus;

  /// How strongly [focus] applies: 0 shows the whole machine.
  final double follow;

  /// 0 intact, 1 every part gone its own way.
  final double blast;

  const MachinePose({
    required this.yaw,
    required this.pitch,
    this.open = 0,
    this.focus = 0,
    this.follow = 0,
    this.blast = 0,
  });
}
