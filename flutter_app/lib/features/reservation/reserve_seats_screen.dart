import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/ads/data/ads_service.dart';
import 'package:aji_tfarraj/features/return_points/presentation/return_point_field.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/design_system/states.dart';
import 'package:aji_tfarraj/app/design_system/components/loading/skeleton_loader.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/shows/data/shows_repository.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';
import 'package:aji_tfarraj/features/shows/domain/episode.dart';
import 'package:aji_tfarraj/features/reservations/data/reservations_repository.dart';
import 'package:aji_tfarraj/features/reservations/domain/reserve_block.dart';
import 'package:aji_tfarraj/features/reservations/presentation/reserve_block_view.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:aji_tfarraj/features/referral/data/referral_repository.dart';
import 'package:aji_tfarraj/features/referral/data/referral_attribution_service.dart';
import 'package:aji_tfarraj/features/reservation/booking_show_summary_card_widget.dart';
import 'package:aji_tfarraj/features/reservation/seats_availability_banner_widget.dart';
import 'package:aji_tfarraj/features/reservation/booking_info_card_widget.dart';
import 'package:aji_tfarraj/features/reservation/referral_code_input_widget.dart';
import 'package:aji_tfarraj/features/reservation/terms_checkbox_widget.dart';
import 'package:aji_tfarraj/features/reservation/booking_bottom_bar_widget.dart';
import 'package:aji_tfarraj/features/return_points/presentation/return_address_field.dart';
import 'package:aji_tfarraj/features/tutorials/domain/tutorial.dart';
import 'package:aji_tfarraj/features/tutorials/presentation/tutorial_widgets.dart';

/// Reserve Seats Screen — "Réserver des places" booking flow.
class ReserveSeatsScreen extends ConsumerStatefulWidget {
  final String showId;
  final String? episodeId;

  const ReserveSeatsScreen({super.key, required this.showId, this.episodeId});

  @override
  ConsumerState<ReserveSeatsScreen> createState() => _ReserveSeatsScreenState();
}

class _ReserveSeatsScreenState extends ConsumerState<ReserveSeatsScreen> {
  bool _isLoading = false;
  bool _agreedToTerms = false;

  /// L'arrêt où la navette la dépose, choisi ici plutôt qu'à minuit devant le
  /// studio. Null veut dire « je rentre par mes propres moyens » — la porte
  /// repose la question de toute façon.
  int? _returnPointId;

  /// La question du retour a-t-elle reçu une réponse ?
  ///
  /// Séparé de [_returnPointId] parce que `null` y veut dire « je rentre par
  /// mes propres moyens » — une réponse, pas une absence de réponse.
  bool _returnAnswered = false;
  String? _errorMessage;

  /// Le dernier refus du serveur, quand l'app sait le nommer (déjà réservé,
  /// complet, profil…) : il s'affiche comme un blocage vu d'avance, avec sa
  /// sortie. Les autres refus restent un message dans [_errorMessage].
  ReserveBlock? _serverBlock;
  final _blockLog = ReserveBlockLog();
  final _referralCodeController = TextEditingController();

  /// L'adresse exacte, les soirs où la navette dépose chacun chez lui.
  final _returnAddressController = TextEditingController();
  bool _referralInitiallyExpanded = false;

  @override
  void initState() {
    super.initState();
    final pending = ref.read(pendingReferralCodeProvider);
    if (pending != null && pending.isNotEmpty) {
      _referralCodeController.text = pending;
      _referralInitiallyExpanded = true;
    }

    // La pub se prépare pendant que la personne lit et confirme : au moment de
    // l'afficher, elle est déjà là. C'est ce qui fait la différence entre une
    // pub et une attente.
    _prepareAd();
  }

  /// Précharge la publicité d'après-réservation, si le serveur en propose une.
  /// Silencieux de bout en bout : sans pub prête, la confirmation s'affiche
  /// simplement sans rien avant.
  Future<void> _prepareAd() async {
    try {
      await ref.read(adsConfigProvider.future);
      if (!mounted) return;
      await ref.read(adsServiceProvider).prepareForReservation();
    } catch (_) {
      // Rien à faire : pas de pub, pas de message.
    }
  }

