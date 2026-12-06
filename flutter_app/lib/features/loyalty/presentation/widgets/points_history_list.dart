import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/features/loyalty/domain/points_summary.dart';

/// Displays a list of points history entries.
/// In preview mode, shows only [previewCount] items with a "Voir tout" button.
///
/// Une seule carte, une ligne par mouvement : l'icône dit d'où viennent les
/// points (présence, bonus, roue, vidéo, cadeau…), le montant est signé et
/// coloré, la date suit la langue.
class PointsHistoryList extends StatelessWidget {
  final List<PointsEntry> entries;
  final bool isPreview;
  final int previewCount;
  final String seeAllLabel;
  final VoidCallback? onSeeAll;

  /// Label resolver per entry type (e.g. "attendance" → "Présence")
  final String Function(String type) labelForType;

  /// La langue des dates : `fr` ou `ar`.
  final String localeTag;

  const PointsHistoryList({
    super.key,
    required this.entries,
    required this.labelForType,
    this.isPreview = true,
    this.previewCount = 5,
    this.seeAllLabel = 'Voir tout',
    this.onSeeAll,
    this.localeTag = 'fr',
  });

  @override
  Widget build(BuildContext context) {
    final visible = isPreview ? entries.take(previewCount).toList() : entries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.backgroundWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            children: [
              for (var i = 0; i < visible.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 64,
                    color: AppColors.border,
                  ),
                _HistoryTile(
                  entry: visible[i],
                  label: labelForType(visible[i].type),
                  localeTag: localeTag,
                ),
              ],
            ],
          ),
        ),
        if (isPreview && entries.length > previewCount && onSeeAll != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Center(
              child: TextButton(
                onPressed: onSeeAll,
                child: Text(
                  seeAllLabel,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.accentInk,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// L'icône d'un mouvement, selon d'où il vient.
IconData pointsEntryIcon(String type, {required bool positive}) {
  switch (type) {
    case 'attendance':
      return Icons.event_seat_rounded;
    case 'presence_bonus':
      return Icons.auto_awesome;
    case 'referral':
    case 'charge_public_bonus':
      return Icons.group_add_rounded;
    case 'bonus':
      return Icons.redeem_rounded;
    case 'redemption':
      return Icons.card_giftcard_rounded;
    case 'attendance_revoked':
    case 'referral_revoked':
      return Icons.undo_rounded;
    case 'ad_reward':
      return Icons.play_circle_fill_rounded;
    case 'wheel':
      return Icons.casino_rounded;
    default:
      return positive ? Icons.add_circle_outline : Icons.remove_circle_outline;
  }
}

/// A single history row
class _HistoryTile extends StatelessWidget {
  final PointsEntry entry;
  final String label;
  final String localeTag;

  const _HistoryTile({
    required this.entry,
    required this.label,
    required this.localeTag,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormatted =
        DateFormat('d MMM yyyy', localeTag).format(entry.createdAt.toLocal());
    final isPositive = entry.isPositive;
    final ink = isPositive ? AppColors.successDark : AppColors.errorDark;
    final tint = isPositive ? AppColors.success : AppColors.error;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              pointsEntryIcon(entry.type, positive: isPositive),
              color: AppColors.isDark ? tint : ink,
              size: AppSpacing.iconMd,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(dateFormatted, style: AppTypography.caption),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              entry.formattedPoints,
              textDirection: TextDirection.ltr,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.isDark ? tint : ink,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
