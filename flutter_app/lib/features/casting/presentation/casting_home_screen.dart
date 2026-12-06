import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:aji_tfarraj/app/copywriting/casting_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/components/loading/skeleton_loader.dart';
import 'package:aji_tfarraj/app/design_system/motion.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/states.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/casting/data/casting_repository.dart';
import 'package:aji_tfarraj/features/casting/domain/casting_models.dart';
import 'package:aji_tfarraj/features/casting/domain/casting_pose.dart';
import 'package:aji_tfarraj/features/casting/presentation/casting_book_screen.dart';
import 'package:aji_tfarraj/features/casting/presentation/casting_detail_screen.dart';
import 'package:aji_tfarraj/features/casting/presentation/my_applications_screen.dart';
import 'package:aji_tfarraj/features/casting/presentation/widgets/casting_widgets.dart';

/// The casting section: open calls, and the state of your own book.
///
/// The book sits in the header rather than behind a menu, because an
/// incomplete book is the reason the apply button will not work — someone who
/// discovers that only at the end of an application has been wasted.
///
/// One scroll for the whole page: the header scrolls away, the castings /
/// publicités switch stays pinned, and the cards come in one after the other.
class CastingHomeScreen extends ConsumerStatefulWidget {
  const CastingHomeScreen({super.key});

  @override
  ConsumerState<CastingHomeScreen> createState() => _CastingHomeScreenState();
}

class _CastingHomeScreenState extends ConsumerState<CastingHomeScreen> {
  CastingType _type = CastingType.casting;

  Future<void> _refresh() async {
    ref.invalidate(castingFeedProvider(_type));
    ref.invalidate(castingBookProvider);
    await ref.read(castingFeedProvider(_type).future).catchError(
          (_) => const CastingFeed(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final topInset = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.backgroundWhite,
        body: RefreshIndicator(
          color: AppColors.primary,
          edgeOffset: topInset + kToolbarHeight,
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics()),
            slivers: [
              SliverAppBar(
                pinned: true,
                stretch: true,
                expandedHeight: 268,
                backgroundColor: castingStage,
                foregroundColor: Colors.white,
                // Explicit: the light theme's app bar icons are dark, and
                // this bar is a dark stage in both themes.
                iconTheme: const IconThemeData(color: Colors.white),
                actionsIconTheme: const IconThemeData(color: Colors.white),
                surfaceTintColor: Colors.transparent,
                systemOverlayStyle: SystemUiOverlayStyle.light,
                title: Text(
                  s.casting.title,
                  style: AppTypography.h3.copyWith(color: Colors.white),
                ),
                actions: [
                  IconButton(
                    tooltip: s.casting.myApplications,
                    icon: const Icon(Icons.assignment_outlined),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const MyApplicationsScreen()),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  stretchModes: const [StretchMode.zoomBackground],
                  background: _Hero(topInset: topInset),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _SwitchHeader(
                  child: _TypeSwitch(
                    value: _type,
                    copy: s.casting,
                    onChanged: (type) {
                      if (type == _type) return;
                      HapticFeedback.selectionClick();
                      setState(() => _type = type);
                    },
                  ),
                ),
              ),
              _CallSliver(type: _type),
              SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.navBarClearance(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── The header ───────────────────────────────────────────────────────────────

class _Hero extends ConsumerWidget {
  const _Hero({required this.topInset});

  final double topInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF24120B), castingStage],
            ),
          ),
        ),
        // A warm stage light from the top corner: the brand orange, as glow.
        Positioned(
          top: -90,
          right: -70,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppColors.primary.withValues(alpha: 0.55),
                AppColors.primary.withValues(alpha: 0),
              ]),
            ),
          ),
        ),
        Positioned(
          bottom: -60,
          left: -60,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppColors.secondary.withValues(alpha: 0.18),
                AppColors.secondary.withValues(alpha: 0),
              ]),
            ),
          ),
        ),
        Positioned(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          bottom: AppSpacing.lg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.casting.heroTitle,
                style: AppTypography.h2.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.casting.heroSubtitle,
                style: AppTypography.bodySmall
                    .copyWith(color: Colors.white.withValues(alpha: 0.72)),
              ),
              const SizedBox(height: AppSpacing.md),
              const _BookCard(),
            ],
          ),
        ),
      ],
    );
  }
}

