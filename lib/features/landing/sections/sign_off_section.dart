import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/tokens.dart';
import '../../../core/profile.dart';
import '../widgets/sheet_ui.dart';

/// Contact. The email address is the headline because it is the point.
class SignOffSection extends StatefulWidget {
  const SignOffSection({super.key});

  @override
  State<SignOffSection> createState() => _SignOffSectionState();
}

class _SignOffSectionState extends State<SignOffSection> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(const ClipboardData(text: Profile.email));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final gutter = AppSpacing.gutter(size.width);

    return Container(
      color: SheetColors.signal,
      constraints: BoxConstraints(minHeight: size.height * 0.8),
      padding: EdgeInsets.fromLTRB(gutter, 100, gutter, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Text(
                  'I am open to full-time roles and contract work. Write to me '
                  'and I will write back.',
                  style: SheetText.body(size: 23, color: SheetColors.ink),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  child: Text(Profile.email, style: SheetText.poster(120)),
                ),
              ),
              const SizedBox(height: 32),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  const SheetButton(
                    label: 'Email me',
                    on: SheetColors.signal,
                    onPressed: writeEmail,
                  ),
                  SheetButton(
                    label: _copied ? 'Copied' : 'Copy address',
                    on: SheetColors.signal,
                    filled: false,
                    onPressed: _copy,
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 72),
            child: Wrap(
              spacing: 32,
              children: [
                SheetLink(
                  label: 'GitHub',
                  onPressed: () => openUrl(Profile.githubUrl),
                ),
                SheetLink(
                  label: 'LinkedIn',
                  onPressed: () => openUrl(Profile.linkedinUrl),
                ),
                SheetLink(
                  label: Profile.phoneDisplay,
                  onPressed: () =>
                      launchUrl(Uri(scheme: 'tel', path: Profile.phone)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
