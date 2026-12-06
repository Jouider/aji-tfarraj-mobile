import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:aji_tfarraj/app/copywriting/casting_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/image_viewer.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/casting/data/casting_repository.dart';
import 'package:aji_tfarraj/features/casting/domain/casting_models.dart';
import 'package:aji_tfarraj/features/casting/presentation/casting_book_screen.dart';
import 'package:aji_tfarraj/features/casting/presentation/casting_home_screen.dart';
import 'package:aji_tfarraj/features/casting/presentation/widgets/casting_widgets.dart';
import 'package:aji_tfarraj/features/videos/presentation/reel_strip.dart';

/// One call, and the way to apply to it.
///
/// The action — apply, complete the book, fill the form — sits in a bar that
/// never scrolls away: it is the one thing everyone on this screen came for,
/// and it used to be at the very bottom, under the rules.
class CastingDetailScreen extends ConsumerStatefulWidget {
  const CastingDetailScreen({super.key, required this.call});

  final CastingCall call;

  @override
  ConsumerState<CastingDetailScreen> createState() =>
      _CastingDetailScreenState();
}

class _CastingDetailScreenState extends ConsumerState<CastingDetailScreen> {
  final _scroll = ScrollController();
  bool _showTitle = false;
  bool _sending = false;
  ApplicationStatus? _justApplied;