/// Where the book stands, and the way into it.
class _BookCard extends ConsumerWidget {
  const _BookCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(stringsProvider).casting;
    final book = ref.watch(castingBookProvider);

    // Ineligible accounts get told why, and nothing else: the calls below are
    // not for them either.
    final code = book.hasError && book.error is ApiException
        ? (book.error as ApiException).code
        : null;

    final Widget leading;
    final String title;
    final String subtitle;
    VoidCallback? onTap = () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CastingBookScreen()),
        );

    if (code == 'MINOR_NOT_ELIGIBLE' || code == 'BIRTHDAY_REQUIRED') {
      leading = _RingIcon(
        icon: code == 'BIRTHDAY_REQUIRED'
            ? Icons.cake_outlined
            : Icons.lock_outline,
        color: AppColors.error,
      );
      title = c.bookTitle;
      subtitle =
          code == 'BIRTHDAY_REQUIRED' ? c.birthdayRequired : c.adultsOnly;
      onTap = null;
    } else if (book.isLoading && !book.hasValue) {
      return const _BookCardShell(
        child: SizedBox(
          height: 48,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            ),
          ),
        ),
      );
    } else {
      final value = book.valueOrNull;
      final requiredCount = CastingPose.required.length;
      final missing = value?.missingPoses.length ?? requiredCount;
      final done = (requiredCount - missing).clamp(0, requiredCount);
      final complete = value?.isComplete ?? false;
      // The star outranks "complete": it is the better news.
      final verified = value?.studioVerified ?? false;

      if (verified) {
        leading = const _RingIcon(
            icon: Icons.star_rounded, color: AppColors.accentInkOnPhoto);
        title = c.studioVerifiedTitle;
        subtitle = c.bookReadyHint;
      } else if (complete) {
        leading = const _RingIcon(
            icon: Icons.check_rounded, color: AppColors.success);
        title = c.bookComplete;
        subtitle = c.bookReadyHint;
      } else {
        leading = _ProgressRing(done: done, total: requiredCount);
        title = c.bookProgress(done, requiredCount);
        subtitle = c.bookMissingHint;
      }
    }

    return _BookCardShell(
      onTap: onTap,
      child: Row(
        children: [
          leading,
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption
                      .copyWith(color: Colors.white.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                gradient: AppColors.actionGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                c.bookCta,
                style: AppTypography.caption.copyWith(
                    color: AppColors.onPrimary, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BookCardShell extends StatelessWidget {
  const _BookCardShell({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: child,
      ),
    );
  }
}

/// How far along the required poses are, as a ring that fills up.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: total == 0 ? 0 : done / total),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, value, __) => Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: value,
              strokeWidth: 4,
              strokeCap: StrokeCap.round,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              color: AppColors.accentInkOnPhoto,
            ),
            const Center(
              child: Icon(Icons.photo_camera_outlined,
                  size: 20, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingIcon extends StatelessWidget {
  const _RingIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.18),
        border: Border.all(color: color, width: 2),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }
}

// ── Castings / publicités ────────────────────────────────────────────────────

class _SwitchHeader extends SliverPersistentHeaderDelegate {
  _SwitchHeader({required this.child});

  final Widget child;

  static const _height = 64.0;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    return Container(
      color: AppColors.backgroundWhite,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xs),
      child: child,
    );
  }

  @override
  bool shouldRebuild(_SwitchHeader old) => old.child != child;
}

/// Two options with a pill that slides between them.
class _TypeSwitch extends StatelessWidget {
  const _TypeSwitch({
    required this.value,
    required this.copy,
    required this.onChanged,
  });

  final CastingType value;
  final CastingCopy copy;
  final ValueChanged<CastingType> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = [
      (CastingType.casting, copy.tabCastings, Icons.movie_filter_outlined),
      (CastingType.publication, copy.tabPublications, Icons.campaign_outlined),
    ];
    final selected = options.indexWhere((o) => o.$1 == value);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.backgroundGrey,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: (selected == 0) != rtl
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 1 / options.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.actionGradient,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                for (final (type, label, icon) in options)
                  Expanded(
                    child: Semantics(
                      selected: type == value,
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(type),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon,
                                  size: 17,
                                  color: type == value
                                      ? AppColors.onPrimary
                                      : AppColors.textMuted),
                              const SizedBox(width: 6),
                              Flexible(
                                child: AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 200),
                                  // Merged, not replaced: the inherited font
                                  // (and its Arabic fallback) must survive.
                                  style: DefaultTextStyle.of(context)
                                      .style
                                      .merge(AppTypography.labelMedium)
                                      .copyWith(
                                        color: type == value
                                            ? AppColors.onPrimary
                                            : AppColors.textMuted,
                                        fontWeight: FontWeight.w700,
                                      ),
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── The calls ────────────────────────────────────────────────────────────────

class _CallSliver extends ConsumerWidget {
  const _CallSliver({required this.type});

  final CastingType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final feed = ref.watch(castingFeedProvider(type));

    const padding = EdgeInsets.fromLTRB(
        AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg);

    if (feed.isLoading && !feed.hasValue) {
      return SliverPadding(
        padding: padding,
        sliver: SliverList.separated(
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.lg),
          itemBuilder: (_, __) => const _CardSkeleton(),
        ),
      );
    }

    if (feed.hasError && !feed.hasValue) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorState(
          message: s.casting.loadError,
          retryText: s.retry,
          onRetry: () => ref.invalidate(castingFeedProvider(type)),
        ),
      );
    }

    final calls = feed.valueOrNull?.calls ?? const <CastingCall>[];
    if (calls.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: Icons.movie_filter_outlined,
          title: s.casting.noCastings,
          description: s.casting.noCastingsSubtitle,
        ),
      );
    }

    return SliverPadding(
      padding: padding,
      sliver: SliverList.separated(
        itemCount: calls.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.lg),
        // Keyed by type too, so switching tabs replays the entrance.
        itemBuilder: (_, i) => FadeSlideIn(
          key: ValueKey('${type.key}-${calls[i].id}'),
          index: i,
          child: CastingCard(call: calls[i]),
        ),
      ),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AspectRatio(
          aspectRatio: 16 / 10,
          child: SkeletonLoader(borderRadius: 20),
        ),
        const SizedBox(height: AppSpacing.md),
        SkeletonLoader.text(width: 220, height: 14),
        const SizedBox(height: AppSpacing.sm),
        SkeletonLoader.text(width: 140, height: 12),
      ],
    );
  }
}

