/// Centralized route constants for the app
/// Use these constants instead of hardcoding paths throughout the app
class Routes {
  Routes._(); // Private constructor to prevent instantiation

  // Auth flow (outside shell)
  static const splash = '/';
  static const language = '/language';
  static const authLanding = '/auth';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  // Tab roots (inside shell)
  static const home = '/home';
  static const browse = '/browse';
  static const myReservations = '/my-reservations';
  static const ticket = '/ticket';
  static const profile = '/profile';

  // Profile edit
  static const editProfile = '/profile/edit';

  // Notifications
  static const notifications = '/notifications';

  /// Support: the conversations, and one of them (opened from its push).
  static const support = '/support';
  static String supportChat(int id) => '/support/$id';

  // Loyalty
  static const loyalty = '/loyalty';

  // Rewards
  static const rewards = '/rewards';
  static const myRewards = '/my-rewards';

  /// La roue de la chance.
  static const wheel = '/wheel';

  /// « Prochaines émissions » : tous les tournages à venir, par jour.
  static const upcoming = '/upcoming';

  // Show routes (inside shell, independent of tabs)
  static const show = '/show';
  static String showDetail(String showId) => '/show/$showId';
  static String showReserve(String showId) => '/show/$showId/reserve';
  static String episodeReserve(String showId, String episodeId) =>
      '/show/$showId/episode/$episodeId/reserve';
  static String showSoldOut(String showId) => '/show/$showId/sold-out';

  // Reservation routes (inside shell, independent of tabs)
  static const reservation = '/reservation';
  static String reservationDetail(String reservationId) =>
      '/reservation/$reservationId';

  // Full screen routes (outside shell)
  static const reservationSuccess = '/reservation-success';
  static String reservationResult(String reservationId) =>
      '/reservation-result/$reservationId';
  static const error = '/error';

  // Phone OTP verification (full screen, outside shell)
  static const phoneVerification = '/phone-verify';

  // Staff check-in (full screen, outside shell — staff/admin only)
  static const staffCheckIn = '/staff/check-in';
  static const staffCasting = '/staff/casting';
  static const onSiteRegistration = '/staff/on-site-registration';
  static const returnManifest = '/staff/return-manifest';
  static const staffAttendees = '/staff/attendees';
  static const casting = '/casting';

  // Legal / participation conditions (full screen, outside shell — public)
  static const rules = '/rules';

  // How it works / Comment ça marche (full screen, outside shell — public)
  static const howItWorks = '/how-it-works';

  // Mode Chargé Public (full-screen space, outside shell — CP only)
  static const chargePublic = '/charge-public';

  /// « Ma paie » du staff payé (superviseur, chauffeur de salle, technique).
  static const staffPay = '/staff-pay';

  /// « Ma caisse » : les dépenses de Hamza (rôle « Saisie des dépenses »).
  static const expenses = '/expenses';

  /// Une dépense à saisir ou à corriger (`extra` : ExpenseFormArgs).
  static const expenseForm = '/expenses/form';

  // Referral / Parrainage
  static const referralStats = '/referral-stats';
  static const referralLinks = '/referral-links';
  static String referralLanding(String token) => '/r/$token';
}