  double get _headerHeight {
    final width = MediaQuery.sizeOf(context).width;
    return widget.call.imageUrls.isNotEmpty || widget.call.imageUrl != null
        ? (width * 10 / 16 + 40).clamp(240.0, 420.0)
        : 200.0;
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final show = _scroll.offset > _headerHeight - kToolbarHeight - 48;
      if (show != _showTitle) setState(() => _showTitle = show);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openApplySheet() async {
    final c = ref.read(stringsProvider).casting;
    final note = await showModalBottomSheet<String>(
      context: context,
      // Above any floating bar, and lifted with the keyboard.
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ApplySheet(copy: c),
    );
    if (note == null || !mounted) return;
    await _apply(note);
  }

  Future<void> _apply(String note) async {
    final s = ref.read(stringsProvider);
    setState(() => _sending = true);
    try {
      await ref.read(castingRepositoryProvider).apply(
            castingId: widget.call.id,
            note: note.trim(),
          );
      ref.invalidate(castingFeedProvider(widget.call.type));
      ref.invalidate(castingDetailProvider(widget.call.id));
      ref.invalidate(myApplicationsProvider);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _justApplied = ApplicationStatus.pending);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.casting.applySent)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        // The server says *why* — book incomplete, call closed, wrong profile,
        // form only — and each of those is a different next step.
        content: Text(e is ApiException ? e.message : s.casting.applyError),
        backgroundColor: AppColors.error,
      ));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = s.casting;
    final isAr = ref.watch(localeProvider) == AppLocale.ar;
    // The list only carries a cover, a title and a few facts. The rest —
    // description, rules, videos, form — is fetched on opening; until it
    // arrives the screen shows what the list already had.
    final detail = ref.watch(castingDetailProvider(widget.call.id));
    final call = detail.valueOrNull ?? widget.call;
    final status = _justApplied ?? call.applicationStatus;
    final images = call.imageUrls.isNotEmpty
        ? call.imageUrls
        : [if (call.imageUrl != null) call.imageUrl!];
    final urgency = urgencyChip(call, c);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.backgroundWhite,
        bottomNavigationBar: _ActionBar(
          call: call,
          status: status,
          sending: _sending,
          detailLoading: detail.isLoading && !detail.hasValue,
          onApply: _openApplySheet,
        ),
        body: CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverAppBar(
              pinned: true,
              stretch: true,
              expandedHeight: _headerHeight,
              backgroundColor: castingStage,
              foregroundColor: Colors.white,
              iconTheme: const IconThemeData(color: Colors.white),
              surfaceTintColor: Colors.transparent,
              systemOverlayStyle: SystemUiOverlayStyle.light,
              leading: Padding(
                padding: const EdgeInsets.all(8),
                child: Material(
                  color: Colors.black.withValues(alpha: 0.4),
                  shape: const CircleBorder(),
                  child: const BackButton(color: Colors.white),
                ),
              ),
              title: AnimatedOpacity(
                opacity: _showTitle ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: Text(
                  call.localizedTitle(isAr),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.h4.copyWith(color: Colors.white),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [StretchMode.zoomBackground],
                background: images.isEmpty
                    ? _StageBackdrop(type: call.type)
                    : _Gallery(castingId: call.id, urls: images),
              ),
              // The page rises over the picture like a sheet.
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(24),
                child: Container(
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppColors.backgroundWhite,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _TypeLabel(
                          label: call.type == CastingType.casting
                              ? c.typeCasting
                              : c.typePublication,
                        ),
                        if (urgency != null) urgency,
                        if (status != null) ApplicationBadge(status: status),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      call.localizedTitle(isAr),
                      style: AppTypography.h2.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (call.city?.isNotEmpty ?? false)
                          _Tag(icon: Icons.place_outlined, label: call.city!),
                        if (call.minAge != null || call.maxAge != null)
                          _Tag(
                            icon: Icons.cake_outlined,
                            label: c.ageRange(call.minAge, call.maxAge),
                          ),
                        if (call.closesAt != null)
                          _Tag(
                            icon: Icons.hourglass_bottom_rounded,
                            label:
                                '${c.closesAt} ${DateFormat('dd/MM/yyyy').format(call.closesAt!)}',
                          ),
                      ],
                    ),

                    if (detail.isLoading && !detail.hasValue) ...[
                      const SizedBox(height: AppSpacing.lg),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: const LinearProgressIndicator(minHeight: 2),
                      ),
                    ] else if (detail.hasError && !detail.hasValue) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _DetailsError(
                        message: c.detailsLoadError,
                        retryLabel: s.retry,
                        onRetry: () => ref
                            .invalidate(castingDetailProvider(widget.call.id)),
                      ),
                    ],

                    // When, where, how much — the first things people look
                    // for, so they sit above the prose rather than inside it.
                    if (call.hasPracticalInfo) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _PracticalInfo(call: call, copy: c),
                    ],

                    if (!call.applyInApp) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _Note(
                          icon: Icons.info_outline_rounded,
                          text: c.formOnlyHint),
                    ] else if (call.formUrl != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _FormCard(
                        copy: c,
                        label:
                            call.localizedFormLabel(isAr) ?? c.formDefaultLabel,
                        onOpen: () => openCastingLink(context, call.formUrl!,
                            errorText: c.linkOpenError),
                      ),
                    ],

                    if (call.videos.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xl),
                      _SectionTitle(
                        c.videosTitle,
                        trailing: c.videoCount(call.videos.length),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
              ),
            ),

            // Full width, so the strip scrolls out to the screen's edge.
            if (call.videos.isNotEmpty)
              SliverToBoxAdapter(
                child: ReelStrip(
                  videos: call.videos,
                  coverUrl: call.imageUrl,
                  labels: ReelLabels(
                    watch: c.videoTile,
                    open: c.videoOpenLink,
                    videoError: c.videoError,
                    linkError: c.linkOpenError,
                    retry: s.retry,
                  ),
                ),
              ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (call.localizedDescription(isAr)?.isNotEmpty ??
                        false) ...[
                      const SizedBox(height: AppSpacing.xl),
                      _SectionTitle(c.aboutTitle),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        call.localizedDescription(isAr)!,
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.55,
                        ),
                      ),
                    ],
                    if (call.localizedRules(isAr).isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xl),
                      _SectionTitle(c.callRulesTitle),
                      const SizedBox(height: AppSpacing.md),
                      _RulesList(rules: call.localizedRules(isAr)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── The header ───────────────────────────────────────────────────────────────

/// The call's pictures, swipeable, tappable to open full screen.
///
/// One picture gets no dots and no swipe affordance — a lone dot under a single
/// image reads like something failed to load.
class _Gallery extends StatefulWidget {
  const _Gallery({required this.castingId, required this.urls});

  final int castingId;
  final List<String> urls;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final urls = widget.urls;

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: urls.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) {
            final tag = castingImageTag(widget.castingId, urls[i]);
            return GestureDetector(
              onTap: () =>
                  showFullScreenImage(context, imageUrl: urls[i], heroTag: tag),
              child: Hero(
                tag: tag,
                child: CachedNetworkImage(
                  imageUrl: urls[i],
                  fit: BoxFit.cover,
                  placeholder: (_, __) => const ColoredBox(color: castingStage),
                  errorWidget: (_, __, ___) =>
                      const ColoredBox(color: castingStage),
                ),
              ),
            );
          },
        ),
        // Dark at the top for the back button, and at the bottom so the dots
        // read on a white dress.
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x99000000),
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0x80000000),
                ],
                stops: [0, 0.3, 0.7, 1],
              ),
            ),
          ),
        ),
        if (urls.length > 1)
          Positioned(
            left: 0,
            right: 0,
            bottom: 36,
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < urls.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _index ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A call with no picture still gets a stage, not an empty grey box.
class _StageBackdrop extends StatelessWidget {
  const _StageBackdrop({required this.type});

  final CastingType type;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.hotGradient),
      child: Align(
        alignment: AlignmentDirectional.bottomEnd,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, AppSpacing.lg, 40),
          child: Icon(
            type == CastingType.casting
                ? Icons.movie_filter_rounded
                : Icons.campaign_rounded,
            size: 110,
            color: Colors.white.withValues(alpha: 0.18),
          ),
        ),
      ),
    );
  }
}

