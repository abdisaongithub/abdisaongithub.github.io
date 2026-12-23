import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/ui.dart';
import '../../../core/profile.dart';
import '../solid/solid.dart';

/// Below this the landing page stacks: object above, words beneath.
bool isWide(Size size) => size.width >= 860;

Future<void> openUrl(String url) =>
    launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');

Future<void> writeEmail() => launchUrl(
      Uri(
        scheme: 'mailto',
        path: Profile.email,
        query: 'subject=Role opportunity',
      ),
    );

/// Solid or outlined block. [color] is the ink it is printed in, [on] the
/// colour of the sheet underneath.
class SheetButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color color;
  final Color on;
  final bool filled;
  final bool dense;

  const SheetButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = SheetColors.ink,
    this.on = SheetColors.bone,
    this.filled = true,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Hoverable(
        onTap: onPressed,
        builder: (context, hovered) {
          final solid = filled != hovered;
          final foreground = solid ? on : color;
          return AnimatedContainer(
            duration: AppMotion.fast,
            padding: EdgeInsets.symmetric(
              horizontal: dense ? 14 : 22,
              vertical: dense ? 9 : 15,
            ),
            decoration: BoxDecoration(
              color: solid ? color : color.withValues(alpha: 0),
              border: Border.all(color: color, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: dense ? 16 : 19, color: foreground),
                  SizedBox(width: dense ? 7 : 10),
                ],
                Text(
                  label,
                  style: SheetText.title(dense ? 15 : 18, color: foreground),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A plain text link that underlines on hover.
class SheetLink extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final Color color;
  final double size;

  const SheetLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = SheetColors.ink,
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: Hoverable(
        onTap: onPressed,
        builder: (context, hovered) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            label,
            style: SheetText.title(size, color: color).copyWith(
              decoration:
                  hovered ? TextDecoration.underline : TextDecoration.none,
              decorationColor: color,
              decorationThickness: 2,
            ),
          ),
        ),
      ),
    );
  }
}

/// Poster lettering whose letters are thrown outward, each on its own path,
/// as [progress] runs from [from] to [to].
class BlownText extends StatelessWidget {
  final List<String> lines;
  final TextStyle style;
  final ValueNotifier<double> progress;
  final double from;
  final double to;

  const BlownText({
    super.key,
    required this.lines,
    required this.style,
    required this.progress,
    required this.from,
    required this.to,
  });

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final size = MediaQuery.sizeOf(context);

    return Semantics(
      header: true,
      label: lines.join(' '),
      child: ExcludeSemantics(
        child: ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (context, value, _) {
            final t = span(value, from, to, Curves.easeInQuad);
            if (t >= 1) {
              return Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: _letters(0, size),
              );
            }
            return _letters(still ? 0 : t, size);
          },
        ),
      ),
    );
  }

  Widget _letters(double t, Size size) {
    var seed = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final line in lines)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final letter in line.split(''))
                Transform(
                  alignment: Alignment.center,
                  transform: _throw(t, ++seed, size),
                  child: Text(letter, style: style),
                ),
            ],
          ),
      ],
    );
  }

  /// Tumbles in 3D but projects flat, and drops a letter for the frame in
  /// which it is edge-on: neither shows, and both are costly to rasterise.
  static Matrix4 _throw(double t, int seed, Size size) {
    if (t == 0) return Matrix4.identity();
    final tumble = Matrix4.identity()
      ..rotateX(noise(seed + 9) * t * 4)
      ..rotateY(noise(seed + 13) * t * 4)
      ..rotateZ(noise(seed + 17) * t * 3);
    final m = tumble.storage;
    if ((m[0] * m[5] - m[1] * m[4]).abs() < 0.06) {
      return Matrix4.translationValues(size.width * 4, 0, 0);
    }
    final angle = noise(seed) * math.pi;
    final reach = t * size.longestSide * (0.55 + 0.35 * noise(seed + 5).abs());
    final s = 1 + t;
    return Matrix4(
      m[0] * s, m[1] * s, 0, 0, //
      m[4] * s, m[5] * s, 0, 0,
      0, 0, 1, 0,
      math.cos(angle) * reach, math.sin(angle) * reach, 0, 1,
    );
  }
}
