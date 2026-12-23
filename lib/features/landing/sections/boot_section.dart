import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design/tokens.dart';
import '../../os_mode/cubit/os_mode_cubit.dart';
import '../../os_mode/os_mode.dart';
import '../solid/machine.dart';
import '../solid/solid.dart';
import '../solid/solid_view.dart';
import '../widgets/sheet_ui.dart';

/// The pay-off: the parts that blew apart at the top come back together, and
/// the finished machine is the way into the OS.
class BootSection extends StatelessWidget {
  static const double _screens = 0.9;

  const BootSection({super.key});

  static void _paint(Canvas canvas, Size size, SolidFrame frame) {
    final wide = isWide(size);
    final v = frame.value;
    final built = span(v, -0.75, 0.42, Curves.easeInOutQuad);
    Scene(
      origin: wide
          ? Offset(size.width * 0.7, size.height * 0.52)
          : Offset(size.width * 0.5, size.height * 0.31),
      unit: wide
          ? math.min(size.width * 0.125, size.height * 0.215)
          : math.min(size.width * 0.205, size.height * 0.13),
      backdrop: SheetColors.ink,
    ).paint(
      canvas,
      Offset.zero & size,
      Machine.atlas,
      Machine.place(
        MachinePose(
          yaw: mix(-1.0, -0.3, built) +
              frame.pointer.dx * 0.25 +
              math.sin(frame.time * 0.7) * 0.04,
          pitch: -0.2 - frame.pointer.dy * 0.12,
          open: span(v, 0.0, 0.6) < 1 ? 1 - span(v, -0.1, 0.6) : 0,
          blast: 1 - built,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = isWide(size);
    final gutter = AppSpacing.gutter(size.width);

    return ColoredBox(
      color: SheetColors.ink,
      child: Pinned(
        screens: _screens,
        viewport: size.height,
        builder: (context, progress) => Stack(
          fit: StackFit.expand,
          children: [
            SolidView(target: () => progress.value, paint: _paint),
            Align(
              alignment: wide ? Alignment.centerLeft : Alignment.bottomLeft,
              child: Padding(
                padding: EdgeInsets.fromLTRB(gutter, 72, gutter, 36),
                child: SizedBox(
                  width: wide ? size.width * 0.38 : double.infinity,
                  // Waits until the debris has cleared the text's half.
                  child: ValueListenableBuilder<double>(
                    valueListenable: progress,
                    child: const _Words(),
                    builder: (context, v, child) {
                      final ready =
                          v > 0.22 || MediaQuery.disableAnimationsOf(context);
                      return IgnorePointer(
                        ignoring: !ready,
                        child: AnimatedSlide(
                          offset: Offset(0, ready ? 0 : 0.15),
                          duration: AppMotion.slow,
                          curve: AppMotion.emphasized,
                          child: AnimatedOpacity(
                            opacity: ready ? 1 : 0,
                            duration: AppMotion.normal,
                            child: child,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = isWide(size);

    return BlocBuilder<OSModeCubit, OSModeState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Now turn\nit on.',
            style: SheetText.poster(
              wide ? math.min(size.width * 0.092, size.height * 0.17) : 58,
              color: SheetColors.bone,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'This site is also an operating system, with windows you can drag, '
            'a filesystem and a working terminal. Pick a shell.',
            style: SheetText.body(
              size: wide ? 21 : 18,
              color: SheetColors.boneSoft,
            ),
          ),
          const SizedBox(height: 24),
          SheetButton(
            label: 'Boot ${state.detected.label}',
            icon: Icons.power_settings_new_rounded,
            color: SheetColors.signal,
            on: SheetColors.ink,
            onPressed: () => context.read<OSModeCubit>().enterDetectedOS(),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 22,
            children: [
              for (final mode in OSMode.values)
                if (mode != state.detected)
                  SheetLink(
                    label: mode.shortLabel,
                    color: SheetColors.bone,
                    onPressed: () => context.read<OSModeCubit>().enterOS(mode),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
