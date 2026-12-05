/// « Je viens / Je ne viens plus », as the server sends it under `attendance`
/// on a reservation (and on the ticket's reservation).
///
/// - `can_confirm`: « Je viens » can be said now — a confirmed seat from the
///   day before, or a seat offered from the waiting list;
/// - `confirmed_at`: already said, for a confirmed seat;
/// - `confirm_opens_at`: from when (a confirmed seat only);
/// - `seat_offered`: a seat was freed and offered to them from the waiting
///   list, the team still has to approve it;
/// - `shuttle`: the shuttle the reminders mention.
///
/// « Je ne viens plus » is the cancellation (POST /cancel): it frees the seat
/// for the waiting list. An older server sends nothing: then there is nothing
/// to show, and the screens stay as they were.
class ReservationAttendance {
  const ReservationAttendance({
    this.canConfirm = false,
    this.confirmedAt,
    this.confirmOpensAt,
    this.seatOffered = false,
    this.shuttle,
  });

  final bool canConfirm;
  final DateTime? confirmedAt;
  final DateTime? confirmOpensAt;
  final bool seatOffered;
  final ShuttleInfo? shuttle;

  bool get isConfirmed => confirmedAt != null;

  static ReservationAttendance? fromJson(Object? json) {
    if (json is! Map) return null;
    return ReservationAttendance(
      canConfirm: json['can_confirm'] == true,
      confirmedAt: _date(json['confirmed_at']),
      confirmOpensAt: _date(json['confirm_opens_at']),
      seatOffered: json['seat_offered'] == true,
      shuttle: ShuttleInfo.fromJson(json['shuttle']),
    );
  }

  Map<String, dynamic> toJson() => {
        'can_confirm': canConfirm,
        'confirmed_at': confirmedAt?.toIso8601String(),
        'confirm_opens_at': confirmOpensAt?.toIso8601String(),
        'seat_offered': seatOffered,
        'shuttle': shuttle?.toJson(),
      };
}

/// The shuttle, by the server's rule: the way there when the recording has a
/// pickup point (and they don't come straight to the studio), the stop they
/// chose for the way back.
class ShuttleInfo {
  const ShuttleInfo({
    this.pickupPoint,
    this.pickupPointAr,
    this.pickupAt,
    this.returnPoint,
    this.returnPointAr,
  });

  final String? pickupPoint;
  final String? pickupPointAr;
  final DateTime? pickupAt;
  final String? returnPoint;
  final String? returnPointAr;

  bool get hasPickup => (pickupPoint ?? '').isNotEmpty;
  bool get hasReturn => (returnPoint ?? '').isNotEmpty;

  String? pickupName(bool isAr) =>
      isAr && (pickupPointAr ?? '').isNotEmpty ? pickupPointAr : pickupPoint;

  String? returnName(bool isAr) =>
      isAr && (returnPointAr ?? '').isNotEmpty ? returnPointAr : returnPoint;

  static ShuttleInfo? fromJson(Object? json) {
    if (json is! Map) return null;
    final info = ShuttleInfo(
      pickupPoint: _text(json['pickup_point']),
      pickupPointAr: _text(json['pickup_point_ar']),
      pickupAt: _date(json['pickup_at']),
      returnPoint: _text(json['return_point']),
      returnPointAr: _text(json['return_point_ar']),
    );
    return info.hasPickup || info.hasReturn ? info : null;
  }

  Map<String, dynamic> toJson() => {
        'pickup_point': pickupPoint,
        'pickup_point_ar': pickupPointAr,
        'pickup_at': pickupAt?.toIso8601String(),
        'return_point': returnPoint,
        'return_point_ar': returnPointAr,
      };
}

DateTime? _date(Object? value) =>
    value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;

String? _text(Object? value) {
  if (value is! String) return null;
  final t = value.trim();
  return t.isEmpty ? null : t;
}
