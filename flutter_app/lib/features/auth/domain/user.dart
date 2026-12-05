import 'package:aji_tfarraj/features/badges/domain/badge.dart';

/// User model for authentication
class User {
  final int id;
  final String name;
  final String email;
  final String? firstName;
  final String? lastName;
  final String? cityName;
  final String? district;
  final String? avatarUrl;
  final bool profileComplete;
  final List<String> missingProfileFields;
  final String? phoneCountryCode;
  final String? phoneNumber;
  final DateTime? phoneVerifiedAt;
  final DateTime? dateOfBirth;

  /// 'male' | 'female' (null if not set yet)
  final String? gender;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// User role: 'client' | 'staff' | 'admin' (null treated as 'client')
  final String? role;

  /// Unique 8-char referral code for this user
  final String? referralCode;

  /// Backend `is_charge_public` — already combines role `charge_public` OR the
  /// admin-set capability. Drives whether to offer "Mode Chargé Public".
  final bool chargePublicEnabled;

  /// Backend `staff_pay` — un poste payé du staff (superviseur des chargés
  /// publics, chauffeur de salle, équipe technique) : « Ma paie » et le
  /// retrait Wafacash.
  final bool staffPay;

  /// Backend `expenses` — le rôle « Saisie des dépenses » (Hamza) : sa
  /// caisse et ses dépenses dans l'app.
  final bool expenses;

  /// Gamification badges (attendance always present; charge_public/staff optional).
  final UserBadges? badges;

  /// Optional social accounts, for collaborations and castings. Stored as the
  /// bare username (or a Facebook numeric id), never as a link.
  final String? instagram;
  final String? tiktok;
  final String? snapchat;
  final String? facebook;

