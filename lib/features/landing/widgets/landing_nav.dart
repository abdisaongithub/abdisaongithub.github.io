import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design/tokens.dart';
import '../../../core/profile.dart';
import '../../command/command_palette.dart';
import '../../guide/guide_cubit.dart';
import '../../guide/guide_pulse.dart';
import '../../os_mode/cubit/os_mode_cubit.dart';
import 'sheet_ui.dart';

/// Sheet colour and the ink that reads on it.
typedef Tone = ({Color sheet, Color ink});

/// Takes on the colour of whichever section is beneath it, so it reads as
/// part of the page rather than a bar laid over it.
class LandingNav extends StatelessWidget {
  static const double height = 64;

  final ValueNotifier<Tone> tone;
  final VoidCallback onHome;
  final VoidCallback onWork;
  final VoidCallback onExperience;
  final VoidCallback onContact;

  const LandingNav({
    super.key,
    required this.tone,
    required this.onHome,
    required this.onWork,
    required this.onExperience,
    required this.onContact,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 860;

    return ValueListenableBuilder<Tone>(
      valueListenable: tone,
      builder: (context, tone, _) => Container(
        height: height,
        color: tone.sheet,
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.gutter(width)),
        child: Row(
          children: [
            SheetLink(
              label: Profile.name,
              size: 20,
              color: tone.ink,
              onPressed: onHome,
            ),
            const Spacer(),
            if (!compact) ...[
              for (final (label, action) in [
                ('Work', onWork),
                ('Experience', onExperience),
                ('Contact', onContact),
                ('Search', () => CommandPalette.show(context)),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 26),
                  child: SheetLink(
                    label: label,
                    color: tone.ink,
                    onPressed: action,
                  ),
                ),
            ],
            // A quiet ripple until the visitor has been inside once.
            BlocSelector<GuideCubit, GuideState, bool>(
              selector: (state) => !state.osGuideSeen,
              builder: (context, isNew) => GuidePulse(
                active: isNew,
                color: tone.ink,
                radius: 0,
                child: SheetButton(
                  label: 'Enter the OS',
                  color: tone.ink,
                  on: tone.sheet,
                  dense: true,
                  onPressed: () =>
                      context.read<OSModeCubit>().enterDetectedOS(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