/// One call, as a poster: the picture carries the title, the chips say what
/// people scan for — when, where, how much, for whom — before it is opened.
class CastingCard extends ConsumerWidget {
  const CastingCard({super.key, required this.call});

  final CastingCall call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = s.casting;
    final isAr = ref.watch(localeProvider) == AppLocale.ar;
    final urgency = urgencyChip(call, c);

    final facts = <(IconData, String)>[
      if (call.eventAt != null)
        (
          Icons.event_outlined,
          DateFormat('dd/MM · HH:mm').format(call.eventAt!),
        ),
      if (call.city?.isNotEmpty ?? false) (Icons.place_outlined, call.city!),
      if (call.compensation?.isNotEmpty ?? false)
        (Icons.payments_outlined, call.compensation!),
      if (call.minAge != null || call.maxAge != null)
        (Icons.cake_outlined, c.ageRange(call.minAge, call.maxAge)),
    ];

    return Pressable(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => CastingDetailScreen(call: call),
      )),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardDarkElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Poster(call: call),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.center,
                        colors: [Color(0xE6000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: AppSpacing.md,
                    start: AppSpacing.md,
                    end: AppSpacing.md,
                    child: Row(
                      children: [
                        GlassChip(
                          label: (call.type == CastingType.casting
                                  ? c.typeCasting
                                  : c.typePublication)
                              .toUpperCase(),
                        ),
                        if (urgency != null) ...[
                          const SizedBox(width: 6),
                          urgency,
                        ],
                        const Spacer(),
                        if (call.videoCount > 0)
                          GlassChip(
                            icon: Icons.play_arrow_rounded,
                            label: '${call.videoCount}',
                          ),
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    start: AppSpacing.lg,
                    end: AppSpacing.lg,
                    bottom: AppSpacing.md,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (call.hasApplied) ...[
                          ApplicationBadge(
                              status: call.applicationStatus!, onDark: true),
                          const SizedBox(height: 6),
                        ],
                        Text(
                          call.localizedTitle(isAr),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.h3.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (facts.isNotEmpty || call.hasForm) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final (icon, label) in facts)
                          _FactChip(icon: icon, label: label),
                        if (call.hasForm)
                          _FactChip(
                            icon: Icons.assignment_outlined,
                            label: c.formChip,
                            accent: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Row(
                    children: [
                      Icon(Icons.hourglass_bottom_rounded,
                          size: 15, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          call.closesAt != null
                              ? '${c.closesAt} ${DateFormat('dd/MM/yyyy').format(call.closesAt!)}'
                              : c.openUntilFurtherNotice,
                          style: AppTypography.caption
                              .copyWith(color: AppColors.textMuted),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          gradient: AppColors.actionGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              call.hasApplied ? c.seeCall : c.apply,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.onPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              // Mirrors itself in Arabic.
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: AppColors.onPrimary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The call's cover, or — with none — a branded stand-in, so no card looks
/// unfinished next to the ones that have a picture.
class _Poster extends StatelessWidget {
  const _Poster({required this.call});

  final CastingCall call;

  @override
  Widget build(BuildContext context) {
    final url = call.imageUrl;
    final placeholder = DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.hotGradient),
      child: Align(
        alignment: AlignmentDirectional.topEnd,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Icon(
            call.type == CastingType.casting
                ? Icons.movie_filter_rounded
                : Icons.campaign_rounded,
            size: 96,
            color: Colors.white.withValues(alpha: 0.16),
          ),
        ),
      ),
    );

    if (url == null) return placeholder;

    return Hero(
      tag: castingImageTag(call.id, url),
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 250),
        placeholder: (_, __) => Container(color: AppColors.backgroundGrey),
        errorWidget: (_, __, ___) => placeholder,
      ),
    );
  }
}

class _FactChip extends StatelessWidget {
  const _FactChip({
    required this.icon,
    required this.label,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final ink = accent ? AppColors.accentInk : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: accent
            ? AppColors.secondary.withValues(alpha: 0.12)
            : AppColors.backgroundGrey,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: ink),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: textDirectionOf(label),
              style: AppTypography.caption.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One place decides how a status looks, so the list, the detail and the
/// applications screen can never disagree about what "shortlisted" means.
class ApplicationBadge extends ConsumerWidget {
  const ApplicationBadge({
    super.key,
    required this.status,
    this.onDark = false,
  });

  final ApplicationStatus status;

  /// Drawn over a picture: a solid fill, since a tint would vanish in it.
  final bool onDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(stringsProvider).casting;

    final (label, colour, icon) = switch (status) {
      ApplicationStatus.pending => (
          c.statusPending,
          AppColors.textMuted,
          Icons.schedule_rounded
        ),
      ApplicationStatus.shortlisted => (
          c.statusShortlisted,
          AppColors.secondary,
          Icons.star_rounded
        ),
      ApplicationStatus.accepted => (
          c.statusAccepted,
          AppColors.success,
          Icons.check_circle_rounded
        ),
      ApplicationStatus.rejected => (
          c.statusRejected,
          AppColors.error,
          Icons.cancel_rounded
        ),
      ApplicationStatus.unknown => (
          c.statusUnknown,
          AppColors.textMuted,
          Icons.more_horiz_rounded
        ),
    };

    if (onDark) {
      // Gold and green are light: dark ink on them, white only on red.
      final (Color? fill, Color ink) = switch (status) {
        ApplicationStatus.shortlisted => (
            AppColors.secondary,
            AppColors.onSecondary
          ),
        ApplicationStatus.accepted => (
            AppColors.success,
            AppColors.onSecondary
          ),
        ApplicationStatus.rejected => (AppColors.error, Colors.white),
        _ => (null, Colors.white),
      };
      return GlassChip(label: label, icon: icon, color: fill, foreground: ink);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: colour),
          const SizedBox(width: 4),
          Text(label, style: AppTypography.caption.copyWith(color: colour)),
        ],
      ),
    );
  }
}
