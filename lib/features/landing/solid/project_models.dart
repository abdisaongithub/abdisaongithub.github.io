import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import 'solid.dart';

/// One small object per featured project. Each comes apart in a way that says
/// what the project does. [open] runs 0..1.
typedef ProjectModel = List<Placed> Function(double open, Matrix4 view);

final Map<String, ProjectModel> kProjectModels = {
  'serverpod-sentinel': _sentinel,
  'express-multipart-parser': _multipart,
  'icon-generator': _icons,
};

/// The printed sheet all three share.
final Atlas projectAtlas = Atlas([..._racks, ..._slicePrisms, _tray, ..._keys]);

List<Placed> _pose(
  List<(Prism, double, double, double, double)> parts,
  Matrix4 view, {
  bool stacked = false,
}) =>
    [
      for (final (i, (prism, x, y, z, turn)) in parts.indexed)
        Placed(
          prism,
          view.multiplied(
            Matrix4.identity()
              ..translateByDouble(x, y, z, 1)
              ..rotateY(turn),
          ),
          order: stacked && i > 0 ? 1 : 0,
        ),
    ];

// The prisms are built once: each carries a printed texture.

const _anomaly = 3;

final List<Prism> _racks = [
  for (var i = 0; i < 6; i++)
    Prism.box(
      Offset.zero,
      3.0,
      0.42,
      -0.9,
      0.9,
      i == _anomaly ? SheetColors.signal : SheetColors.bone,
      radius: 0.06,
      decal: (canvas) {
        final bad = i == _anomaly;
        final paint = Paint();
        for (var k = 0; k < 9; k++) {
          canvas.drawRect(
            Rect.fromLTWH(-1.35 + k * 0.14, -0.1, 0.07, 0.2),
            paint..color = SheetColors.ink,
          );
        }
        DecalText.paint(
          canvas,
          bad ? 'anomaly' : 'node ${i + 1}',
          const Offset(0.45, 0),
          0.2,
          bad ? SheetColors.bone : SheetColors.ink,
          family: SheetText.family,
        );
        canvas.drawCircle(
          const Offset(1.25, 0),
          0.08,
          paint..color = bad ? SheetColors.yellow : SheetColors.green,
        );
      },
    ),
];

/// Racks of servers sliding out for inspection; the bad one is caught.
List<Placed> _sentinel(double open, Matrix4 view) {
  final posed = _pose(
    [
      for (final (i, rack) in _racks.indexed)
        (
          rack,
          0,
          (i - 2.5) * mix(0.46, 0.62, open),
          (i == _anomaly ? 1.7 : 0.45 * noise(i + 4)) * open,
          0,
        ),
    ],
    view,
  );
  // Lower shelves first: seen from above, each hides the one beneath.
  return [
    for (final (i, p) in posed.indexed)
      Placed(p.prism, p.model, order: (5 - i).toDouble()),
  ];
}

const _slices = [
  ('name', 0.62, SheetColors.bone, SheetColors.ink),
  ('--', 0.2, SheetColors.ink, SheetColors.bone),
  ('photo.png', 1.25, SheetColors.cobalt, SheetColors.bone),
  ('--', 0.2, SheetColors.ink, SheetColors.bone),
  ('email', 0.62, SheetColors.bone, SheetColors.ink),
  ('--', 0.2, SheetColors.ink, SheetColors.bone),
  ('cv.pdf', 1.0, SheetColors.yellow, SheetColors.ink),
];

final List<Prism> _slicePrisms = [
  for (final (text, w, color, ink) in _slices)
    Prism.box(
      Offset.zero,
      w,
      text == '--' ? 1.5 : 1.35,
      -0.6,
      0.6,
      color,
      decal: text == '--'
          ? null
          : (canvas) => DecalText.paint(
                canvas,
                text,
                Offset.zero,
                0.3,
                ink,
                family: SheetText.family,
                maxWidth: w * 0.84,
              ),
    ),
];

/// One long request body, cut at its boundaries.
List<Placed> _multipart(double open, Matrix4 view) {
  var x = -_slices.fold(0.0, (sum, s) => sum + s.$2) / 2;
  final parts = <(Prism, double, double, double, double)>[];
  for (final (i, (text, w, _, _)) in _slices.indexed) {
    final center = x + w / 2;
    x += w;
    final boundary = text == '--';
    parts.add(
      (
        _slicePrisms[i],
        center * mix(1, 1.32, open),
        boundary ? 1.15 * open : (i % 4 == 0 ? -0.55 : 0.1) * open,
        boundary ? 0 : 0.3 * noise(i) * open,
        0,
      ),
    );
  }
  return _pose(parts, view);
}

const _glyphs = [
  Icons.favorite,
  Icons.bolt,
  Icons.star,
  Icons.home,
  Icons.search,
  Icons.play_arrow,
  Icons.lock,
  Icons.mail,
  Icons.settings,
  Icons.person,
  Icons.check,
  Icons.close,
];

const _keyColors = [
  SheetColors.bone,
  SheetColors.yellow,
  SheetColors.signal,
  SheetColors.cobalt,
];

final Prism _tray = Prism.box(
  Offset.zero,
  3.7,
  2.9,
  -0.1,
  0.1,
  SheetColors.ink,
  radius: 0.2,
);

final List<Prism> _keys = [
  for (final (i, glyph) in _glyphs.indexed)
    Prism.box(
      Offset.zero,
      0.72,
      0.72,
      0.1,
      0.4,
      _keyColor(i),
      radius: 0.14,
      decal: (canvas) => DecalText.paint(
        canvas,
        String.fromCharCode(glyph.codePoint),
        Offset.zero,
        0.44,
        _keyColor(i) == SheetColors.bone || _keyColor(i) == SheetColors.yellow
            ? SheetColors.ink
            : SheetColors.bone,
        family: glyph.fontFamily,
      ),
    ),
];

Color _keyColor(int i) => _keyColors[(i * 3 + i ~/ 4) % 4];

/// A sheet of glyphs, each popping off as its own key.
List<Placed> _icons(double open, Matrix4 view) => _pose(
      [
        (_tray, 0, 0, 0, 0),
        for (final (i, key) in _keys.indexed)
          (
            key,
            (i % 4 - 1.5) * 0.86 * mix(1, 1.18, open),
            (i ~/ 4 - 1) * 0.86 * mix(1, 1.18, open),
            open * (0.4 + 0.6 * (math.sin(i * 2.4) + 1)),
            noise(i + 30) * 0.5 * open,
          ),
      ],
      view,
      stacked: true,
    );
