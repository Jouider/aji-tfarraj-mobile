import 'dart:ui' show ImageFilter;
import 'package:aji_tfarraj/features/campaigns/presentation/campaign_banners.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/app/app_bar_actions.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/primitives/app_logo.dart';
import 'package:aji_tfarraj/app/design_system/primitives/glass.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/design_system/states.dart';
import 'package:aji_tfarraj/app/design_system/loaders.dart';
import 'package:aji_tfarraj/features/shows/data/shows_repository.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';
import 'package:aji_tfarraj/features/home/hero_show.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/upcoming_home_section.dart';
import 'package:aji_tfarraj/features/loyalty/data/loyalty_repository.dart';
import 'package:aji_tfarraj/features/loyalty/presentation/widgets/home_loyalty_card.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:aji_tfarraj/features/wheel/data/wheel_repository.dart';
import 'package:aji_tfarraj/features/wheel/presentation/wheel_peek.dart';
import 'package:aji_tfarraj/features/referral/data/referral_repository.dart'
    show pendingNavigationProvider;

/// Home Screen — Cinematic discovery layout inspired by premium streaming apps
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  /// La page a-t-elle quitté le haut ?
  ///
  /// Un ValueNotifier plutôt qu'un setState : le défilement émet des dizaines
  /// d'événements par seconde, et seule la barre a besoin d'être redessinée.
  final ValueNotifier<bool> _scrolled = ValueNotifier(false);

  /// Le point de bascule. Assez bas pour que la barre réagisse tout de suite,
  /// assez haut pour qu'un tremblement du pouce ne la fasse pas clignoter.
  static const double _solidFrom = 32;

  /// Assez court pour suivre le pouce, assez long pour ne pas clignoter.
  static const Duration _barFade = Duration(milliseconds: 220);

  /// L'encre de la barre suit ce qu'il y a derrière elle : blanche sur
  /// l'affiche, la couleur du texte sur le verre. C'est la même règle que
  /// partout ailleurs — une photo n'a pas de thème, une page si.
  static Color _barInk(bool scrolled) =>
      scrolled ? AppColors.textPrimary : AppColors.inkOnPhoto;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // If the user arrived here after following a referral deep link while
    // logged out, a pending destination route was stored before auth redirect.
    // Navigate there now that the shell is fully initialized — doing it in the
    // redirect itself causes StatefulShellRoute to reset the branch to /home.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pending = ref.read(pendingNavigationProvider);
      if (pending != null) {
        ref.read(pendingNavigationProvider.notifier).state = null;
        context.go(pending);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _scrolled.dispose();
    super.dispose();
  }

  void _onScroll() {
    _scrolled.value = _scrollController.position.pixels > _solidFrom;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(showsListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final showsState = ref.watch(showsListProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final s = ref.watch(stringsProvider);
    final isAr = ref.watch(isRtlProvider);
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(unreadCount, s),
      // La demi-roue de la chance, au bord de l'écran, au-dessus de la page.
      body: Stack(
        children: [
          Positioned.fill(child: _buildBody(showsState, s, isAr)),
          WheelPeek(scrollController: _scrollController),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(int unreadCount, AppStrings s) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      // Deux barres, fondues l'une dans l'autre selon la position de la page.
      //
      // En haut, l'affiche est la vedette : la barre disparaît sous un simple
      // voile sombre, juste assez pour que les icônes blanches tiennent.
      // Dès que la page défile, l'affiche s'en va et la barre a besoin d'un
      // fond à elle — le même verre que la barre du bas, pour que les deux
      // extrémités de l'écran parlent la même matière.
      flexibleSpace: ValueListenableBuilder<bool>(
        valueListenable: _scrolled,
        builder: (context, scrolled, _) => Stack(
          fit: StackFit.expand,
          children: [
            AnimatedOpacity(
              opacity: scrolled ? 0 : 1,
              duration: _barFade,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xE6000000), Colors.transparent],
                  ),
                ),
              ),
            ),
            AnimatedOpacity(
              opacity: scrolled ? 1 : 0,
              duration: _barFade,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.glassSurface,
                      border: Border(
                        bottom: BorderSide(color: AppColors.glassBorder),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      // Le logo au bord d'attaque, les actions à l'autre bout.
      //
      // Il était centré, et ça ne pouvait pas tomber juste : une icône à
      // gauche, deux à droite — un titre mathématiquement centré dans une
      // rangée déséquilibrée se lit toujours comme décalé. Il était centré SUR
      // l'affiche, en plus, le fond le plus chargé de l'écran.
      //
      // Au bord, plus rien à arbitrer : la marque ouvre la ligne, les gestes
      // la ferment. C'est ce que font Instagram et Airbnb, et en arabe tout
      // bascule de l'autre côté sans une ligne de plus.
      automaticallyImplyLeading: false,
      // Sur iOS, Flutter centre le titre par défaut — d'où le logo échoué
      // entre les deux, ni au bord ni au milieu.
      centerTitle: false,
      titleSpacing: AppSpacing.lg,
      // 34 et pas 30 : à 30 le symbole se faisait plus petit que les
      // icônes d'à côté, et une marque qui s'excuse n'est pas une marque.
      // La marque accueille, puis s'efface devant la navigation.
      //
      // En haut de page, la barre porte le nom entier : c'est la porte
      // d'entrée de l'app, et le titre de l'émission est déjà écrit en grand
      // juste en dessous — inutile d'annoncer « Émissions » par-dessus.
      //
      // Dès que la page défile, l'affiche s'en va, il faut dire où l'on est :
      // le nom de la marque se réduit au symbole et la section prend le
      // relais. C'est le geste de Netflix, et il suit la même logique que le
      // fond de la barre, qui se solidifie au même moment.
      title: ValueListenableBuilder<bool>(
        valueListenable: _scrolled,
        // Une pile, pas un `AnimatedCrossFade` : celui-ci anime la TAILLE,
        // donc il comprime le second enfant pendant la transition et le Row
        // débordait — d'où le bandeau rouge « OVERFLOWED » en plein milieu du
        // titre. Superposés, les deux gardent leur largeur naturelle, et
        // comme le symbole occupe la même place dans les deux, il paraît
        // immobile pendant que le mot cède la place au nom de la section.
        builder: (context, scrolled, _) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            AnimatedOpacity(
              opacity: scrolled ? 0 : 1,
              duration: _barFade,
              // `onPhoto` : au repos la barre est posée sur l'affiche, dont
              // le voile est sombre dans les deux thèmes. Sans ça, le
              // « tfarraj » sortait en noir sur fond sombre en thème clair.
              child: const AppLogo(
                variant: AppLogoVariant.compact,
                onPhoto: true,
                height: 30,
              ),
            ),
            AnimatedOpacity(
              opacity: scrolled ? 1 : 0,
              duration: _barFade,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(variant: AppLogoVariant.mark, height: 30),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    s.navTabEmissions,
                    style:
                        AppTypography.h3.copyWith(color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        ValueListenableBuilder<bool>(
          valueListenable: _scrolled,
          builder: (context, scrolled, child) => TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: _barInk(scrolled)),
            duration: _barFade,
            builder: (context, ink, child) => IconTheme(
              data: IconThemeData(color: ink),
              child: child!,
            ),
            child: child,
          ),
          child: const AppBarActions(),
        ),
      ],
    );
  }

  Widget _buildBody(ShowsListState showsState, AppStrings s, bool isAr) {
    if (showsState.isLoading) {
      return const _HomeLoadingSkeleton();
    }

    if (showsState.error != null) {
      return ErrorState(
        message: showsState.error!,
        retryText: s.retry,
        onRetry: () => ref.read(showsListProvider.notifier).refresh(),
      );
    }

    final allShows = showsState.items;

    if (allShows.isEmpty) {
      return EmptyState.noShows(
        onAction: () => ref.read(showsListProvider.notifier).refresh(),
      );
    }

    final now = DateTime.now();
    final upcoming60Days = now.add(const Duration(days: 60));

    // Effective date helper: prefer next episode date, fall back to top-level
    DateTime? effectiveDate(Show show) =>
        show.nextEpisode?.startsAt ?? show.startsAt;

    // Hero show: the one « à la une », else the soonest upcoming one
    final Show heroShow = pickHeroShow(allShows, now);

    // Upcoming within 60 days, excluding hero
    final prochains = allShows.where(
      (show) {
        final date = effectiveDate(show);
        return date != null &&
            date.isAfter(now) &&
            date.isBefore(upcoming60Days) &&
            show.isActive &&
            show.id != heroShow.id;
      },
    ).toList()
      ..sort((a, b) =>
          (effectiveDate(a) ?? now).compareTo(effectiveDate(b) ?? now));

    // Beyond 60 days or inactive
    final bientot = allShows.where((show) {
      final date = effectiveDate(show);
      return show.id != heroShow.id &&
          (!show.isActive || date == null || date.isAfter(upcoming60Days));
    }).toList()
      ..sort((a, b) =>
          (effectiveDate(a) ?? now).compareTo(effectiveDate(b) ?? now));

    // « Prochaines émissions » : les tournages, pas les émissions, du plus
    // proche au plus lointain — on revient voir ce qui se tourne cette
    // semaine, même entre deux réservations.
    final upcomingRows = homeUpcomingRows(allShows, now);

    // Sorted by reserved seats descending (excluding the hero to avoid showing
    // the same show twice when it was chosen as a fallback hero)
    final populaires = allShows.where((show) => show.id != heroShow.id).toList()
      ..sort((a, b) => b.reservedSeats.compareTo(a.reservedSeats));

    return RefreshIndicator(
      onRefresh: () {
        ref.invalidate(wheelProvider);
        ref.invalidate(myPointsProvider);
        return ref.read(showsListProvider.notifier).refresh();
      },
      color: AppColors.accentInk,
      backgroundColor: AppColors.backgroundGrey,
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // Hero show — always present (falls back to a popular show when nothing
          // has a confirmed date) so the home never opens on a bare header.
          SliverToBoxAdapter(
              child: _HeroShowCard(show: heroShow, s: s, isAr: isAr)),

          // Les bannières des campagnes (casting, nouvelle émission…),
          // décidées par le serveur : sous l'affiche, pas au-dessus — la
          // barre du haut est transparente et l'affiche doit y monter. Sans
          // bannière, rien.
          const SliverToBoxAdapter(
            child: CampaignBanners(
              padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
            ),
          ),

          // La roue de la chance n'est plus une carte ici : elle dépasse du
          // bord de l'écran (WheelPeek, posée par-dessus la page), pour que
          // l'affiche, la campagne et les émissions ne s'empilent pas.

          if (upcomingRows.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: s.upcoming.title,
                seeAllText: s.seeAll,
                onSeeAll: () => context.push(Routes.upcoming),
              ),
            ),
            SliverToBoxAdapter(child: UpcomingHomeList(rows: upcomingRows)),
          ],

          // Les points et le niveau, à chaque ouverture : on revient voir
          // ce qu'il manque pour le niveau suivant.
          const SliverToBoxAdapter(child: HomeLoyaltyCard()),

          // Upcoming section
          if (prochains.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: s.homeSectionUpcoming,
                seeAllText: s.seeAll,
                onSeeAll: () => context.push(Routes.browse),
              ),
            ),
            SliverToBoxAdapter(
              child:
                  _ShowsHorizontalSection(shows: prochains, s: s, isAr: isAr),
            ),
          ],

          // Coming soon section
          if (bientot.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: s.homeSectionComingSoon,
                seeAllText: s.seeAll,
                onSeeAll: () => context.push(Routes.browse),
              ),
            ),
            SliverToBoxAdapter(
              child: _ShowsHorizontalSection(
                shows: bientot,
                isComingSoon: true,
                s: s,
                isAr: isAr,
              ),
            ),
          ],

          // Popular section
          if (populaires.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: s.homeSectionPopular,
                seeAllText: s.seeAll,
                onSeeAll: () => context.push(Routes.browse),
              ),
            ),
            SliverToBoxAdapter(
              child: _ShowsHorizontalSection(
                shows: populaires.take(10).toList(),
                s: s,
                isAr: isAr,
              ),
            ),
          ],

          // 16 points ne suffisaient pas : la barre d'onglets est POSÉE sur le
          // contenu, elle en mange une centaine.
          SliverToBoxAdapter(
            child: SizedBox(
              height: AppSpacing.lg + AppSpacing.navBarClearance(context),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// Hero Show Card
// ─────────────────────────────────────────────────────

class _HeroShowCard extends StatelessWidget {
  final Show show;
  final AppStrings s;
  final bool isAr;

  const _HeroShowCard(
      {required this.show, required this.s, required this.isAr});

  @override
  Widget build(BuildContext context) {
    final fallbackDateFormat = DateFormat('EEE d MMM • HH:mm', 'fr_FR');
    final dateStr = show.localizedDate(isAr) ??
        (show.startsAt != null
            ? fallbackDateFormat.format(show.startsAt!.toLocal())
            : s.homeDateTbc);

    return GestureDetector(
      onTap: () => context.push(Routes.showDetail(show.id.toString())),
      child: SizedBox(
        height: 420,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background image
            show.imageUrl != null
                ? CachedNetworkImage(
                    imageUrl: show.imageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        Container(color: AppColors.backgroundGrey),
                    errorWidget: (_, __, ___) => _HeroPlaceholder(),
                  )
                : _HeroPlaceholder(),

            // Gradient overlay — top (for AppBar legibility)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment(0, 0.3),
                  colors: [Color(0xCC000000), Colors.transparent],
                ),
              ),
            ),

            // Le voile de lisibilité — SOMBRE dans les deux thèmes.
            //
            // Ce dégradé faisait deux métiers à la fois : rendre le texte
            // lisible, et fondre l'affiche dans la page. Il prenait donc la
            // couleur du thème, et en clair il finissait en blanc — avec un
            // titre blanc écrit dessus. Invisible.
            //
            // Une affiche n'a pas de thème. Elle est sombre ou claire selon
            // la photo, jamais selon le réglage du téléphone, et l'encre
            // blanche qu'on écrit dessus a besoin d'un voile sombre des deux
            // côtés. C'est ce que font Netflix, Apple TV et Prime : l'affiche
            // s'assombrit vers le bas, la page reprend en dessous.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment(0, -0.1),
                  colors: [
                    Color(0xFF000000),
                    Color(0xD9000000),
                    Color(0x80000000),
                    Color(0x26000000),
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.25, 0.50, 0.75, 1.0],
                ),
              ),
            ),

            // Content at bottom
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: AppSpacing.xl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // FIX: Channel tag — unified primary semi-transparent style (hero)
                  if (show.channel != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: ChannelBadge(
                        label: show.localizedChannel(isAr) ?? show.channel!,
                      ),
                    ),

                  // Title — Cairo for AR (proper shaping), Inter for FR
                  Text(
                    show.localizedTitle(isAr),
                    style: (isAr ? AppTypography.h1Ar : AppTypography.h1)
                        .copyWith(color: Colors.white, height: 1.1),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  // FIX: Date/location row — secondary icons, textSecondary text, 12px
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: AppColors.accentInkOnPhoto,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          dateStr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            // Blanc, comme le titre : le voile derrière est
                            // sombre dans les deux thèmes. `textSecondary`
                            // suivait le thème et s'éteignait en clair.
                            color: AppColors.inkOnPhotoMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: AppColors.accentInkOnPhoto,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          show.nextEpisode?.localizedCity(isAr) ?? show.city,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            // Blanc, comme le titre : le voile derrière est
                            // sombre dans les deux thèmes. `textSecondary`
                            // suivait le thème et s'éteignait en clair.
                            color: AppColors.inkOnPhotoMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // FIX: CTA button — primary bg, white text, shadow, height 52, radius 14
                  // FIX: Seats badge — secondary bg, primaryDark text, radius 12
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                            boxShadow: AppShadows.action,
                          ),
                          child: FilledButton.icon(
                            onPressed: () => context.push(
                              Routes.showDetail(show.id.toString()),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryAction,
                              foregroundColor: AppColors.onPrimary,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusPill),
                              ),
                            ),
                            icon: const Icon(
                              Icons.confirmation_number_outlined,
                              size: 18,
                              color: AppColors.onPrimary,
                            ),
                            label: Text(
                              show.isSoldOut ? s.homeSoldOut : s.reserve,
                              style: AppTypography.buttonMedium.copyWith(
                                color: AppColors.onPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: AppSpacing.md),

                      // Les places restantes ne sont pas un geste : en doré
                      // plein, la pastille avait le poids d'un second bouton
                      // et l'œil hésitait. En verre, elle informe et laisse
                      // l'affiche passer derrière.
                      if (!show.isSoldOut)
                        SizedBox(
                          height: 56,
                          child: GlassPill(
                            tone: GlassTone.onPhoto,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.event_seat_outlined,
                                  size: 16,
                                  color: AppColors.accentInkOnPhoto,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${show.availableSeats}',
                                  style: AppTypography.labelMedium.copyWith(
                                    // Sur l'affiche, pas sur la page :
                                    // `textPrimary` devenait noir en thème
                                    // clair, sur un voile noir.
                                    color: AppColors.inkOnPhoto,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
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

class _HeroPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.backgroundGrey,
      child: Center(
        child: Icon(Icons.tv, size: 64, color: AppColors.textLight),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// Section Header
// ─────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String seeAllText;
  final VoidCallback onSeeAll;

  const _SectionHeader({
    required this.title,
    required this.seeAllText,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            // Le jeton porte déjà Cairo et son poids : le réécrire ici, c'est
            // le contredire à chaque appel.
            style: AppTypography.h3,
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.accentInk,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            label: const Icon(Icons.chevron_right, size: 20),
            icon: Text(
              seeAllText,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.accentInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// Horizontal Section
// ─────────────────────────────────────────────────────

class _ShowsHorizontalSection extends StatelessWidget {
  final List<Show> shows;
  final bool isComingSoon;
  final AppStrings s;
  final bool isAr;

  const _ShowsHorizontalSection({
    required this.shows,
    required this.s,
    required this.isAr,
    this.isComingSoon = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 240,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        // Sans ça, la liste coupe les ombres au ras de sa boîte — et comme
        // elle fait toute la largeur, la coupe se lit comme un trait tiré
        // d'un bord à l'autre de l'écran. Mesuré sur la capture : la page
        // passe de 250 à 245 en une seule ligne de pixels, sur 1206.
        clipBehavior: Clip.none,
        padding: const EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.sm,
        ),
        itemCount: shows.length,
        // FIX: Spacing — 14px gap between horizontal cards
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 14),
            child: _ShowHorizontalCard(
              show: shows[index],
              isComingSoon: isComingSoon,
              s: s,
              isAr: isAr,
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// Horizontal Show Card
// ─────────────────────────────────────────────────────

class _ShowHorizontalCard extends StatelessWidget {
  final Show show;
  final bool isComingSoon;
  final AppStrings s;
  final bool isAr;

  const _ShowHorizontalCard({
    required this.show,
    required this.s,
    required this.isAr,
    this.isComingSoon = false,
  });

  @override
  Widget build(BuildContext context) {
    final fallbackCardDateFormat = DateFormat('d MMM', 'fr_FR');
    final cardDateStr = show.localizedDate(isAr) ??
        (show.startsAt != null
            ? fallbackCardDateFormat.format(show.startsAt!.toLocal())
            : s.homeDateTbc);

    return GestureDetector(
      onTap: () => context.push(Routes.showDetail(show.id.toString())),
      child: SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // FIX: Show cards — card elevation shadow, borderRadius 16
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppShadows.card,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 170,
                  width: 150,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Image
                      show.imageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: show.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, __) =>
                                  Container(color: AppColors.backgroundGrey),
                              errorWidget: (_, __, ___) => Container(
                                color: AppColors.backgroundGrey,
                                child: Icon(
                                  Icons.tv,
                                  size: 32,
                                  color: AppColors.textLight,
                                ),
                              ),
                            )
                          : Container(
                              color: AppColors.backgroundGrey,
                              child: Icon(
                                Icons.tv,
                                size: 32,
                                color: AppColors.textLight,
                              ),
                            ),

                      // Sold-out overlay
                      if (show.isSoldOut)
                        Container(
                          color: Colors.black54,
                          alignment: Alignment.center,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusSm,
                              ),
                            ),
                            child: Text(
                              s.homeSoldOutBadge,
                              style: AppTypography.labelSmall.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),

                      // Coming soon overlay
                      if (isComingSoon && !show.isSoldOut)
                        Positioned(
                          bottom: AppSpacing.sm,
                          left: AppSpacing.sm,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.secondary,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusSm,
                              ),
                            ),
                            child: Text(
                              s.homeComingSoonBadge,
                              style: AppTypography.labelSmall.copyWith(
                                color: Colors.black,
                                fontWeight: FontWeight.w700,
                                fontSize: 9,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),

                      // FIX: Channel tag — unified primary semi-transparent style (cards)
                      if (show.channel != null)
                        Positioned(
                          top: AppSpacing.sm,
                          right: AppSpacing.sm,
                          child: ChannelBadge(
                            label: show.localizedChannel(isAr) ?? show.channel!,
                          ),
                        ),
                    ],
                  ),
                ),
              ), // ClipRRect
            ), // Container shadow wrapper

            const SizedBox(height: AppSpacing.sm),

            // Title — Cairo for AR (proper shaping), Inter for FR
            Text(
              show.localizedTitle(isAr),
              style:
                  isAr ? AppTypography.bodyMediumAr : AppTypography.labelMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 2),

            // FIX: Cards date label — textMuted for consistent date styling
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 11,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    isComingSoon && !show.isActive
                        ? s.homeDateTbc
                        : cardDateStr,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Episode count badge
                if (show.totalEpisodes > 1) ...[
                  const SizedBox(width: 4),
                  Text(
                    s.episodeCount(show.upcomingEpisodesCount),
                    style: AppTypography.caption.copyWith(
                      color: AppColors.accentInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// Notification Bell Button
// ─────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────
// Loading Skeleton
// ─────────────────────────────────────────────────────

class _HomeLoadingSkeleton extends StatelessWidget {
  const _HomeLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero skeleton
          SkeletonLoader.card(height: 420, width: double.infinity),

          const SizedBox(height: AppSpacing.xl),

          // Section label
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: SkeletonLoader.text(width: 180, height: 20),
          ),

          const SizedBox(height: AppSpacing.md),

          // Horizontal cards skeleton
          SizedBox(
            height: 240,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: 5,
              itemBuilder: (_, __) => Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: SkeletonLoader.card(width: 150, height: 170),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Second section label
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: SkeletonLoader.text(width: 140, height: 20),
          ),

          const SizedBox(height: AppSpacing.md),

          // Second horizontal cards skeleton
          SizedBox(
            height: 240,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: 4,
              itemBuilder: (_, __) => Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: SkeletonLoader.card(width: 150, height: 170),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
