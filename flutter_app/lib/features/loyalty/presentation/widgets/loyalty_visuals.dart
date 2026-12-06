import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/features/badges/domain/badge.dart';

/// La couleur d'un niveau, posée sur une surface sombre (carte de l'accueil,
/// en-tête de la fidélité) : la sienne, sinon l'or.
Color levelAccent(LevelBadge? badge) =>
    badge?.color ?? AppColors.accentInkOnPhoto;

/// Un nombre gardé d'un seul tenant dans une phrase arabe : sans ça, un
/// solde négatif s'affiche « 140- » (le signe part de l'autre côté).
/// En français la phrase est déjà de gauche à droite : rien à ajouter.
String ltrNumber(String formatted, {required bool rtl}) =>
    rtl ? '\u2066$formatted\u2069' : formatted;

/// La médaille du niveau dans un anneau qui se remplit vers le suivant.
/// Plein au dernier niveau ; une piste vide quand le niveau n'est pas connu.
class LevelRing extends StatelessWidget {
  const LevelRing({
    super.key,
    required this.badge,
    required this.accent,
    this.size = 64,
    this.track,
  });

  final LevelBadge? badge;
  final Color accent;
  final double size;

  /// La piste sous l'anneau ; blanc translucide par défaut (surface sombre).
  final Color? track;

  @override
  Widget build(BuildContext context) {
    final b = badge;
    final progress = b == null ? 0.0 : (b.isMax ? 1.0 : b.progress);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final emoji = b?.emoji;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration:
                still ? Duration.zero : const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => SizedBox.square(
              dimension: size,
              child: CircularProgressIndicator(
                value: v,
                strokeWidth: 4.5,
                strokeCap: StrokeCap.round,
                backgroundColor: track ?? Colors.white.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation(accent),
              ),
            ),
          ),
          Container(
            width: size - 16,
            height: size - 16,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  accent.withValues(alpha: 0.30),
                  accent.withValues(alpha: 0.08),
                ],
              ),
            ),
            child: emoji != null && emoji.isNotEmpty
                ? Text(emoji, style: TextStyle(fontSize: size * 0.36))
                : Icon(Icons.auto_awesome, color: accent, size: size * 0.4),
          ),
        ],
      ),
    );
  }
}

/// Le nom du niveau en pastille, sur une surface sombre.
class LevelPill extends ConsumerWidget {
  const LevelPill({super.key, required this.badge, required this.accent});
  final LevelBadge badge;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isRtlProvider);
    final label = badge.localizedLabel(isAr);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
      ),
      child: Text(
        label.isNotEmpty
            ? label
            : ref.watch(stringsProvider).badgeLevelShort(badge.level),
        maxLines: 1,
        style: AppTypography.labelSmall.copyWith(
          color: accent,
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
      ),
    );
  }
}

/// Un nombre qui compte jusqu'à sa valeur.
///
/// Il part de la dernière valeur montrée pour le même [slot] (la première
/// fois, de zéro) : en revenant sur l'écran, les points ne recomptent pas
/// tout depuis zéro, ils montent seulement de ce qui a été gagné.
class CountUpText extends StatefulWidget {
  const CountUpText({
    super.key,
    required this.value,
    required this.format,
    required this.style,
    this.slot = 'points',
    this.textAlign,
  });

  final int value;
  final String Function(int value) format;
  final TextStyle style;
  final String slot;
  final TextAlign? textAlign;

  static final Map<String, int> _lastShown = {};

  @override
  State<CountUpText> createState() => _CountUpTextState();
}

class _CountUpTextState extends State<CountUpText> {
  late final int _from = CountUpText._lastShown[widget.slot] ?? 0;

  @override
  Widget build(BuildContext context) {
    CountUpText._lastShown[widget.slot] = widget.value;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final distance = (widget.value - _from).abs();
    final duration = still || distance == 0
        ? Duration.zero
        : Duration(milliseconds: (500 + distance * 4).clamp(500, 1200));
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: still ? widget.value.toDouble() : _from.toDouble(),
        end: widget.value.toDouble(),
      ),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(
        widget.format(v.round()),
        style: widget.style,
        textAlign: widget.textAlign,
        maxLines: 1,
        overflow: TextOverflow.visible,
        softWrap: false,
      ),
    );
  }
}
