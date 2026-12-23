import 'package:flutter/material.dart';

import '../../core/design/scroll_fx.dart';
import '../../core/design/tokens.dart';
import '../../core/design/ui.dart';
import '../../core/profile.dart';
import 'sections/contact_section.dart';
import 'sections/experience_section.dart';
import 'sections/hero_section.dart';
import 'sections/os_teaser_section.dart';
import 'sections/projects_section.dart';
import 'sections/skills_section.dart';
import 'widgets/landing_nav.dart';
import 'widgets/particle_field.dart';

/// The default surface. A recruiter reaches real content immediately instead
/// of sitting through a BIOS animation and a login screen first.
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final _scrollController = ScrollController();

  /// Cursor position normalised to the viewport, fed to the particle field.
  final _pointer = ValueNotifier<Offset?>(null);

  final _workKey = GlobalKey();
  final _skillsKey = GlobalKey();
  final _contactKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    _pointer.dispose();
    super.dispose();
  }

  void _scrollTo(GlobalKey key) {
    final context = key.currentContext;
    if (context == null) return;

    Scrollable.ensureVisible(
      context,
      duration: AppMotion.slow,
      curve: AppMotion.emphasized,
      alignment: 0.05,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: MouseRegion(
        opaque: false,
        onHover: (event) {
          if (size.isEmpty) return;
          _pointer.value = Offset(
            event.position.dx / size.width,
            event.position.dy / size.height,
          );
        },
        onExit: (_) => _pointer.value = null,
        child: Stack(
          children: [
            const Positioned.fill(
              child: Align(
                alignment: Alignment.topCenter,
                child: MeshBackdrop(),
              ),
            ),
            // Interactive particle network, fixed behind the content. Reacts to
            // the cursor and detonates outward as the visitor scrolls.
            Positioned.fill(child: ParticleField(pointer: _pointer)),
            Positioned.fill(
              child: ScrollStage(
                controller: _scrollController,
                child: SelectionArea(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: Column(
                      children: [
                        const SizedBox(height: 76),
                        const HeroSection(),
                        const _TechStrip(),
                        const ExperienceSection(),
                        ProjectsSection(key: _workKey),
                        SkillsSection(key: _skillsKey),
                        const OsTeaserSection(),
                        ContactSection(key: _contactKey),
                        const _Footer(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LandingNav(
                onWork: () => _scrollTo(_workKey),
                onSkills: () => _scrollTo(_skillsKey),
                onContact: () => _scrollTo(_contactKey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A slow marquee of the core stack, directly under the hero.
class _TechStrip extends StatelessWidget {
  const _TechStrip();

  static const _tech = [
    'Flutter',
    'Dart',
    'TypeScript',
    'Node.js',
    'PostgreSQL',
    'Redis',
    'Serverpod',
    'Laravel',
    'React',
    'Astro',
    'Docker',
    'LangChain',
    'RAG / Agents',
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: SizedBox(
        height: 64,
        child: Marquee(
          children: [
            for (final tech in _tech)
              Text(
                tech,
                style: AppText.h3.copyWith(
                  color: AppColors.textTertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: ContentShell(
        verticalPadding: AppSpacing.xl,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '© ${DateTime.now().year} ${Profile.name}',
              style: AppText.bodySm.copyWith(color: AppColors.textTertiary),
            ),
            Text(
              'Built with Flutter — source on GitHub',
              style: AppText.bodySm.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