  @override
  void dispose() {
    _referralCodeController.dispose();
    _returnAddressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showAsync = ref.watch(showDetailProvider(int.parse(widget.showId)));
    final s = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      // FIX: App bar — backgroundWhite bg, textPrimary title w700 17px centered, bottom border
      appBar: AppBar(
        title: Text(
          s.reserveSeatsTitle,
          style: AppTypography.h3.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.textPrimary, size: 22),
          // Le même retour que le glissement : on revient d'où l'on vient.
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(Routes.showDetail(widget.showId)),
        ),
        actions: const [
          TutorialHelpAction(topic: TutorialTopic.reservationReferral),
        ],
        // FIX: Bottom border — border token
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: showAsync.when(
        loading: () => const _ReserveSkeleton(),
        error: (error, stack) => ErrorState(
          message: error.toString(),
          retryText: s.retry,
          onRetry: () =>
              ref.refresh(showDetailProvider(int.parse(widget.showId))),
        ),
        data: (show) => _buildContent(context, show, s),
      ),
    );
  }

  Episode? _resolveEpisode(Show show) {
    if (widget.episodeId != null) {
      final targetId = int.parse(widget.episodeId!);
      final match = show.episodes.where((e) => e.id == targetId);
      if (match.isNotEmpty) return match.first;
    }
    return show.nextEpisode;
  }

  Widget _buildContent(BuildContext context, Show show, AppStrings s) {
    final episode = _resolveEpisode(show);
    final seatsLeft = episode != null
        ? (episode.availableSeats > 0 ? episode.availableSeats : 0)
        : (show.availableSeats > 0 ? show.availableSeats : 0);
    final isSoldOut = seatsLeft == 0;
    final dateFormat = DateFormat('dd MMM yyyy · HH:mm', 'fr_FR');

    // Ce qui bloque, vu AVANT l'appui. Pas pendant l'envoi : la nouvelle
    // réservation arrive dans la liste avant qu'on quitte l'écran, et se lirait
    // « déjà réservé ».
    final precheck = _isLoading
        ? null
        : episode == null
            ? const ReserveBlock(ReserveBlockReason.unavailable)
            : watchReserveBlock(ref, showId: show.id, episode: episode);
    if (precheck != null) {
      _blockLog.shown(context, ref, precheck,
          showId: show.id, episodeId: episode?.id);
    }
    final block = precheck ?? _serverBlock;
    final blockTexts = block == null
        ? null
        : ReserveBlockTexts.of(
            block,
            s.reserveBlock,
            isAr: ref.watch(isRtlProvider),
            soldOutCta: s.reserveSeatsSoldOutCta,
          );

    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // FIX: Show summary card — cardDarkElevated, unified channel badge
              BookingShowSummaryCard(
                show: show,
                episode: episode,
                dateFormat: dateFormat,
              ),
              const SizedBox(height: AppSpacing.lg),

              // FIX: Seats banner — secondary tokens, urgency <10 → error tokens
              SeatsAvailabilityBanner(
                seatsLeft: seatsLeft,
                availableLabel: s.reserveSeatsAvailable(seatsLeft),
                soldOutLabel: s.reserveSeatsSoldOutBadge,
              ),
              const SizedBox(height: AppSpacing.xl),

              // « Complet » est déjà dit par la bannière des places.
              if (block != null &&
                  !(block.reason == ReserveBlockReason.soldOut &&
                      isSoldOut)) ...[
                ReserveBlockNotice(block: block, texts: blockTexts!),
                const SizedBox(height: AppSpacing.lg),
              ],

              if (_errorMessage != null) ...[
                _ErrorBanner(message: _errorMessage!),
                const SizedBox(height: AppSpacing.lg),
              ],

              // FIX: Info card — warningLight bg, secondary icon circle
              BookingInfoCard(s: s),
              const SizedBox(height: AppSpacing.lg),

              // Rien à remplir pour une réservation qui ne passera pas.
              if (!isSoldOut && block == null) ...[
                // FIX: Referral code — expandable, secondary border on focus
                ReferralCodeInput(
                  controller: _referralCodeController,
                  s: s,
                  initiallyExpanded: _referralInitiallyExpanded,
                ),
                const SizedBox(height: AppSpacing.lg),

                // Le retour : proposé seulement si une navette roule ce
                // soir-là, sinon la question n'a pas de réponse utile.
                if (episode != null && episode.returnPoints.isNotEmpty) ...[
                  ReturnPointField(
                    points: episode.returnPoints,
                    selectedId: _returnPointId,
                    answered: _returnAnswered,
                    isArabic: ref.watch(localeProvider) == AppLocale.ar,
                    strings: s,
                    enabled: !_isLoading,
                    onChoose: (id) => setState(() {
                      _returnPointId = id;
                      _returnAnswered = true;
                    }),
                  ),
                  if (_asksAddress(episode)) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ReturnAddressField(
                      controller: _returnAddressController,
                      strings: s,
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      s.returnAddressWhy,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textMuted),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _returnAnswered
                        ? s.returnPointChangeable
                        : s.returnPointRequired,
                    style: AppTypography.caption.copyWith(
                      color: _returnAnswered
                          ? AppColors.textMuted
                          : AppColors.accentInk,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // FIX: Terms checkbox — branded primary checkbox, scale bounce
                TermsCheckbox(
                  value: _agreedToTerms,
                  onChanged: (v) => setState(() => _agreedToTerms = v),
                  s: s,
                ),
              ],

              // La case « j'accepte » doit rester atteignable au-dessus de la
              // barre de confirmation, barre d'onglets comprise.
              SizedBox(height: 140 + MediaQuery.of(context).padding.bottom),
            ],
          ),
        ),

        // FIX: Sticky bottom bar — primary CTA, recap row, backgroundLight bg
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: BookingBottomBar(
            isLoading: _isLoading,
            isSoldOut: isSoldOut,
            // Deux conditions, pas une : la case des conditions, et le
            // choix du retour quand une navette roule ce soir-là.
            canConfirm:
                block == null && _agreedToTerms && _returnSettled(episode),
            onConfirm: () => _submitReservation(context),
            s: s,
            blockedLabel: blockTexts?.cta,
            onUnblock: block == null ? null : _wayOut(context, block),
          ),
        ),
      ],
    );
  }

  /// La sortie du blocage, s'il y en a une. Elle efface le refus du serveur :
  /// au retour (profil complété, place libérée), l'écran relit l'état au lieu
  /// de rester sur l'ancien refus.
  VoidCallback? _wayOut(BuildContext context, ReserveBlock block) {
    final go = reserveBlockWayOut(context, block);
    if (go == null) return null;
    return () {
      setState(() => _serverBlock = null);
      go();
    };
  }

  /// Un arrêt est choisi, un soir où la navette dépose chacun chez lui.
  bool _asksAddress(Episode? episode) =>
      (episode?.asksReturnAddress ?? false) && _returnPointId != null;

  /// La question du retour est-elle réglée ?
  ///
  /// Vraie d'office quand aucune navette ne roule : on ne bloque pas sur une
  /// question qu'on n'a pas posée.
  bool _returnSettled(Episode? episode) =>
      (episode?.returnPoints.isEmpty ?? true) || _returnAnswered;

  Future<void> _submitReservation(BuildContext context) async {
    final router = GoRouter.of(context);
    final analytics = ref.read(analyticsServiceProvider);
    final showId = int.parse(widget.showId);

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _serverBlock = null;
    });

    final showAsync = ref.read(showDetailProvider(showId));
    final show = showAsync.valueOrNull;
    final episode = show != null ? _resolveEpisode(show) : null;
    final episodeId = episode?.id;

    if (episodeId == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = ref.read(stringsProvider).unknownError;
      });
      return;
    }

    analytics.logReserveAttempt(showId: showId, seats: 1);

    try {
      final referralCode = _referralCodeController.text.trim();
      final reservation =
          await ref.read(myReservationsProvider.notifier).createReservation(
                episodeId: episodeId,
                referralCode: referralCode.isNotEmpty ? referralCode : null,
                returnPointId: _returnPointId,
                returnPointDetail: _asksAddress(episode)
                    ? _returnAddressController.text
                    : null,
                // La question n'a été posée que si une navette roule ce soir-là.
                returnPointAsked: episode?.returnPoints.isNotEmpty ?? false,
              );

      // Attribution consumed — clear both the in-memory and the persisted code
      // so a future organic reservation isn't wrongly attributed to the CP.
      ref.read(pendingReferralCodeProvider.notifier).state = null;
      ref.read(referralAttributionServiceProvider).clearStoredCode();

      if (!mounted) return;

      analytics.logReserveSuccess(
        showId: showId,
        reservationId: reservation.id,
        seats: 1,
      );

      // La place est demandée et enregistrée : c'est seulement maintenant
      // qu'une pub peut s'ouvrir sans risquer de faire perdre la réservation.
      // Elle passe avant l'écran de confirmation, et si elle n'est pas prête
      // en quelques secondes, on passe sans elle.
      await ref.read(adsServiceProvider).showAfterReservation();
      if (!mounted) return;

      router.go(Routes.reservationResult(reservation.id.toString()));
    } on ApiException catch (e) {
      final block = classifyReserveError(e);
      analytics.logReserveError(
        reason: block.reason.analyticsName,
        stage: 'server',
        showId: showId,
        episodeId: episodeId,
        statusCode: e.statusCode,
        errorCode: e.code,
        missingFields: block.missingFields,
      );
      _blockLog.loggedByServer(episodeId, block.reason);
      if (!mounted) return;
      _catchUpWith(block.reason, showId);
      final named = block.reason != ReserveBlockReason.network &&
          block.reason != ReserveBlockReason.unknown;
      setState(() {
        _isLoading = false;
        _serverBlock = named ? block : null;
        _errorMessage = named ? null : _getErrorMessage(e);
      });
    } catch (e) {
      analytics.logReserveError(
        reason: ReserveBlockReason.unknown.analyticsName,
        stage: 'server',
        showId: showId,
        episodeId: episodeId,
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = ref.read(stringsProvider).unknownError;
      });
    }
  }

  /// Le serveur savait quelque chose que l'app ignorait : on recharge ce qui
  /// lui a manqué, pour que la prochaine fois le blocage se voie AVANT l'appui.
  void _catchUpWith(ReserveBlockReason reason, int showId) {
    switch (reason) {
      case ReserveBlockReason.alreadyReserved:
      case ReserveBlockReason.rejected:
        ref.read(myReservationsProvider.notifier).refresh();
      case ReserveBlockReason.profileIncomplete:
        ref.read(loginAuthStateProvider.notifier).refreshUser();
      case ReserveBlockReason.soldOut:
      case ReserveBlockReason.unavailable:
        ref.invalidate(showDetailProvider(showId));
      default:
        break;
    }
  }

  /// Le message d'un refus que l'app ne sait pas nommer. Les refus nommés
  /// (déjà réservé, complet, profil…) passent par [classifyReserveError] : on
  /// ne devine plus d'après le texte du message.
  String _getErrorMessage(ApiException e) {
    final s = ref.read(stringsProvider);
    if (e.statusCode == 422) {
      if (e.errors != null && e.errors!.isNotEmpty) {
        final firstError = e.errors!.values.first;
        if (firstError is List && firstError.isNotEmpty) {
          return firstError.first.toString();
        }
      }
      return e.message;
    }
    // Centralized mapping: 401 → session expired, 429 → rate limit,
    // parse/5xx → generic, null statusCode → network, else server message.
    return e.userMessage(s);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Error Banner
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style:
                      AppTypography.bodySmall.copyWith(color: AppColors.error),
                ),
              ),
            ],
          ),
          const TutorialHowToLink(topic: TutorialTopic.reservationReferral),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Skeleton Loading
// ─────────────────────────────────────────────────────────────────────────────

class _ReserveSkeleton extends StatelessWidget {
  const _ReserveSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.backgroundGrey,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const SkeletonLoader(
                    width: 80, height: 80, borderRadius: AppSpacing.radiusMd),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonLoader.text(width: 80, height: 16),
                      const SizedBox(height: AppSpacing.xs),
                      SkeletonLoader.text(width: double.infinity, height: 20),
                      const SizedBox(height: AppSpacing.sm),
                      SkeletonLoader.text(width: 150, height: 14),
                      const SizedBox(height: AppSpacing.xs),
                      SkeletonLoader.text(width: 100, height: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SkeletonLoader.text(width: double.infinity, height: 50),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
