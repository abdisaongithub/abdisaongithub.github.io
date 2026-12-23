import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/ui.dart';
import '../../../core/profile.dart';
import '../../os_mode/cubit/os_mode_cubit.dart';
import '../solid/machine.dart';
import '../solid/solid.dart';
import '../solid/solid_view.dart';
import '../widgets/sheet_ui.dart';

/// One layer of the machine, in the order it comes off.
typedef StackLayer = ({String name, String copy, Color color});

const List<StackLayer> kStackLayers = [
  (
    name: 'The screen',
    copy: 'What people touch. Interfaces for exam prep, logistics and '
        'e-commerce, on phones, desktops and the web.',
    color: SheetColors.bone,
  ),
  (
    name: 'The app',
    copy: 'Flutter most of the time, React when it fits. Customer, driver and '
        'supplier apps with live location, chat and checkout.',
    color: SheetColors.cobalt,
  ),
  (
    name: 'The API',
    copy: 'Domain-driven TypeScript, Laravel, Serverpod. And when Express '
        'needed a better upload parser, I published one on npm.',
    color: SheetColors.green,
  ),
  (
    name: 'The data',
    copy: 'PostgreSQL and MySQL underneath, with Redis and BullMQ carrying '
        'the queues for tax and logistics work.',
    color: SheetColors.yellow,
  ),
  (
    name: 'The engine room',
    copy: 'Docker, GitHub Actions and tests that run before anything ships. '
        'This site goes out the same way.',
    color: SheetColors.signal,
  ),
];

/// The opening: a pinned sequence, measured in viewport heights.
class OpeningTimeline {
  const OpeningTimeline._();

  static const double heroEnd = 0.7;
  static const double perLayer = 0.75;
  static const double layersEnd = heroEnd + 5 * perLayer;
  static const double regrouped = layersEnd + 0.45;
  static const double end = regrouped + 0.95;

  /// Where to scroll to land squarely on a layer.
  static double layerStop(int index) =>
      heroEnd + index * perLayer + perLayer * 0.35;

  /// The words change halfway through the swap, not after it.
  static int layerAt(double u) =>
      ((u - heroEnd) / perLayer + 0.18).floor().clamp(0, 4);

  /// Holds on each layer, then moves briskly to the next.
  static double focusAt(double u) {
    final t = ((u - heroEnd) / perLayer).clamp(0.0, 4.999);
    final layer = t.floor();
    return math.min(4, layer + span(t - layer, 0.62, 1));
  }

  static MachinePose pose(double u, Offset pointer, double time, double intro) {
    final opening = span(u, 0.05, heroEnd);
    final regroup = span(u, layersEnd, regrouped);
    final engaged = opening * (1 - regroup);
    final sway = math.sin(time * 0.7) * 0.05;
    return MachinePose(
      yaw: mix(-0.52, -0.66, engaged) +
          (pointer.dx * 0.22 + sway) * (1 - engaged * 0.6) +
          regroup * 0.52,
      pitch: mix(-0.3, -0.42, engaged) - pointer.dy * 0.12,
      open: engaged,
      focus: focusAt(u),
      follow: engaged,
      blast: math.max(
        Curves.easeInCubic.transform(intro),
        0.72 * span(u, regrouped, end + 0.35, Curves.easeOutCubic),
      ),
    );
  }
}

class OpeningSection extends StatelessWidget {
  final void Function(double screens) onJump;

