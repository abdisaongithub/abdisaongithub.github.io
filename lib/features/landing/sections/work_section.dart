import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/ui.dart';
import '../../projects/project.dart';
import '../solid/project_models.dart';
import '../solid/solid.dart';
import '../solid/solid_view.dart';
import '../widgets/sheet_ui.dart';

/// A featured project, full bleed, with its own object that opens as it
/// scrolls through the viewport.
class ProjectPanel extends StatefulWidget {
  final Project project;
  final Color color;
  final Color ink;

  /// Object on the left, words on the right.
  final bool flipped;

  const ProjectPanel({
    super.key,
    required this.project,
    required this.color,
    required this.ink,
    this.flipped = false,
  });

  @override
  State<ProjectPanel> createState() => _ProjectPanelState();
}

class _ProjectPanelState extends State<ProjectPanel> {
  double _open() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return 0;
    final view = MediaQuery.sizeOf(context).height;
    final centre = box.localToGlobal(Offset.zero).dy + box.size.height / 2;
    // Closed as it enters, fully open once centred.
    return span(1 - centre / view, 0.05, 0.5);
  }

  void _paint(Canvas canvas, Size size, SolidFrame frame) {
    final model = kProjectModels[widget.project.id];
    if (model == null) return;
    final side = widget.flipped ? 1 : -1;
    final view = Matrix4.identity()
      ..rotateX(-0.42 - frame.pointer.dy * 0.15)
      ..rotateY(
        side * mix(0.95, 0.5, frame.value) +
            frame.pointer.dx * 0.25 +
            math.sin(frame.time * 0.6) * 0.04,
      );
    Scene(
      origin: size.center(Offset.zero),
      unit: math.min(size.width / 5.6, size.height / 5),
      backdrop: widget.color,
      eye: 13,
    ).paint(canvas, Offset.zero & size, projectAtlas, model(frame.value, view));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = isWide(size);
    final gutter = AppSpacing.gutter(size.width);

    final object = SizedBox(
      height: wide ? math.max(560, size.height * 0.92) : size.width * 0.9,
      child: SolidView(target: _open, paint: _paint),
    );
    final words = Padding(
      padding: EdgeInsets.fromLTRB(
        wide && widget.flipped ? 0 : gutter,
        wide ? 72 : 0,
        wide && !widget.flipped ? 0 : gutter,
        72,
      ),
      child:
          _Words(project: widget.project, color: widget.color, ink: widget.ink),
    );

    return ColoredBox(
      color: widget.color,
      child: wide
          ? Row(
              children: widget.flipped
                  ? [
                      Expanded(flex: 11, child: object),
                      Expanded(flex: 10, child: words),
                    ]
                  : [
                      Expanded(flex: 10, child: words),
                      Expanded(flex: 11, child: object),
                    ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [object, words],
            ),
    );
  }
}

class _Words extends StatelessWidget {
  final Project project;
  final Color color;
  final Color ink;

  const _Words({required this.project, required this.color, required this.ink});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          // Lets long package names break where a reader would.
          project.title.replaceAll('-', '-\u200B').replaceAll('_', '_\u200B'),
          style: SheetText.poster(
            (width * 0.066).clamp(48.0, 104.0),
            color: ink,
          ),
        ),
        const SizedBox(height: 22),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Text(
            project.description,
            style: SheetText.body(size: 20, color: ink),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          project.tech.join(', '),
          style: SheetText.title(18, color: ink),
        ),
        const SizedBox(height: 26),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (i, link) in project.links.indexed)
              SheetButton(
                label: link.displayLabel,
                icon: link.kind.icon,
                color: ink,
                on: color,
                filled: i == 0,
                onPressed: () => openUrl(link.url),
              ),
          ],
        ),
      ],
    );
  }
}

/// Everything that is not featured, as an index.
class MoreWorkSection extends StatelessWidget {
  const MoreWorkSection({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = AppSpacing.gutter(width);
    final wide = width >= 860;

    return ColoredBox(
      color: SheetColors.paper,
      child: Padding(
        padding: const EdgeInsets.only(top: 88, bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 32),
              child: Text('Also on the bench', style: SheetText.title(34)),
            ),
            for (final project in kProjects.where((p) => !p.featured))
              Semantics(
                link: true,
                child: Hoverable(
                  onTap: () => openUrl(project.links.first.url),
                  builder: (context, hovered) {
                    final ink = hovered ? SheetColors.bone : SheetColors.ink;
                    final title = Text(
                      project.title,
                      style: SheetText.poster(
                        wide ? width * 0.046 : 42,
                        color: ink,
                      ),
                    );
                    final summary = Text(
                      project.summary,
                      style: SheetText.body(
                        color: hovered ? SheetColors.bone : SheetColors.inkSoft,
                      ),
                    );
                    return AnimatedContainer(
                      duration: AppMotion.fast,
                      padding: EdgeInsets.symmetric(
                        horizontal: gutter,
                        vertical: 26,
                      ),
                      decoration: BoxDecoration(
                        color: hovered ? SheetColors.ink : SheetColors.paper,
                        border: const Border(
                          top: BorderSide(color: SheetColors.ink, width: 2),
                        ),
                      ),
                      child: wide
                          ? Row(
                              children: [
                                Expanded(flex: 6, child: title),
                                Expanded(flex: 5, child: summary),
                                const SizedBox(width: 24),
                                Icon(
                                  Icons.arrow_outward_rounded,
                                  color: ink,
                                  size: 30,
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                title,
                                const SizedBox(height: 10),
                                summary,
                              ],
                            ),
                    );
                  },
                ),
              ),
            Container(height: 2, color: SheetColors.ink),
          ],
        ),
      ),
    );
  }
}
