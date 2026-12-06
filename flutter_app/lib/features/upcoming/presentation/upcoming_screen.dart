import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/states.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/upcoming/data/seat_alerts.dart';
import 'package:aji_tfarraj/features/upcoming/data/upcoming_provider.dart';
import 'package:aji_tfarraj/features/upcoming/domain/upcoming_episode.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/upcoming_episode_tile.dart';

/// « Prochaines émissions » : tous les tournages à venir, groupés par jour.
class UpcomingScreen extends ConsumerStatefulWidget {
  const UpcomingScreen({super.key});

  @override
  ConsumerState<UpcomingScreen> createState() => _UpcomingScreenState();
}

class _UpcomingScreenState extends ConsumerState<UpcomingScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(analyticsServiceProvider).logScreen('upcoming');
  }

  Future<void> _refresh() async {
    ref.invalidate(upcomingEpisodesProvider);
    ref.read(seatAlertsProvider.notifier).sync();
    await ref.read(upcomingEpisodesProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final copy = s.upcoming;
    final isAr = ref.watch(isRtlProvider);
    final async = ref.watch(upcomingEpisodesProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(title: Text(copy.title)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          message: ApiException.from(e).userMessage(s),
          retryText: s.retry,
          onRetry: () => ref.invalidate(upcomingEpisodesProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                children: [
                  const SizedBox(height: 80),
                  EmptyState(
                    icon: Icons.event_outlined,
                    title: copy.emptyTitle,
                    description: copy.emptyBody,
                  ),
                ],
              ),
            );
          }
          final groups = groupByDay(rows);
          final now = DateTime.now();
          return RefreshIndicator(
            onRefresh: _refresh,
            color: AppColors.accentInk,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Text(
                  copy.subtitle,
                  style: AppTypography.bodySmall
                      .copyWith(color: AppColors.textMuted),
                ),
                for (final g in groups) ...[
                  Padding(
                    padding: const EdgeInsets.only(
                        top: AppSpacing.lg, bottom: AppSpacing.sm),
                    child: Text(
                      upcomingDayLabel(g.day, now, copy, isAr: isAr),
                      style: AppTypography.h4
                          .copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                  for (final r in g.rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: UpcomingEpisodeTile(row: r),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