  const OpeningSection({super.key, required this.onJump});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return ColoredBox(
      color: SheetColors.paper,
      child: Pinned(
        screens: OpeningTimeline.end,
        viewport: size.height,
        builder: (context, progress) => Stack(
          fit: StackFit.expand,
          children: [
            SolidView(
              target: () => progress.value.clamp(0.0, OpeningTimeline.end + 1),
              playIntro: true,
              paint: _paint,
            ),
            _Hero(progress: progress),
            _Layers(progress: progress, onJump: onJump),
            _Ships(progress: progress),
          ],
        ),
      ),
    );
  }

  static void _paint(Canvas canvas, Size size, SolidFrame frame) {
    final wide = isWide(size);
    final u = frame.value;
    final toCentre = span(
      u,
      OpeningTimeline.layersEnd,
      OpeningTimeline.regrouped,
    );
    final engaged = span(u, 0.05, OpeningTimeline.heroEnd) * (1 - toCentre);

    final home = wide
        ? Offset(size.width * 0.73, size.height * 0.53)
        : Offset(size.width * 0.5, size.height * 0.56);
    final working = wide
        ? Offset(size.width * 0.68, size.height * 0.52)
        : Offset(size.width * 0.5, size.height * 0.36);
    final centre = Offset(size.width * 0.5, size.height * 0.5);
    final unit = wide
        ? math.min(size.width * 0.112, size.height * 0.2)
        : math.min(size.width * 0.2, size.height * 0.12);

    Scene(
      origin: Offset.lerp(
        Offset.lerp(home, working, engaged),
        centre,
        toCentre,
      )!,
      unit: unit * mix(1, 1.12, engaged),
      backdrop: SheetColors.paper,
    ).paint(
      canvas,
      Offset.zero & size,
      Machine.atlas,
      Machine.place(
        OpeningTimeline.pose(u, frame.pointer, frame.time, frame.intro),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final ValueNotifier<double> progress;

  const _Hero({required this.progress});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = isWide(size);
    final gutter = AppSpacing.gutter(size.width);
    final lettering = wide
        ? math.min(
            size.width * 0.135,
            // The second bound leaves room for the words on short screens.
            math.min(size.height * 0.225, (size.height - 280) / 2.7),
          )
        : math.min(size.width * 0.235, size.height * 0.125);

    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, wide ? 104 : 88, gutter, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BlownText(
            lines: const ['I build', 'the whole', 'machine.'],
            style: SheetText.poster(lettering),
            progress: progress,
            from: 0.02,
            to: OpeningTimeline.heroEnd,
          ),
          const Spacer(),
          _Leaving(
            progress: progress,
            at: 0.12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Text(
                    '${Profile.name}, senior mobile and backend engineer in '
                    'Addis Ababa. Scroll to take it apart.',
                    style: SheetText.body(
                      size: wide ? 21 : 18,
                      color: SheetColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    const SheetButton(label: 'Email me', onPressed: writeEmail),
                    SheetButton(
                      label: 'Boot the OS',
                      filled: false,
                      onPressed: () =>
                          context.read<OSModeCubit>().enterDetectedOS(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Slides its child out and takes it out of the way once [at] is passed.
class _Leaving extends StatelessWidget {
  final ValueNotifier<double> progress;
  final double at;
  final Widget child;

  const _Leaving({
    required this.progress,
    required this.at,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: progress,
      child: child,
      builder: (context, u, child) {
        final gone = u > at;
        return IgnorePointer(
          ignoring: gone,
          child: AnimatedSlide(
            offset: Offset(0, gone ? 0.4 : 0),
            duration: AppMotion.normal,
            curve: AppMotion.easeOut,
            child: AnimatedOpacity(
              opacity: gone ? 0 : 1,
              duration: AppMotion.normal,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _Layers extends StatelessWidget {
  final ValueNotifier<double> progress;
  final void Function(double screens) onJump;

  const _Layers({required this.progress, required this.onJump});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = isWide(size);
    final gutter = AppSpacing.gutter(size.width);

    return ValueListenableBuilder<double>(
      valueListenable: progress,
      builder: (context, u, _) {
        final active = u > OpeningTimeline.heroEnd * 0.8 &&
            u < OpeningTimeline.layersEnd + 0.05;
        final index = active ? OpeningTimeline.layerAt(u) : -1;

        return Align(
          alignment: wide ? Alignment.centerLeft : Alignment.bottomLeft,
          child: Padding(
            padding: EdgeInsets.fromLTRB(gutter, 0, gutter, wide ? 0 : 36),
            child: SizedBox(
              width: wide ? size.width * 0.33 : double.infinity,
              child: AnimatedSwitcher(
                duration: AppMotion.normal,
                switchInCurve: AppMotion.easeOut,
                layoutBuilder: (current, previous) => Stack(
                  alignment: wide ? Alignment.centerLeft : Alignment.bottomLeft,
                  children: [...previous, if (current != null) current],
                ),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.12),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: index < 0
                    ? const SizedBox.shrink()
                    : _LayerCopy(
                        key: ValueKey(index),
                        index: index,
                        wide: wide,
                        onJump: onJump,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LayerCopy extends StatelessWidget {
  final int index;
  final bool wide;
  final void Function(double screens) onJump;

  const _LayerCopy({
    super.key,
    required this.index,
    required this.wide,
    required this.onJump,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final layer = kStackLayers[index];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          layer.name,
          style: SheetText.poster(wide ? width * 0.066 : 52),
        ),
        const SizedBox(height: 18),
        Text(layer.copy, style: SheetText.body(size: wide ? 21 : 18)),
        const SizedBox(height: 26),
        // The stack in miniature: which layer this is, and a way to any other.
        Row(
          children: [
            for (final (i, other) in kStackLayers.indexed)
              Semantics(
                button: true,
                label: other.name,
                child: Hoverable(
                  onTap: () => onJump(OpeningTimeline.layerStop(i)),
                  builder: (context, hovered) => Padding(
                    padding: const EdgeInsets.only(
                      right: 6,
                      top: 10,
                      bottom: 10,
                    ),
                    child: Container(
                      width: i == index ? 60 : 26,
                      height: 14,
                      decoration: BoxDecoration(
                        color: i == index || hovered
                            ? other.color
                            : SheetColors.paper,
                        border: Border.all(color: SheetColors.ink, width: 2),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// What is left standing after the machine goes up.
class _Ships extends StatelessWidget {
  final ValueNotifier<double> progress;

  const _Ships({required this.progress});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return IgnorePointer(
      child: ValueListenableBuilder<double>(
        valueListenable: progress,
        builder: (context, u, _) {
          final t = span(
            u,
            OpeningTimeline.regrouped + 0.2,
            OpeningTimeline.regrouped + 0.65,
            Curves.easeOutCubic,
          );
          if (t == 0) return const SizedBox.shrink();
          return Center(
            child: Transform.scale(
              scale: mix(0.2, 1, t),
              child: Text(
                'Then I ship it.',
                textAlign: TextAlign.center,
                style: SheetText.poster(
                  math.min(size.width * 0.155, size.height * 0.34),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
