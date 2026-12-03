import 'package:w51/core/utils/formatters.dart';
import 'package:w51/core/utils/json_helpers.dart';

class ClientPaymentRecord {
  const ClientPaymentRecord({
    required this.id,
    required this.type,
    required this.amount,
    required this.method,
    required this.status,
    this.transactionStatus,
    this.midtransOrderId,
    this.bankInfo,
    this.proofPath,
    this.adminNote,
    this.createdAt,
    this.verifiedAt,
  });

  final int id;
  final String type; // dp, full, remaining
  final int amount;
  final String method; // midtrans, bank_transfer, cash, edc
  final String status; // initiated, pending, verified, rejected
  final String? transactionStatus;
  final String? midtransOrderId;
  final String? bankInfo;
  final String? proofPath;
  final String? adminNote;
  final DateTime? createdAt;
  final DateTime? verifiedAt;

  String get typeLabel => switch (type) {
        'dp' => 'Down Payment (DP)',
        'full' => 'Pelunasan Penuh (100%)',
        'remaining' => 'Pelunasan Sisa',
        _ => type.toUpperCase(),
      };

  String get methodLabel => switch (method) {
        'bank_transfer' => 'Transfer Bank',
        'cash' => 'Tunai Kantor WO',
        'edc' => 'Debit / QRIS Kantor WO',
        'midtrans' => 'Midtrans',
        _ => bankInfo ?? method.toUpperCase(),
      };

  String get statusLabel => switch (status) {
        'verified' => 'Terverifikasi',
        'pending' => 'Menunggu Verifikasi',
        'initiated' => 'Menunggu Pembayaran',
        'rejected' => 'Ditolak / Kedaluwarsa',
        _ => status,
      };

  factory ClientPaymentRecord.fromJson(Map<String, dynamic> json) {
    return ClientPaymentRecord(
      id: jsonInt(json['id']) ?? 0,
      type: jsonString(json['type']) ?? 'dp',
      amount: jsonInt(json['amount']) ?? 0,
      method: jsonString(json['method']) ?? 'midtrans',
      status: jsonString(json['status']) ?? 'pending',
      transactionStatus: jsonString(json['transaction_status']),
      midtransOrderId: jsonString(json['midtrans_order_id']),
      bankInfo: jsonString(json['bank_info']),
      proofPath: jsonString(json['proof_path']),
      adminNote: jsonString(json['admin_note']),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse('${json['created_at']}')
          : null,
      verifiedAt: json['verified_at'] != null
          ? DateTime.tryParse('${json['verified_at']}')
          : null,
    );
  }
}

class ClientScheduleItem {
  const ClientScheduleItem({
    required this.id,
    required this.activity,
    required this.status,
    this.vendorId,
    this.vendorName,
    this.vendorCategory,
    this.startTime,
    this.endTime,
    this.scheduleDate,
    this.dayNumber = 1,
    this.isOvernight = false,
    this.serverTimeRangeLabel,
    this.location,
    this.notes,
    this.picMemberName,
    this.picMemberCallSign,
  });

  final int id;
  final String activity;
  final String status; // pending, approved, rejected
  final int? vendorId;
  final String? vendorName;
  final String? vendorCategory;
  final String? startTime;
  final String? endTime;
  final String? scheduleDate;
  final int dayNumber;
  final bool isOvernight;
  final String? serverTimeRangeLabel;
  final String? location;
  final String? notes;
  final String? picMemberName;
  final String? picMemberCallSign;

  String get timeRangeLabel {
    if (serverTimeRangeLabel != null &&
        serverTimeRangeLabel!.trim().isNotEmpty) {
      final raw = serverTimeRangeLabel!.trim();
      if (raw.contains('WIB') || raw.contains('WITA') || raw.contains('WIT')) {
        return raw;
      }
      return '$raw WIB';
    }
    final start = _extractTime(startTime);
    final end = _extractTime(endTime);
    if (start != null && end != null) {
      return isOvernight ? '$start – $end (+1 hari) WIB' : '$start – $end WIB';
    }
    if (start != null) return '$start WIB';
    return 'Waktu diatur Admin';
  }

  String get statusLabel => switch (status) {
        'approved' => 'Siap / Terjadwal',
        'rejected' => 'Perlu Penyesuaian',
        _ => 'Menunggu Konfirmasi',
      };

  static String? _extractTime(String? raw) {
    final formatted = formatTimeString(raw);
    return formatted.isEmpty ? null : formatted;
  }

