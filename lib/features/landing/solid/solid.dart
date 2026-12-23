import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A very small solid-geometry renderer: flat-shaded prisms on a [Canvas].
///
/// Everything 3D on the landing page is drawn with this. It exists because a
/// real 3D package would blow the payload budget (see AGENTS.md), and because
/// every part we need — plates, chips, discs, keycaps — is a convex outline
/// pushed along z.
///
/// Axes follow the canvas: x right, y down, z towards the viewer.

/// Draws on the front face of a [Prism], in the prism's own units. Called
/// once, to print a texture, and clipped to the outline.
typedef Decal = void Function(Canvas canvas);

@immutable
class Prism {
  /// Convex, clockwise on screen (positive shoelace area).
  final List<Offset> outline;
  final double z0;
  final double z1;
  final Color color;
  final Decal? decal;

  const Prism(
    this.outline,
    this.z0,
    this.z1,
    this.color, {
    this.decal,
  });

  /// A box centred on [center].
  factory Prism.box(
    Offset center,
    double w,
    double h,
    double z0,
    double z1,
    Color color, {
    double radius = 0,
    Decal? decal,
  }) {
    final rect = Rect.fromCenter(center: center, width: w, height: h);
    return Prism(
      radius <= 0
          ? [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft]
          : _rounded(rect, radius),
      z0,
      z1,
      color,
      decal: decal,
    );
  }

  factory Prism.disc(
    Offset center,
    double r,
    double z0,
    double z1,
    Color color, {
    Decal? decal,
  }) {
    const n = 32;
    return Prism(
      [
        for (var i = 0; i < n; i++)
          center + Offset.fromDirection(i * 2 * math.pi / n, r),
      ],
      z0,
      z1,
      color,
      decal: decal,
    );
  }

  static List<Offset> _rounded(Rect rect, double r) {
    const steps = 3;
    final corners = [
      (rect.topLeft + Offset(r, r), math.pi),
      (rect.topRight + Offset(-r, r), 1.5 * math.pi),
      (rect.bottomRight + Offset(-r, -r), 0.0),
      (rect.bottomLeft + Offset(r, -r), 0.5 * math.pi),
    ];
    return [
      for (final (center, start) in corners)
        for (var i = 0; i <= steps; i++)
          center + Offset.fromDirection(start + i / steps * math.pi / 2, r),
    ];
  }

  Offset get center {
    var sum = Offset.zero;
    for (final p in outline) {
      sum += p;
    }
    return sum / outline.length.toDouble();
  }
}

/// A prism with its place in the world and in the paint order.
class Placed {
  final Prism prism;
  final Matrix4 model;

  /// Painted low to high. Parts at the same order sort by depth.
  final double order;

  /// 0 = full colour, 1 = faded into [Scene.backdrop].
  final double fade;

  const Placed(this.prism, this.model, {this.order = 0, this.fade = 0});
}

class Scene {
  final Offset origin;

  /// Pixels per world unit at z = 0.
  final double unit;

  /// Distance from the eye to z = 0, in world units.
  final double eye;
  final Color backdrop;

  const Scene({
    required this.origin,
    required this.unit,
    required this.backdrop,
    this.eye = 11,
  });

  Matrix4 get _projection => Matrix4.identity()
    ..translateByDouble(origin.dx, origin.dy, 0, 1)
    ..multiply(Matrix4.identity()..setEntry(3, 2, -1 / (eye * unit)))
    ..scaleByDouble(unit, unit, unit, 1);

  /// Draws [parts], all of which must have been printed on [atlas].
  ///
  /// The scene goes out as triangles in a handful of draw calls. Drawing each
  /// face as a path looks the same but ran at 20 fps and could freeze the tab.
  void paint(Canvas canvas, Rect bounds, Atlas atlas, Iterable<Placed> parts) {
    final projection = _projection;
    final items = <(Placed, double)>[
      for (final part in parts) (part, _depth(part)),
    ]..sort((a, b) {
        final byOrder = a.$1.order.compareTo(b.$1.order);
        return byOrder != 0 ? byOrder : a.$2.compareTo(b.$2);
      });

    final mesh = _Mesh(canvas, atlas.shader);
    for (final (part, depth) in items) {
      // Close to or behind the eye: it has flown past the visitor.
      if (depth > eye * 0.86) continue;
      _addPrism(mesh, bounds, projection, atlas, part);
    }
    mesh.flush();
  }

  static double _depth(Placed part) {
    final c = part.prism.center;
    final m = part.model.storage;
    final z = (part.prism.z0 + part.prism.z1) / 2;
    return m[2] * c.dx + m[6] * c.dy + m[10] * z + m[14];
  }