// ── The form ─────────────────────────────────────────────────────────────────

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.copy,
    required this.label,
    required this.onOpen,
  });

  final CastingCopy copy;
  final String label;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: AppColors.warmGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.assignment_outlined,
                    color: AppColors.onSecondary, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(copy.formCardTitle,
                        style: AppTypography.bodyMedium
                            .copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(copy.formCardBody,
                        style: AppTypography.bodySmall
                            .copyWith(color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accentInk,
                side: BorderSide(color: AppColors.accentInk),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── The bar at the bottom ────────────────────────────────────────────────────

/// What to do next, always in reach. One state at a time, swapped with a
/// short fade so the change after applying is noticed.
class _ActionBar extends ConsumerWidget {
  const _ActionBar({
    required this.call,
    required this.status,
    required this.sending,
    required this.detailLoading,
    required this.onApply,
  });

  final CastingCall call;
  final ApplicationStatus? status;
  final bool sending;
  final bool detailLoading;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = s.casting;
    final isAr = ref.watch(localeProvider) == AppLocale.ar;
    final book = ref.watch(castingBookProvider);

    final Widget child;
    final String key;

    if (status != null) {
      key = 'applied';
      child = Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.successLight,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 22),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(c.applied,
                  style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700)),
            ),
            ApplicationBadge(status: status!),
          ],
        ),
      );
    } else if (!call.applyInApp) {
      // The form replaces the application: no book asked for.
      key = 'form';
      final url = call.formUrl;
      child = _BigButton(
        label: call.localizedFormLabel(isAr) ?? c.formDefaultLabel,
        icon: Icons.open_in_new_rounded,
        loading: url == null && detailLoading,
        onPressed: url == null
            ? null
            : () => openCastingLink(context, url, errorText: c.linkOpenError),
      );
    } else {
      final code = book.hasError && book.error is ApiException
          ? (book.error as ApiException).code
          : null;
      final ready = book.valueOrNull?.isComplete ?? false;

      if (code == 'MINOR_NOT_ELIGIBLE') {
        key = 'minor';
        child = _Note(icon: Icons.lock_outline, text: c.adultsOnly);
      } else if (code == 'BIRTHDAY_REQUIRED') {
        key = 'birthday';
        child = _WithCaption(
          caption: c.birthdayRequired,
          icon: Icons.cake_outlined,
          child: _BigButton(
            label: c.completeProfile,
            icon: Icons.person_outline,
            warm: true,
            onPressed: () => context.push(Routes.editProfile),
          ),
        );
      } else if (book.isLoading && !book.hasValue) {
        key = 'loading';
        child = _BigButton(label: c.apply, loading: true, onPressed: null);
      } else if (!ready) {
        // The reason the button is missing, and the way to fix it — a dead
        // "Postuler" would just invite tapping.
        key = 'book';
        child = _WithCaption(
          caption: c.bookMissingHint,
          icon: Icons.photo_camera_outlined,
          child: _BigButton(
            label: c.completeBook,
            icon: Icons.photo_camera_outlined,
            warm: true,
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CastingBookScreen())),
          ),
        );
      } else {
        key = 'apply';
        child = _BigButton(
          label: c.apply,
          icon: Icons.send_rounded,
          loading: sending,
          onPressed: sending ? null : onApply,
        );
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceOverlay,
        // Its top line sets it apart: a neutral shadow here would be wrong
        // in one theme or the other.
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: 0.94, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(key: ValueKey(key), child: child),
          ),
        ),
      ),
    );
  }
}

class _WithCaption extends StatelessWidget {
  const _WithCaption({
    required this.caption,
    required this.icon,
    required this.child,
  });

  final String caption;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(caption,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textMuted)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        child,
      ],
    );
  }
}

