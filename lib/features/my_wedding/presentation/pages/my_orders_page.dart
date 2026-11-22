import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:w51/app/router/route_names.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/app/theme/app_spacing.dart';
import 'package:w51/core/widgets/badge_pill.dart';
import 'package:w51/features/my_wedding/data/datasources/wedding_events_mock_datasource.dart';
import 'package:w51/features/my_wedding/domain/entities/wedding_event.dart';

class MyOrdersPage extends StatelessWidget {
  const MyOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final events = WeddingEventsMockDatasource().fetch();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Event Saya'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(text: 'Mendatang'),
              Tab(text: 'Sedang Berlangsung'),
              Tab(text: 'Selesai'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final status in WeddingEventStatus.values)
              _EventList(
                events: events.where((e) => e.status == status).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _EventList extends StatelessWidget {
  const _EventList({required this.events});

  final List<WeddingEvent> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_busy_outlined,
                  size: 44, color: AppColors.textSecondary),
              SizedBox(height: 12),
              Text('Belum ada event pada halaman ini.',
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: events.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) => _EventCard(event: events[index]),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});
  final WeddingEvent event;

  @override
  Widget build(BuildContext context) {
    final completed = event.status == WeddingEventStatus.completed;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.favorite_border, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(event.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 6),
                BadgePill(event.bookingStatus,
                    background: AppColors.surfaceTint,
                    foreground: AppColors.primary,
                    icon: Icons.check_circle_outline),
              ])),
        ]),
        const SizedBox(height: 16),
        const Text('INFORMASI ACARA',
            style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1)),
        const SizedBox(height: 8),
        _InfoLine(
            icon: Icons.event_outlined,
            label: 'Jenis acara',
            value: event.type),
        _InfoLine(
            icon: Icons.calendar_today_outlined,
            label: 'Tanggal',
            value: _dateLabel(event.date)),
        _InfoLine(
            icon: Icons.groups_outlined,
            label: 'Jumlah tamu',
            value: '${event.guestCount} orang'),
        _InfoLine(
            icon: Icons.schedule_outlined,
            label: 'Waktu',
            value: '${event.startTime} – ${event.endTime}'),
        const Divider(height: 24),
        const Text('DAFTAR VENDOR & JADWAL',
            style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1)),
        const SizedBox(height: 8),
        for (final vendor in event.vendors) ...[
          _VendorLine(vendor: vendor),
          if (vendor != event.vendors.last) const Divider(height: 16),
        ],
        if (completed) ...[
          const SizedBox(height: 12),
          SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () =>
                    context.push(AppRoutes.orderReviewPath(event.id)),
                icon: const Icon(Icons.rate_review_outlined),
                label: const Text('Buat Ulasan'),
              )),
        ],
      ]),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(
      {required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
              child: Text(label,
                  style: const TextStyle(color: AppColors.textSecondary))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}

class _VendorLine extends StatelessWidget {
  const _VendorLine({required this.vendor});
  final WeddingVendorSchedule vendor;

  @override
  Widget build(BuildContext context) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.storefront_outlined,
            size: 19, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(vendor.name,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('${vendor.category} · ${vendor.startTime}–${vendor.endTime}',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 5),
          BadgePill(vendor.status,
              background: AppColors.surfaceTint, foreground: AppColors.primary),
        ])),
      ]);
}

String _dateLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des'
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