  void _addPrism(
    _Mesh mesh,
    Rect bounds,
    Matrix4 projection,
    Atlas atlas,
    Placed part,
  ) {
    final prism = part.prism;
    final m = projection.multiplied(part.model).storage;

    // A face that reaches the eye plane has no sensible projection.
    var tooClose = false;
    Offset project(Offset p, double z) {
      final w = m[3] * p.dx + m[7] * p.dy + m[11] * z + m[15];
      if (w < 0.1) {
        tooClose = true;
        return Offset.zero;
      }
      return Offset(
        (m[0] * p.dx + m[4] * p.dy + m[8] * z + m[12]) / w,
        (m[1] * p.dx + m[5] * p.dy + m[9] * z + m[13]) / w,
      );
    }

    final outline = prism.outline;
    final n = outline.length;
    final front = [for (final p in outline) project(p, prism.z1)];
    final back = [for (final p in outline) project(p, prism.z0)];
    if (tooClose) return;

    var box = Rect.fromPoints(front.first, back.first);
    for (var i = 1; i < n; i++) {
      box = box.expandToInclude(Rect.fromPoints(front[i], back[i]));
    }
    if (!box.overlaps(bounds)) return;

    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final quad = [back[i], back[j], front[j], front[i]];
      final edge = outline[j] - outline[i];
      final length = edge.distance;
      if (length == 0 || _area(quad) <= 0) continue;
      mesh.face(
        quad,
        _shade(prism.color, part, edge.dy / length, -edge.dx / length, 0),
      );
    }

    if (_area(front) > 0) {
      mesh.face(front, _shade(prism.color, part, 0, 0, 1));
      final slot = atlas._slots[prism];
      // Lettering on a nearly faded part is invisible work.
      if (slot != null && part.fade < 0.8) {
        mesh.decal(slot, (p) => project(p, prism.z1), 1 - part.fade);
      }
    } else if (_area(back) < 0) {
      mesh.face(
        back.reversed.toList(),
        _shade(prism.color, part, 0, 0, -1),
      );
    }
  }

  /// Lit from the upper left, in front.
  Color _shade(Color base, Placed part, double nx, double ny, double nz) {
    final m = part.model.storage;
    final x = m[0] * nx + m[4] * ny + m[8] * nz;
    final y = m[1] * nx + m[5] * ny + m[9] * nz;
    final z = m[2] * nx + m[6] * ny + m[10] * nz;
    final length = math.sqrt(x * x + y * y + z * z);
    final light =
        length == 0 ? 0.0 : (x * -0.38 + y * -0.62 + z * 0.69) / length;
    final lit = light < 0.62
        ? Color.lerp(
            base,
            const Color(0xFF07090C),
            ((0.62 - light) * 0.42).clamp(0.0, 0.62),
          )!
        : Color.lerp(
            base,
            Colors.white,
            ((light - 0.62) * 0.5).clamp(0.0, 0.2),
          )!;
    return part.fade <= 0
        ? lit
        : Color.lerp(lit, backdrop, part.fade.clamp(0.0, 1.0))!;
  }

  static double _area(List<Offset> p) {
    var sum = 0.0;
    for (var i = 0; i < p.length; i++) {
      final a = p[i];
      final b = p[(i + 1) % p.length];
      sum += a.dx * b.dy - b.dx * a.dy;
    }
    return sum;
  }
}

/// Where one decal sits: [face] in prism units, [at] in atlas pixels.
typedef _Slot = ({Rect face, Offset at});

/// Every decal in a scene, printed once onto one sheet.
class Atlas {
  static const double _pixelsPerUnit = 240;
  static const double _width = 2048;
  static const double _gap = 8;

  final Map<Prism, _Slot> _slots;
  final ui.ImageShader shader;

  Atlas._(this._slots, this.shader);