  factory ClientScheduleItem.fromJson(Map<String, dynamic> json) {
    final vendor = json['vendor'] is Map
        ? Map<String, dynamic>.from(json['vendor'] as Map)
        : null;
    final category = vendor != null && vendor['category'] is Map
        ? Map<String, dynamic>.from(vendor['category'] as Map)
        : null;
    final member = json['member'] is Map
        ? Map<String, dynamic>.from(json['member'] as Map)
        : null;

    return ClientScheduleItem(
      id: jsonInt(json['id']) ?? 0,
      activity: jsonString(json['activity']) ??
          jsonString(vendor?['name']) ??
          'Aktivitas Acara',
      status: jsonString(json['status']) ?? 'pending',
      vendorId: jsonInt(json['vendor_id']) ?? jsonInt(vendor?['id']),
      vendorName: jsonString(vendor?['name']),
      vendorCategory: jsonString(category?['name']),
      startTime: jsonString(json['start_time']),
      endTime: jsonString(json['end_time']),
      scheduleDate: jsonString(json['schedule_date']),
      dayNumber: (jsonInt(json['day_number']) ?? 1).clamp(1, 365),
      isOvernight: jsonBool(json['is_overnight']),
      serverTimeRangeLabel: jsonString(json['time_range_label']),
      location: jsonString(json['location']),
      notes: jsonString(json['notes']),
      picMemberName: jsonString(member?['name']),
      picMemberCallSign: jsonString(member?['call_sign']),
    );
  }
}

class ClientEventCrew {
  const ClientEventCrew({
    required this.id,
    required this.memberName,
    required this.role,
    required this.status,
    this.callSign,
    this.division,
    this.position,
    this.notes,
  });

  final int id;
  final String memberName;
  final String role;
  final String status;
  final String? callSign;
  final String? division;
  final String? position;
  final String? notes;

  bool get isCoordinator {
    final normalized = role.trim().toLowerCase();
    return normalized == 'lead coordinator' || normalized == 'koordinator utama';
  }

  factory ClientEventCrew.fromJson(Map<String, dynamic> json) {
    final member = json['member'] is Map
        ? Map<String, dynamic>.from(json['member'] as Map)
        : null;
    final rawDiv = member?['division'];
    final rawPos = member?['position'];
    return ClientEventCrew(
      id: jsonInt(json['id']) ?? 0,
      memberName: jsonString(member?['name']) ?? 'Kru MyDream',
      role: jsonString(json['role']) ?? 'Crew',
      status: jsonString(json['status']) ?? 'assigned',
      callSign: jsonString(member?['call_sign']),
      division: rawDiv is Map ? jsonString(rawDiv['name']) : jsonString(rawDiv),
      position: rawPos is Map ? jsonString(rawPos['name']) : jsonString(rawPos),
      notes: jsonString(json['notes']),
    );
  }
}

class ClientEventItem {
  const ClientEventItem({
    required this.id,
    required this.bookingId,
    required this.name,
    required this.eventType,
    required this.status,
    required this.guestCount,
    this.eventDate,
    this.endDate,
    this.durationDays = 1,
    this.dateLabel,
    this.startTime,
    this.endTime,
    this.packageName,
    this.invoiceNumber,
    this.bookingStatus,
    this.venueName,
    this.venueAddress,
    this.venueCity,
    this.venueProvince,
    this.venueMaps,
    this.notes,
    this.schedules = const [],
    this.crew = const [],
    this.hasReview = false,
    this.reviewRating,
    this.reviewExcerpt,
    this.reviewContent,
  });

  final int id;
  final int bookingId;
  final String name;
  final String eventType;
  final String status; // pending, upcoming, ongoing, completed, cancelled
  final int guestCount;
  final DateTime? eventDate;
  final DateTime? endDate;
  final int durationDays;
  final String? dateLabel;
  final String? startTime;
  final String? endTime;
  final String? packageName;
  final String? invoiceNumber;
  final String? bookingStatus;
  final String? venueName;
  final String? venueAddress;
  final String? venueCity;
  final String? venueProvince;
  final String? venueMaps;
  final String? notes;
  final List<ClientScheduleItem> schedules;
  final List<ClientEventCrew> crew;
  final bool hasReview;
  final int? reviewRating;
  final String? reviewExcerpt;
  final String? reviewContent;

  bool get isCompleted => status == 'completed';
  bool get isMultiDay => durationDays > 1;

  String get resolvedDateLabel {
    if (dateLabel != null && dateLabel!.trim().isNotEmpty) {
      return dateLabel!.trim();
    }
    if (eventDate == null) return 'Tanggal belum ditentukan';
    if (isMultiDay) return formatDateRangeId(eventDate!, endDate);
    return formatDateId(eventDate!);
  }

  String get shortDateLabel {
    if (eventDate == null) return '';
    if (isMultiDay) return formatDateRangeId(eventDate!, endDate);
    return formatDateShortId(eventDate!);
  }

  List<DateTime> get allDates {
    final start = eventDate;
    if (start == null) return const [];
    final s = DateTime(start.year, start.month, start.day);
    final eRaw = endDate ?? s;
    final e = DateTime(eRaw.year, eRaw.month, eRaw.day);
    if (!e.isAfter(s)) return [s];
    final count = (e.difference(s).inDays + 1).clamp(1, 60);
    return [for (var i = 0; i < count; i++) s.add(Duration(days: i))];
  }