/// The one big button of the bar. Orange to apply or open the form, gold
/// (dark ink) for the steps before — completing the book, the profile.
class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.warm = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool warm;

  @override
  Widget build(BuildContext context) {
    final ink = warm ? AppColors.onSecondary : AppColors.onPrimary;
    final enabled = onPressed != null;

    return Opacity(
      opacity: enabled || loading ? 1 : 0.6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: warm ? AppColors.warmGradient : AppColors.actionGradient,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          boxShadow: [
            BoxShadow(
              color: (warm ? AppColors.secondary : AppColors.primary)
                  .withValues(alpha: 0.22),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            onTap: onPressed,
            child: SizedBox(
              height: 54,
              width: double.infinity,
              child: Center(
                child: loading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: ink),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(icon, size: 20, color: ink),
                            const SizedBox(width: AppSpacing.sm),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.buttonLarge
                                  .copyWith(color: ink),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asked once "Postuler" is tapped: a note, optional, then send.
class _ApplySheet extends StatefulWidget {
  const _ApplySheet({required this.copy});

  final CastingCopy copy;

  @override
  State<_ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<_ApplySheet> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.copy;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceOverlay,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radiusXl)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(c.applySheetTitle,
                    style:
                        AppTypography.h3.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(c.applySheetBody,
                    style: AppTypography.bodySmall
                        .copyWith(color: AppColors.textMuted)),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _note,
                  maxLines: 3,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: c.applyNote,
                    hintText: c.applyNoteHint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _BigButton(
                  label: c.apply,
                  icon: Icons.send_rounded,
                  onPressed: () => Navigator.of(context).pop(_note.text),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Small pieces ─────────────────────────────────────────────────────────────

class _TypeLabel extends StatelessWidget {
  const _TypeLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        gradient: AppColors.actionGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.caption.copyWith(
          color: AppColors.onPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.backgroundGrey,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 5),
          Text(label,
              textDirection: textDirectionOf(label),
              style: AppTypography.caption
                  .copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.backgroundGrey,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.accentInk),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text,
                style: AppTypography.bodySmall
                    .copyWith(color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            gradient: AppColors.hotGradient,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(text,
              style: AppTypography.h4.copyWith(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
        ),
        if (trailing != null)
          Text(trailing!,
              style:
                  AppTypography.caption.copyWith(color: AppColors.textMuted)),
      ],
    );
  }
}

/// When, where and how much, as tiles. Only the ones filled in are shown —
/// an empty "Rémunération" reads as "unpaid".
class _PracticalInfo extends StatelessWidget {
  const _PracticalInfo({required this.call, required this.copy});

  final CastingCall call;
  final CastingCopy copy;

  @override
  Widget build(BuildContext context) {
    final rows = <(IconData, String, String)>[
      if (call.eventAt != null)
        (
          Icons.event_outlined,
          copy.infoDate,
          DateFormat('dd/MM/yyyy · HH:mm').format(call.eventAt!),
        ),
      if (call.location?.isNotEmpty ?? false)
        (Icons.place_outlined, copy.infoLocation, call.location!),
      if (call.compensation?.isNotEmpty ?? false)
        (Icons.payments_outlined, copy.infoCompensation, call.compensation!),
    ];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 64, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child:
                        Icon(rows[i].$1, size: 19, color: AppColors.accentInk),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rows[i].$2,
                            style: AppTypography.caption
                                .copyWith(color: AppColors.textMuted)),
                        const SizedBox(height: 1),
                        Text(rows[i].$3,
                            textDirection: textDirectionOf(rows[i].$3),
                            style: AppTypography.bodyMedium
                                .copyWith(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The rules as a numbered list: numbers let people refer to "rule 3" when
/// they ask a question, and make it obvious how many there are.
class _RulesList extends StatelessWidget {
  const _RulesList({required this.rules});

  final List<String> rules;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < rules.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    gradient: AppColors.warmGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Text('${i + 1}',
                      style: AppTypography.caption.copyWith(
                          color: AppColors.onSecondary,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(rules[i],
                        style: AppTypography.bodyMedium
                            .copyWith(color: AppColors.textSecondary)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DetailsError extends StatelessWidget {
  const _DetailsError({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.error_outline, size: 18, color: AppColors.textMuted),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(message,
              style:
                  AppTypography.bodySmall.copyWith(color: AppColors.textMuted)),
        ),
        TextButton(onPressed: onRetry, child: Text(retryLabel)),
      ],
    );
  }
}
