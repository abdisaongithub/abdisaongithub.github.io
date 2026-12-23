import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../apps/widgets/experience_app.dart' show Role, kExperience;
import '../widgets/sheet_ui.dart';

/// Employment history, set like a table: when, where, what.
class ExperienceSection extends StatelessWidget {
  const ExperienceSection({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final gutter = AppSpacing.gutter(size.width);

    return ColoredBox(
      color: SheetColors.paper,
      child: Padding(
        padding: EdgeInsets.fromLTRB(gutter, 80, gutter, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Where I did it',
              style: SheetText.poster((size.width * 0.11).clamp(56.0, 170.0)),
            ),
            SizedBox(height: isWide(size) ? 64 : 36),
            for (final role in kExperience)
              _RoleRow(role: role, wide: isWide(size)),
          ],
        ),
      ),
    );
  }
}

class _RoleRow extends StatelessWidget {
  final Role role;
  final bool wide;

  const _RoleRow({required this.role, required this.wide});

  @override
  Widget build(BuildContext context) {
    final when = Text(
      '${role.period}\n${role.location}',
      style: SheetText.body(size: 18),
    );
    final what = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(role.company, style: SheetText.title(wide ? 40 : 32)),
        const SizedBox(height: 4),
        Text(role.title, style: SheetText.title(21, color: SheetColors.cobalt)),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Text(role.description, style: SheetText.body()),
        ),
        const SizedBox(height: 12),
        Text(role.stack.join(', '), style: SheetText.title(17)),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 34),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: SheetColors.rule, width: 2)),
      ),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: when),
                Expanded(flex: 9, child: what),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [when, const SizedBox(height: 14), what],
            ),
    );
  }
}