  static DateTime? _parseDateOnly(dynamic raw) {
    if (raw == null) return null;
    final str = '$raw'.trim();
    if (str.isEmpty) return null;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(str);
    if (match != null) {
      return DateTime(
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      );
    }
    return DateTime.tryParse(str);
  }

  int get approvedScheduleCount =>
      schedules.where((s) => s.status == 'approved').length;

  int get pendingScheduleCount =>
      schedules.where((s) => s.status == 'pending').length;

  int get rejectedScheduleCount =>
      schedules.where((s) => s.status == 'rejected').length;

  String? get timeRangeLabel {
    final s = ClientScheduleItem._extractTime(startTime);
    final e = ClientScheduleItem._extractTime(endTime);
    if (s != null && e != null) return '$s – $e WIB';
    if (s != null) return '$s WIB';
    return null;
  }

  String get fullVenueLabel => [
        if (venueName != null && venueName!.trim().isNotEmpty) venueName!.trim(),
        if (venueCity != null && venueCity!.trim().isNotEmpty) venueCity!.trim(),
        if (venueProvince != null && venueProvince!.trim().isNotEmpty)
          venueProvince!.trim(),
      ].join(', ');

  String? get bookingStatusLabel => switch (bookingStatus) {
        'approved' => 'Booking Disetujui',
        'rejected' => 'Booking Ditolak',
        'pending' => 'Menunggu Persetujuan Admin',
        _ => null,
      };

  String get statusLabel => switch (status) {
        'completed' => 'Selesai Dilaksanakan',
        'ongoing' => 'Sedang Berlangsung',
        'upcoming' => 'Akan Datang',
        'cancelled' => 'Dibatalkan',
        _ => 'Menunggu Konfirmasi',
      };

  factory ClientEventItem.fromJson(Map<String, dynamic> json) {
    final schedulesRaw =
        json['schedules'] is List ? json['schedules'] as List : const [];
    final crewRaw = json['event_members'] is List
        ? json['event_members'] as List
        : const [];
    final bookingMap = json['booking'] is Map
        ? Map<String, dynamic>.from(json['booking'] as Map)
        : null;
    final reviewMap = json['review'] is Map
        ? Map<String, dynamic>.from(json['review'] as Map)
        : null;

    final parsedStart = _parseDateOnly(json['event_date']);
    final parsedEnd = _parseDateOnly(json['end_date']) ?? parsedStart;
    final computedDays = (parsedStart != null && parsedEnd != null && !parsedEnd.isBefore(parsedStart))
        ? parsedEnd.difference(parsedStart).inDays + 1
        : 1;
    final durationDays = (jsonInt(json['duration_days']) ?? computedDays).clamp(1, 365);

    return ClientEventItem(
      id: jsonInt(json['id']) ?? 0,
      bookingId: jsonInt(json['booking_id']) ?? jsonInt(bookingMap?['id']) ?? 0,
      name: jsonString(json['name']) ?? 'Acara Pernikahan',
      eventType: jsonString(json['event_type']) ?? 'wedding',
      status: jsonString(json['status']) ?? 'upcoming',
      guestCount: jsonInt(json['guest_count']) ?? 0,
      eventDate: parsedStart,
      endDate: parsedEnd,
      durationDays: durationDays,
      dateLabel: jsonString(json['date_label']),
      startTime: jsonString(json['start_time']),
      endTime: jsonString(json['end_time']),
      packageName: jsonNameOf(json['package']) ??
          jsonNameOf(bookingMap?['package']),
      invoiceNumber: jsonString(bookingMap?['invoice_number']),
      bookingStatus: jsonString(bookingMap?['status']),
      venueName: jsonString(bookingMap?['venue_name']),
      venueAddress: jsonString(bookingMap?['venue_address']),
      venueCity: jsonString(bookingMap?['venue_city']),
      venueProvince: jsonString(bookingMap?['venue_province']),
      venueMaps: jsonString(bookingMap?['venue_maps']),
      notes: jsonString(json['notes']),
      schedules: [
        for (final item in schedulesRaw.whereType<Map>())
          ClientScheduleItem.fromJson(Map<String, dynamic>.from(item)),
      ],
      crew: [
        for (final item in crewRaw.whereType<Map>())
          ClientEventCrew.fromJson(Map<String, dynamic>.from(item)),
      ],
      hasReview: json['has_review'] == true || reviewMap != null,
      reviewRating: jsonInt(reviewMap?['rating']),
      reviewExcerpt: jsonString(reviewMap?['excerpt']),
      reviewContent: jsonString(reviewMap?['content']),
    );
  }
}
