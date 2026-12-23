import 'package:flutter/material.dart';

import '../../../core/design/scroll_fx.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/ui.dart';
import '../../apps/widgets/experience_app.dart' show kExperience, Role;

/// The work-history timeline, drawn from the same [kExperience] list the OS "CV"
/// app uses, so the two never drift apart.
class ExperienceSection extends StatelessWidget {
  const ExperienceSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ContentShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            eyebrow: 'Experience',
            title: 'Where I have shipped',
            subtitle:
                'Production systems across fintech, logistics and education — '
                'backend, mobile and everything between.',
          ),
          const SizedBox(height: AppSpacing.xl),
          for (final (index, role) in kExperience.indexed)
            ScrollReveal(
              index: index,
              child: _TimelineRow(
                role: role,
                isLast: index == kExperience.length - 1,
              ),
            ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final Role role;
  final bool isLast;

  const _TimelineRow({required this.role, required this.isLast});

  @override
  Widget build(BuildContext context) {
    // The Stack sizes to the Row (its non-positioned child); the connecting
    // line is a Positioned element that spans the row's full height. This avoids
    // IntrinsicHeight, which mis-measures a Column that contains a Wrap and let
    // the next role overlap this one's tech chips.
    return Stack(
      children: [
        if (!isLast)
          const Positioned(
            left: 6,
            top: 16,
            bottom: 0,
            width: 2,
            child: ColoredBox(color: AppColors.border),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.5),
                    blurRadius: 12,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(role.period.toUpperCase(), style: AppText.eyebrow),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      children: [
                        Text(role.title, style: AppText.h2),
                        Text(
                          '· ${role.company}'
                          '${role.location.isEmpty ? '' : ' · ${role.location}'}',
                          style: AppText.h3.copyWith(
                            color: AppColors.accentBright,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Text(role.description, style: AppText.body),
                    ),
                    if (role.stack.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final tech in role.stack) AppChip(label: tech),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
