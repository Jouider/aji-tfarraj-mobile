import 'package:flutter/material.dart';

import 'package:aji_tfarraj/app/copywriting/casting_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/features/campaigns/presentation/campaign_actions.dart';
import 'package:aji_tfarraj/features/casting/domain/casting_models.dart';

/// The hero tag a call's picture flies under, from its card to the detail.
/// Per picture, because the detail's gallery opens each one full screen too.
String castingImageTag(int castingId, String url) => 'casting-$castingId-$url';

/// The dark stage the casting section is set on — in both themes, like a
/// poster: it has no theme, and white ink on it needs a dark ground.
const castingStage = Color(0xFF0E0B0A);

/// Left-to-right for what an admin typed in French ("500 DH / jour", a date)
/// even inside the Arabic layout — otherwise the bidi algorithm reorders it
/// into "DH / jour 500".
TextDirection textDirectionOf(String text) =>
    RegExp(r'[\u0600-\u06FF]').hasMatch(text)
        ? TextDirection.rtl
        : TextDirection.ltr;

/// Opens a form or a reel where it lives (browser, Instagram, TikTok…) and
/// says so when the phone refuses.
Future<void> openCastingLink(
  BuildContext context,
  String url, {
  required String errorText,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final opened = await openCampaignUrl(url);
  if (!opened) {
    messenger?.showSnackBar(SnackBar(content: Text(errorText)));
  }
}

/// A small label on a picture: dark glass, so it reads on any photo.
class GlassChip extends StatelessWidget {
  const GlassChip({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.foreground = Colors.white,
    this.leading,
  });

  final String label;
  final IconData? icon;

  /// A solid fill instead of glass, for the chips that must shout.
  final Color? color;

  /// The ink: white on glass and on dark fills, dark on the light ones
  /// (gold, green), where white would not read.
  final Color foreground;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final solid = color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: solid ?? Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: solid == null
            ? Border.all(color: Colors.white.withValues(alpha: 0.14))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 5)],
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// How long is left to apply, when it is short enough to matter.
///
/// Null past a week: "plus que 23 jours" is not news, and a chip on every card
/// would drown the ones that are.
Widget? urgencyChip(CastingCall call, CastingCopy copy, {DateTime? now}) {
  final days = call.daysLeft(now ?? DateTime.now());
  if (days == null || days > 7) return null;

  if (days == 0) {
    return GlassChip(
      label: copy.lastDay,
      // A deep red: white on the theme's lighter error red does not read.
      color: const Color(0xFFD92D20),
      leading: const PulsingDot(),
    );
  }
  return GlassChip(
    label: copy.daysLeft(days),
    icon: Icons.schedule_rounded,
    color: days <= 3 ? AppColors.primaryAction : null,
  );
}

/// A white dot that breathes — the one thing on a card that moves, kept for
/// the call that closes tonight.
class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key, this.size = 7});

  final double size;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return FadeTransition(
      opacity: still
          ? const AlwaysStoppedAnimation(1)
          : Tween(begin: 0.35, end: 1.0).animate(_controller),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration:
            const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      ),
    );
  }
}
