import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../projects/project.dart';
import 'sections/boot_section.dart';
import 'sections/experience_section.dart';
import 'sections/opening_section.dart';
import 'sections/sign_off_section.dart';
import 'sections/work_section.dart';
import 'solid/solid_view.dart';
import 'widgets/landing_nav.dart';

const Tone _paper = (sheet: SheetColors.paper, ink: SheetColors.ink);
const Tone _night = (sheet: SheetColors.ink, ink: SheetColors.bone);
const Tone _signal = (sheet: SheetColors.signal, ink: SheetColors.ink);

/// Sheets the featured projects are printed on, in turn.
const List<Tone> _panels = [
  (sheet: SheetColors.cobalt, ink: SheetColors.bone),
  _signal,
  (sheet: SheetColors.yellow, ink: SheetColors.ink),
];

/// The default surface: one machine, taken apart by scrolling, followed by
/// the work it stands for, then rebuilt as the way into the OS.
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final _scroll = ScrollController();
  final _pointer = ValueNotifier<Offset>(Offset.zero);
  final _tone = ValueNotifier<Tone>(_paper);

  final _projects = kFeaturedProjects;
  late final _projectKeys = [for (final _ in _projects) GlobalKey()];
  final _moreKey = GlobalKey();
  final _experienceKey = GlobalKey();
  final _bootKey = GlobalKey();
  final _contactKey = GlobalKey();

  /// Every section after the opening, top to bottom, with its colours.
  late final List<(GlobalKey, Tone)> _tones = [
    for (final (i, key) in _projectKeys.indexed)
      (key, _panels[i % _panels.length]),
    (_moreKey, _paper),
    (_experienceKey, _paper),
    (_bootKey, _night),
    (_contactKey, _signal),
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateTone);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pointer.dispose();
    _tone.dispose();
    super.dispose();
  }

  void _updateTone() {
    var tone = _paper;
    for (final (key, candidate) in _tones) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      if (box.localToGlobal(Offset.zero).dy > LandingNav.height / 2) break;
      tone = candidate;
    }
    _tone.value = tone;
  }

  void _goTo(double offset) {
    if (!_scroll.hasClients) return;
    final target = offset.clamp(0.0, _scroll.position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
      return;
    }
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeInOutCubic,
    );
  }

  void _goToKey(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    _goTo(_scroll.offset + box.localToGlobal(Offset.zero).dy);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: SheetColors.paper,
      body: MouseRegion(
        opaque: false,
        onHover: (event) => _pointer.value = Offset(
          event.position.dx / size.width * 2 - 1,
          event.position.dy / size.height * 2 - 1,
        ),
        onExit: (_) => _pointer.value = Offset.zero,
        child: LandingScope(
          scroll: _scroll,
          pointer: _pointer,
          child: Stack(
            children: [
              Positioned.fill(
                child: SelectionArea(
                  child: SingleChildScrollView(
                    controller: _scroll,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OpeningSection(
                          onJump: (screens) => _goTo(screens * size.height),
                        ),
                        for (final (i, project) in _projects.indexed)
                          ProjectPanel(
                            key: _projectKeys[i],
                            project: project,
                            color: _panels[i % _panels.length].sheet,
                            ink: _panels[i % _panels.length].ink,
                            flipped: i.isOdd,
                          ),
                        MoreWorkSection(key: _moreKey),
                        ExperienceSection(key: _experienceKey),
                        BootSection(key: _bootKey),
                        SignOffSection(key: _contactKey),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LandingNav(
                  tone: _tone,
                  onHome: () => _goTo(0),
                  onWork: () => _goToKey(_projectKeys.first),
                  onExperience: () => _goToKey(_experienceKey),
                  onContact: () => _goToKey(_contactKey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
