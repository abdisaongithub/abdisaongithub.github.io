import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/ui.dart';
import '../../../core/profile.dart';
import '../../projects/project.dart';
import 'copy_email_row.dart';

/// The CV app.
///
/// The employment history below is still placeholder — swap `kExperience` for
/// real roles when you have them.
class ExperienceApp extends StatelessWidget {
  const ExperienceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Header(),
            const SizedBox(height: AppSpacing.lg),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.lg),
            Text('EXPERIENCE', style: AppText.eyebrow),
            const SizedBox(height: AppSpacing.md),
            for (final role in kExperience) _TimelineItem(role: role),
            const SizedBox(height: AppSpacing.md),
            Text('SKILLS', style: AppText.eyebrow),
            const SizedBox(height: AppSpacing.md),
            for (final group in kSkills.entries) ...[
              Text(
                group.key,
                style: AppText.bodySm.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final skill in group.value) AppChip(label: skill),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: AppRadius.allMd,
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.accentBright,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(Profile.name, style: AppText.h2),
                  const SizedBox(height: 2),
                  Text(
                    '${Profile.tagline} · ${Profile.location}',
                    style: AppText.bodySm,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            AppButton(
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              dense: true,
              onPressed: () => launchUrl(
                Uri(
                  scheme: 'mailto',
                  path: Profile.email,
                  query: 'subject=Role opportunity',
                ),
              ),
            ),
            const CopyEmailRow(),
            AppButton(
              label: 'GitHub',
              icon: Icons.code_rounded,
              variant: AppButtonVariant.secondary,
              dense: true,
              onPressed: () => launchUrl(
                Uri.parse(Profile.githubUrl),
                webOnlyWindowName: '_blank',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final Role role;

  const _TimelineItem({required this.role});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(role.title, style: AppText.h3),
                const SizedBox(height: 2),
                Text(
                  [
                    role.company,
                    if (role.location.isNotEmpty) role.location,
                    role.period,
                  ].join(' · '),
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textTertiary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(role.description, style: AppText.bodySm),
                if (role.stack.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm + 2),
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
        ],
      ),
    );
  }
}

@immutable
class Role {
  final String period;
  final String title;
  final String company;
  final String location;
  final String description;
  final List<String> stack;

  const Role({
    required this.period,
    required this.title,
    required this.company,
    required this.description,
    this.location = '',
    this.stack = const [],
  });
}

/// Real employment history. The single source of truth for both the OS "CV" app
/// and the landing-page experience timeline.
const List<Role> kExperience = [
  Role(
    period: 'Sept 2024 — Present',
    title: 'Senior Backend & Mobile Engineer',
    company: 'Addition+',
    location: 'Minneapolis / Remote',
    description:
        'Built a secure tax-services module with AI-assisted assessments and '
        'strict data-privacy compliance, and the domain-driven TypeScript REST '
        'API behind it (PostgreSQL, Redis/BullMQ job queues). Shipped a '
        'real-time logistics platform — customer, driver and supplier apps with '
        'live location tracking, chat and e-commerce — plus the company site on '
        'Astro and a Telegram mini-app.',
    stack: [
      'TypeScript',
      'DDD',
      'PostgreSQL',
      'Redis',
      'Flutter',
      'Socket.io',
      'Astro',
      'Docker',
    ],
  ),
  Role(
    period: 'Oct 2022 — Jun 2024',
    title: 'Full-Stack Developer',
    company: 'Milto Technologies',
    location: 'Addis Ababa',
    description:
        'Engineered a fault-tolerant EUEE exam-prep app (Laravel + Flutter) '
        'serving thousands of concurrent students, and a custom asset-valuation '
        'desktop app automating financial reporting for the Ethiopian Roads '
        'Authority. Also delivered an RFID business-card platform, an '
        'e-commerce backend and app, and an open-source Google Maps scraper.',
    stack: [
      'Laravel',
      'PHP',
      'MySQL',
      'Flutter',
      'React',
      'Express',
      'Firebase',
    ],
  ),
  Role(
    period: 'Dec 2021 — Mar 2023',
    title: 'Academic & Research Assistant',
    company: 'Adama Science & Technology University',
    location: 'Adama',
    description:
        'Built a clinic management system in Laravel to streamline patient '
        'records, an on-device OCR document scanner with Flutter and Firebase '
        'ML Kit, and the website + CMS for the ASTU STEM Center '
        '(Express, React, MySQL).',
    stack: ['Laravel', 'Flutter', 'Firebase ML Kit', 'React', 'MySQL'],
  ),
];
