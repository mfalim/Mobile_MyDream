import '../../domain/entities/wedding_event.dart';

/// Contoh booking lokal untuk prototype; belum terhubung ke API MyDream.
class WeddingEventsMockDatasource {
  List<WeddingEvent> fetch() => [
        WeddingEvent(
          id: 'event-upcoming',
          name: 'Pernikahan Clarissa & Adrian',
          type: 'Pernikahan',
          date: DateTime(2027, 2, 14),
          guestCount: 350,
          startTime: '16:00',
          endTime: '22:00',
          status: WeddingEventStatus.upcoming,
          bookingStatus: 'Booking Disetujui Admin',
          vendors: [
            WeddingVendorSchedule(
              name: 'The Glasshouse Cliff Sanctuary',
              category: 'Venue',
              startTime: '15:00',
              endTime: '23:00',
              status: 'Siap / Terjadwal',
            ),
            WeddingVendorSchedule(
              name: 'Sora Visual Stories',
              category: 'Photography',
              startTime: '15:30',
              endTime: '22:00',
              status: 'Menunggu Jadwal',
            ),
          ],
        ),
        WeddingEvent(
          id: 'event-ongoing',
          name: 'Lamaran Clarissa & Adrian',
          type: 'Lamaran',
          date: DateTime(2026, 11, 22),
          guestCount: 80,
          startTime: '10:00',
          endTime: '13:00',
          status: WeddingEventStatus.ongoing,
          bookingStatus: 'Booking Disetujui Admin',
          vendors: [
            WeddingVendorSchedule(
              name: 'Maison de L\u0027Amour Bridal',
              category: 'Bridal & Gown',
              startTime: '09:00',
              endTime: '13:00',
              status: 'Siap / Terjadwal',
            ),
          ],
        ),
        WeddingEvent(
          id: 'event-completed',
          name: 'Engagement Clarissa & Adrian',
          type: 'Engagement',
          date: DateTime(2026, 10, 24),
          guestCount: 45,
          startTime: '17:00',
          endTime: '21:00',
          status: WeddingEventStatus.completed,
          bookingStatus: 'Booking Disetujui Admin',
          vendors: [
            WeddingVendorSchedule(
              name: 'Vivaldi Floral & Scenery',
              category: 'Decoration',
              startTime: '14:00',
              endTime: '21:00',
              status: 'Selesai',
            ),
            WeddingVendorSchedule(
              name: 'Sora Visual Stories',
              category: 'Photography',
              startTime: '16:00',
              endTime: '21:00',
              status: 'Selesai',
            ),
          ],
        ),
      ];
}