  /// Présences et absences : le bonus présence, la priorité réduite après
  /// deux absences. Null sur un vieux serveur.
  final UserReliability? reliability;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.firstName,
    this.lastName,
    this.cityName,
    this.district,
    this.avatarUrl,
    this.profileComplete = true,
    this.missingProfileFields = const [],
    this.phoneCountryCode,
    this.phoneNumber,
    this.phoneVerifiedAt,
    this.dateOfBirth,
    this.gender,
    required this.createdAt,
    required this.updatedAt,
    this.role,
    this.referralCode,
    this.chargePublicEnabled = false,
    this.staffPay = false,
    this.expenses = false,
    this.badges,
    this.instagram,
    this.tiktok,
    this.snapchat,
    this.facebook,
    this.reliability,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    DateTime? phoneVerifiedAt;
    final rawPhoneVerified = json['phone_verified_at'] as String?;
    if (rawPhoneVerified != null) {
      try {
        phoneVerifiedAt = DateTime.parse(rawPhoneVerified).toUtc();
      } catch (_) {}
    }
    return User(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      firstName: json['first_name'] as String?,
      lastName: json['last_name'] as String?,
      cityName: json['city_name'] as String?,
      district: json['district'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      profileComplete: json['profile_complete'] as bool? ?? true,
      missingProfileFields: (json['missing_profile_fields'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      phoneCountryCode: json['phone_country_code'] as String?,
      phoneNumber: json['phone_number'] as String?,
      phoneVerifiedAt: phoneVerifiedAt,
      dateOfBirth: json['birthday'] != null
          ? DateTime.tryParse(json['birthday'] as String)
          : null,
      gender: json['gender'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      role: json['role'] as String?,
      referralCode: json['referral_code'] as String?,
      chargePublicEnabled: json['is_charge_public'] as bool? ?? false,
      staffPay: json['staff_pay'] as bool? ?? false,
      expenses: json['expenses'] as bool? ?? false,
      instagram: json['instagram'] as String?,
      tiktok: json['tiktok'] as String?,
      snapchat: json['snapchat'] as String?,
      facebook: json['facebook'] as String?,
      badges: json['badges'] is Map<String, dynamic>
          ? UserBadges.fromJson(json['badges'] as Map<String, dynamic>)
          : null,
      reliability: UserReliability.fromJson(json['reliability']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'city_name': cityName,
      'district': district,
      'avatar_url': avatarUrl,
      'profile_complete': profileComplete,
      'missing_profile_fields': missingProfileFields,
      'phone_country_code': phoneCountryCode,
      'phone_number': phoneNumber,
      'instagram': instagram,
      'tiktok': tiktok,
      'snapchat': snapchat,
      'facebook': facebook,
      'phone_verified_at': phoneVerifiedAt?.toIso8601String(),
      'birthday': dateOfBirth?.toIso8601String().split('T').first,
      'gender': gender,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'role': role,
      'referral_code': referralCode,
      'is_charge_public': chargePublicEnabled,
      'staff_pay': staffPay,
      'expenses': expenses,
      'badges': badges?.toJson(),
      'reliability': reliability?.toJson(),
    };
  }

  User copyWith({
    String? instagram,
    String? tiktok,
    String? snapchat,
    String? facebook,
    int? id,
    String? name,
    String? email,
    String? firstName,
    String? lastName,
    String? cityName,
    String? district,
    String? avatarUrl,
    bool? profileComplete,
    List<String>? missingProfileFields,
    String? phoneCountryCode,
    String? phoneNumber,
    DateTime? phoneVerifiedAt,
    DateTime? dateOfBirth,
    String? gender,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? role,
    String? referralCode,
    bool? chargePublicEnabled,
    bool? staffPay,
    bool? expenses,
    UserBadges? badges,
    UserReliability? reliability,
    bool clearAvatar = false,
    bool clearPhoneVerification = false,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      cityName: cityName ?? this.cityName,
      district: district ?? this.district,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      profileComplete: profileComplete ?? this.profileComplete,
      missingProfileFields: missingProfileFields ?? this.missingProfileFields,
      phoneCountryCode: phoneCountryCode ?? this.phoneCountryCode,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      phoneVerifiedAt: clearPhoneVerification
          ? null
          : (phoneVerifiedAt ?? this.phoneVerifiedAt),
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      role: role ?? this.role,
      referralCode: referralCode ?? this.referralCode,
      chargePublicEnabled: chargePublicEnabled ?? this.chargePublicEnabled,
      staffPay: staffPay ?? this.staffPay,
      expenses: expenses ?? this.expenses,
      badges: badges ?? this.badges,
      instagram: instagram ?? this.instagram,
      tiktok: tiktok ?? this.tiktok,
      snapchat: snapchat ?? this.snapchat,
      facebook: facebook ?? this.facebook,
      reliability: reliability ?? this.reliability,
    );
  }

  /// Whether the phone number has been verified
  bool get isPhoneVerified => phoneVerifiedAt != null;

  bool get isStaff => role == 'staff';
  bool get isAdmin => role == 'admin';
  bool get isStaffOrAdmin => role == 'staff' || role == 'admin';

  /// Check-in-only account used at the door.
  bool get isScanner => role == 'scanner';

  /// Who may open an account for someone at the door (on-site registration).
  /// Mirrors the API's `role:staff,admin,scanner` guard — scanners are the
  /// people physically at the entrance, so they need it most.
  bool get canRegisterOnSite => isStaffOrAdmin || isScanner;

  /// Chargé public by role only.
  bool get isChargePublic => role == 'charge_public';

  /// Whether "Mode Chargé Public" should be offered. Backend `is_charge_public`
  /// already combines the role and the admin-set capability, so a staff member
  /// flagged as charge public qualifies too.
  bool get canUseChargePublicMode => chargePublicEnabled || isChargePublic;

  /// Who can see the parrain "how to earn" guide + referral earning tools.
  bool get isReferrerOrStaff => canUseChargePublicMode || isStaffOrAdmin;

  /// Display name: first + last if available, otherwise full name
  String get displayName {
    if (firstName != null && lastName != null) {
      return '$firstName $lastName'.trim();
    }
    return name;
  }
}

/// Ce que la règle de présence dit de la personne (`reliability` de
/// /auth/me) : des points bonus à chaque présence, la priorité réduite après
/// [absencesLimit] absences sans prévenir, rendue dès qu'elle revient.
class UserReliability {
  const UserReliability({
    this.priorityReduced = false,
    this.absences = 0,
    this.absencesLimit = 2,
    this.presenceBonus = 0,
  });

  final bool priorityReduced;

  /// Absences qui comptent : récentes, et depuis sa dernière présence.
  final int absences;
  final int absencesLimit;
  final int presenceBonus;

  static UserReliability? fromJson(Object? json) {
    if (json is! Map) return null;
    int number(Object? v, int fallback) => v is num ? v.toInt() : fallback;
    return UserReliability(
      priorityReduced: json['priority_reduced'] == true,
      absences: number(json['absences'], 0),
      absencesLimit: number(json['absences_limit'], 2),
      presenceBonus: number(json['presence_bonus'], 0),
    );
  }

  Map<String, dynamic> toJson() => {
        'priority_reduced': priorityReduced,
        'absences': absences,
        'absences_limit': absencesLimit,
        'presence_bonus': presenceBonus,
      };
}

/// Authentication response containing token, expiry, and user
class AuthResponse {
  final String token;
  final User user;

  /// UTC expiry from the server's `expires_at` field (null if backend omits it)
  final DateTime? expiresAt;

  AuthResponse({
    required this.token,
    required this.user,
    this.expiresAt,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    DateTime? expiresAt;
    final raw = json['expires_at'] as String?;
    if (raw != null) {
      try {
        expiresAt = DateTime.parse(raw).toUtc();
      } catch (_) {}
    }
    return AuthResponse(
      token: json['token'] as String,
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      expiresAt: expiresAt,
    );
  }
}
