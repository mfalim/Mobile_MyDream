class WeddingEvent {
  const WeddingEvent({
    required this.id,
    required this.name,
    required this.type,
    required this.date,
    required this.guestCount,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.bookingStatus,
    required this.vendors,
  });

  final String id;
  final String name;
  final String type;
  final DateTime date;
  final int guestCount;
  final String startTime;
  final String endTime;
  final WeddingEventStatus status;
  final String bookingStatus;
  final List<WeddingVendorSchedule> vendors;
}

enum WeddingEventStatus { upcoming, ongoing, completed }

class WeddingVendorSchedule {
  const WeddingVendorSchedule({
    required this.name,
    required this.category,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  final String name;
  final String category;
  final String startTime;
  final String endTime;
  final String status;
}