  factory Atlas(Iterable<Prism> prisms) {
    // The first few pixels are plain white; undecorated faces sample those.
    final slots = Map<Prism, _Slot>.identity();
    var x = _gap * 4;
    var y = 0.0;
    var shelf = _gap * 4;
    for (final prism in prisms) {
      if (prism.decal == null) continue;
      var face = Rect.fromPoints(prism.outline.first, prism.outline.first);
      for (final p in prism.outline) {
        face = face.expandToInclude(Rect.fromPoints(p, p));
      }
      final w = face.width * _pixelsPerUnit;
      final h = face.height * _pixelsPerUnit;
      if (x + w > _width) {
        x = 0;
        y += shelf;
        shelf = 0;
      }
      slots[prism] = (face: face, at: Offset(x, y));
      x += w + _gap;
      shelf = math.max(shelf, h + _gap);
    }

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawRect(
        const Rect.fromLTWH(0, 0, _gap * 3, _gap * 3),
        Paint()..color = Colors.white,
      );
    slots.forEach((prism, slot) {
      canvas
        ..save()
        ..translate(slot.at.dx, slot.at.dy)
        ..scale(_pixelsPerUnit)
        ..translate(-slot.face.left, -slot.face.top)
        ..clipPath(Path()..addPolygon(prism.outline, true));
      prism.decal!(canvas);
      canvas.restore();
    });
    final picture = recorder.endRecording();
    final image = picture.toImageSync(_width.toInt(), (y + shelf).ceil());
    picture.dispose();
    return Atlas._(
      slots,
      ui.ImageShader(
        image,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// Collects triangles back to front and draws them in small batches.
///
/// The batches must stay small in case this ever ships on skwasm again: it
/// copies vertex data through a 64 KB stack with no overflow check, so one
/// large `drawVertices` silently corrupts the engine's memory.
class _Mesh {
  /// Around 26 bytes a vertex with its indices, so about 10 KB a batch.
  static const int _batch = 300;

  final Canvas canvas;
  final ui.Shader shader;

  _Mesh(this.canvas, this.shader);

  static const double _white = Atlas._gap * 1.5;

  /// Width of the transparent rim that stands in for antialiasing.
  static const double _rim = 0.9;

  final _positions = <double>[];
  final _uv = <double>[];
  final _colors = <int>[];
  final _indices = <int>[];

  int _vertex(double x, double y, double u, double v, int color) {
    _positions
      ..add(x)
      ..add(y);
    _uv
      ..add(u)
      ..add(v);
    _colors.add(color);
    return _colors.length - 1;
  }

  /// A convex face, clockwise on screen.
  void face(List<Offset> points, Color color) {
    _makeRoom();
    final solid = color.toARGB32();
    final clear = color.withValues(alpha: 0).toARGB32();
    final n = points.length;
    final first = _colors.length;
    for (final p in points) {
      _vertex(p.dx, p.dy, _white, _white, solid);
    }
    for (var i = 1; i < n - 1; i++) {
      _indices
        ..add(first)
        ..add(first + i)
        ..add(first + i + 1);
    }
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final edge = points[j] - points[i];
      final length = edge.distance;
      if (length < 0.01) continue;
      final out = Offset(edge.dy, -edge.dx) * (_rim / length);
      final a = points[i] + out;
      final b = points[j] + out;
      final va = _vertex(a.dx, a.dy, _white, _white, clear);
      final vb = _vertex(b.dx, b.dy, _white, _white, clear);
      _indices
        ..add(first + i)
        ..add(va)
        ..add(vb)
        ..add(first + i)
        ..add(vb)
        ..add(first + j);
    }
  }

  void decal(_Slot slot, Offset Function(Offset) project, double opacity) {
    _makeRoom();
    // Triangles are mapped flat, so the grid has to be fine enough for the
    // perspective across any one cell not to show.
    final face = slot.face;
    final columns = (face.width / 0.35).ceil().clamp(1, 10);
    final rows = (face.height / 0.35).ceil().clamp(1, 8);
    final color = Colors.white.withValues(alpha: opacity).toARGB32();
    final first = _colors.length;
    for (var y = 0; y <= rows; y++) {
      for (var x = 0; x <= columns; x++) {
        final local = Offset(
          face.width * x / columns,
          face.height * y / rows,
        );
        final at = project(face.topLeft + local);
        final uv = slot.at + local * Atlas._pixelsPerUnit;
        _vertex(at.dx, at.dy, uv.dx, uv.dy, color);
      }
    }
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < columns; x++) {
        final i = first + y * (columns + 1) + x;
        final below = i + columns + 1;
        _indices.addAll([i, i + 1, below, i + 1, below + 1, below]);
      }
    }
  }

  /// No single face or decal adds more than a hundred vertices.
  void _makeRoom() {
    if (_colors.length > _batch) flush();
  }

  void flush() {
    if (_indices.isEmpty) return;
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.fromList(_positions),
      textureCoordinates: Float32List.fromList(_uv),
      colors: Int32List.fromList(_colors),
      indices: Uint16List.fromList(_indices),
    );
    canvas.drawVertices(
      vertices,
      BlendMode.modulate,
      Paint()..shader = shader,
    );
    vertices.dispose();
    _positions.clear();
    _uv.clear();
    _colors.clear();
    _indices.clear();
  }
}

/// Lettering for decals. [size] is in world units; the text is laid out at a
/// sane pixel size and scaled down.
class DecalText {
  const DecalText._();

  static const double _layoutSize = 40;

  static void paint(
    Canvas canvas,
    String text,
    Offset center,
    double size,
    Color color, {
    String? family,
    double? maxWidth,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          fontSize: _layoutSize,
          height: 1,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    var scale = size / _layoutSize;
    if (maxWidth != null && painter.width * scale > maxWidth) {
      scale = maxWidth / painter.width;
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
    painter.dispose();
  }
}

/// Eased 0..1 progress of [value] through [from]..[to].
double span(
  double value,
  double from,
  double to, [
  Curve curve = Curves.easeInOutCubic,
]) =>
    curve.transform(((value - from) / (to - from)).clamp(0.0, 1.0));

/// Stable pseudo-random in -1..1, so debris flies the same way every time and
/// scrolling back up puts each part exactly where it came from.
double noise(int seed) {
  final v = math.sin(seed * 127.1 + 311.7) * 43758.5453;
  return (v - v.floorToDouble()) * 2 - 1;
}

double mix(double a, double b, double t) => ui.lerpDouble(a, b, t)!;
