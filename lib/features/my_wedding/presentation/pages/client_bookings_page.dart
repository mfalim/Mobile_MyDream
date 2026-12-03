import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:w51/app/router/route_names.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/app/theme/app_radius.dart';
import 'package:w51/app/theme/app_spacing.dart';
import 'package:w51/app/theme/app_typography.dart';
import 'package:w51/core/errors/app_exceptions.dart';
import 'package:w51/core/utils/formatters.dart';
import 'package:w51/core/widgets/empty_state.dart';
import 'package:w51/core/widgets/error_state.dart';
import 'package:w51/features/payment/domain/entities/client_booking_summary.dart';
import 'package:w51/features/payment/presentation/providers/payments_provider.dart';

class ClientBookingsPage extends ConsumerStatefulWidget {
  const ClientBookingsPage({super.key});

  @override
  ConsumerState<ClientBookingsPage> createState() => _ClientBookingsPageState();
}

class _ClientBookingsPageState extends ConsumerState<ClientBookingsPage> {
  String _filter = 'all'; // all, unpaid, paid, rejected
  int? _payingBookingId;

  Future<void> _refresh() async {
    ref.invalidate(clientBookingsProvider);
    await ref.read(clientBookingsProvider.future);
  }

  Future<void> _payBooking(ClientBookingSummary b) async {
    if (_payingBookingId != null) return;
    setState(() => _payingBookingId = b.id);

    final scheme = b.isDpPaid ? 'remaining' : 'dp';
    final repo = ref.read(paymentsRepositoryProvider);

    try {
      final session = await repo.initiateMidtransForBooking(
        bookingId: b.id,
        scheme: scheme,
      );
      final uri = Uri.parse(session.redirectUrl);
      var launched = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      if (mounted) {
        await _refresh();
      }
    } on ValidationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyiapkan pembayaran Midtrans.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _payingBookingId = null);
    }
  }

  void _showTransactionsSheet(ClientBookingSummary booking) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _BookingTransactionsSheet(booking: booking),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(clientBookingsProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text('Riwayat Pembelian', style: AppTypography.heading(20)),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Segarkan',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: bookingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ErrorState(
          message: 'Gagal memuat riwayat pembelian.',
          onRetry: _refresh,
        ),
        data: (bookings) {
          if (bookings.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EmptyState(
                      message: 'Belum ada riwayat pembelian paket atau vendor.',
                      icon: Icons.receipt_long_outlined,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go(AppRoutes.packages),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(220, 48),
                      ),
                      child: const Text('Jelajahi Paket Pernikahan'),
                    ),
                  ],
                ),
              ),
            );
          }

          final unpaidCount = bookings.where((b) => b.needsPayment).length;
          final paidCount = bookings.where((b) => b.isPaid).length;
          final rejectedCount = bookings.where((b) => b.isRejected).length;

          final filtered = bookings.where((b) {
            return switch (_filter) {
              'unpaid' => b.needsPayment,
              'paid' => b.isPaid,
              'rejected' => b.isRejected,
              _ => true,
            };
          }).toList();

          return RefreshIndicator(
            onRefresh: _refresh,
            color: AppColors.primary,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.md,
                AppSpacing.screenPadding,
                AppSpacing.xl,
              ),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterTab(
                        label: 'Semua (${bookings.length})',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      _FilterTab(
                        label: 'Belum Lunas ($unpaidCount)',
                        selected: _filter == 'unpaid',
                        onTap: () => setState(() => _filter = 'unpaid'),
                      ),
                      const SizedBox(width: 8),
                      _FilterTab(
                        label: 'Lunas ($paidCount)',
                        selected: _filter == 'paid',
                        onTap: () => setState(() => _filter = 'paid'),
                      ),
                      if (rejectedCount > 0) ...[
                        const SizedBox(width: 8),
                        _FilterTab(
                          label: 'Ditolak ($rejectedCount)',
                          selected: _filter == 'rejected',
                          onTap: () => setState(() => _filter = 'rejected'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: EmptyState(
                      message: 'Tidak ada pesanan pada kategori ini.',
                      icon: Icons.receipt_outlined,
                    ),
                  )
                else
                  for (final booking in filtered) ...[
                    _BookingDetailCard(
                      booking: booking,
                      paying: _payingBookingId == booking.id,
                      onPay: () => _payBooking(booking),
                      onOpenRundown: () => context.push(
                        '${AppRoutes.clientRundown}?bookingId=${booking.id}',
                      ),
                      onShowHistory: () => _showTransactionsSheet(booking),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : AppColors.outline.withValues(alpha: 0.5),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _BookingDetailCard extends StatelessWidget {
  const _BookingDetailCard({
    required this.booking,
    required this.paying,
    required this.onPay,
    required this.onOpenRundown,
    required this.onShowHistory,
  });

  final ClientBookingSummary booking;
  final bool paying;
  final VoidCallback onPay;
  final VoidCallback onOpenRundown;
  final VoidCallback onShowHistory;

  @override
  Widget build(BuildContext context) {
    final isPaid = booking.isPaid;
    final isDpPaid = booking.isDpPaid;

    final (bookingColor, bookingIcon) = switch (booking.bookingStatus) {
      'approved' => (AppColors.success, Icons.verified_rounded),
      'rejected' => (AppColors.error, Icons.cancel_rounded),
      _ => (const Color(0xFFB47B1E), Icons.hourglass_top_rounded),
    };

    final payColor = switch (booking.paymentStatus) {
      'paid' || 'dp_paid' => AppColors.success,
      'awaiting_verification' => const Color(0xFFB47B1E),
      _ => AppColors.primary,
    };

    final payLabel = isPaid
        ? 'Lunas'
        : isDpPaid
            ? 'DP Terbayar (${booking.percentPaid}%)'
            : booking.paymentStatusLabel;

    final venueParts = [
      if (booking.venueName != null && booking.venueName!.trim().isNotEmpty)
        booking.venueName!.trim(),
      if (booking.venueCity != null && booking.venueCity!.trim().isNotEmpty)
        booking.venueCity!.trim(),
      if (booking.venueProvince != null &&
          booking.venueProvince!.trim().isNotEmpty)
        booking.venueProvince!.trim(),
    ];

    final progressRatio =
        booking.total > 0 ? (booking.percentPaid / 100).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Dual Status Badges: Status Booking Admin + Status Pembayaran
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _StatusChip(
                icon: bookingIcon,
                label: booking.bookingStatusLabel,
                color: bookingColor,
              ),
              _StatusChip(
                icon: isPaid
                    ? Icons.check_circle_outline_rounded
                    : Icons.payments_outlined,
                label: payLabel,
                color: payColor,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 2. Judul Paket + Nomor Invoice & Tanggal Pemesanan
          Text(booking.title, style: AppTypography.heading(19)),
          const SizedBox(height: 3),
          Text(
            [
              booking.invoiceNumber ?? 'Reservasi #${booking.id}',
              if (booking.createdAt != null)
                'Dipesan ${formatDateShortId(booking.createdAt!)}',
            ].join(' · '),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          // 3. Meta Acara: Tanggal, Jumlah Tamu, Lokasi
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              if (booking.resolvedEventDateLabel != null)
                _MetaItem(
                  icon: Icons.calendar_month_outlined,
                  text: booking.resolvedEventDateLabel!,
                ),
              if (booking.guestCount > 0)
                _MetaItem(
                  icon: Icons.groups_outlined,
                  text: '${booking.guestCount} Tamu',
                ),
            ],
          ),
          if (venueParts.isNotEmpty) ...[
            const SizedBox(height: 6),
            _MetaItem(
              icon: Icons.place_outlined,
              text: venueParts.join(', '),
              expanded: true,
            ),
          ],
          if (booking.venueAddress != null &&
              booking.venueAddress!.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.only(left: 20),
              child: Text(
                booking.venueAddress!.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
          if (booking.notes != null && booking.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Catatan: ${booking.notes!.trim()}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],

          // 4. Banner Tenggat Pembayaran (jika belum lunas & ada deadline)
          if (booking.needsPayment && booking.deadline != null) ...[
            const SizedBox(height: 10),
            _DeadlineBanner(booking: booking),
          ],

          const SizedBox(height: 12),

          // 5. Ringkasan Keuangan + Progress Bar Pembayaran
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Progres Pembayaran',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${booking.percentPaid}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isPaid ? AppColors.success : AppColors.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progressRatio,
                    minHeight: 6,
                    backgroundColor: AppColors.outline.withValues(alpha: 0.35),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isPaid ? AppColors.success : AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _AmountColumn(
                        label: 'Total Tagihan',
                        amount: formatRupiah(booking.total),
                        align: CrossAxisAlignment.start,
                      ),
                    ),
                    Expanded(
                      child: _AmountColumn(
                        label: 'Terbayar',
                        amount: formatRupiah(booking.paid),
                        valueColor: AppColors.success,
                        align: CrossAxisAlignment.center,
                      ),
                    ),
                    Expanded(
                      child: _AmountColumn(
                        label: isPaid ? 'Status' : 'Sisa Tagihan',
                        amount: isPaid ? 'Lunas' : formatRupiah(booking.remaining),
                        valueColor:
                            isPaid ? AppColors.success : AppColors.primary,
                        align: CrossAxisAlignment.end,
                      ),
                    ),
                  ],
                ),
                if (booking.pending > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Menunggu verifikasi Admin: ${formatRupiah(booking.pending)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB47B1E),
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 6. Kesiapan Rundown & Vendor
          if (booking.totalSchedules > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: AppColors.outline.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.fact_check_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Kesiapan Rundown & Vendor',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${booking.approvedSchedules}/${booking.totalSchedules} Siap',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (booking.rejectedSchedules > 0) ...[
                    const SizedBox(width: 6),
                    Text(
                      '· ${booking.rejectedSchedules} Penyesuaian',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // 7. Tombol Aksi
          if (booking.needsPayment) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: paying ? null : onPay,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                ),
                icon: paying
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.payment_rounded, size: 18),
                label: Text(
                  isDpPaid
                      ? 'Lunasi Sisa (${formatRupiah(booking.remaining)})'
                      : 'Bayar DP ${booking.dpPercent}% (${formatRupiah(booking.dpAmount)})',
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenRundown,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.event_note_outlined, size: 16),
                  label: const Text(
                    'Jadwal & Rundown',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ),
              ),
              if (booking.payments.isNotEmpty) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: onShowHistory,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: Text(
                    'Riwayat Bayar (${booking.payments.length})',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.text,
    this.expanded = false,
  });

  final IconData icon;
  final String text;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final textWidget = Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
    );
    return Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 5),
        if (expanded) Expanded(child: textWidget) else Flexible(child: textWidget),
      ],
    );
  }
}

class _AmountColumn extends StatelessWidget {
  const _AmountColumn({
    required this.label,
    required this.amount,
    required this.align,
    this.valueColor,
  });

  final String label;
  final String amount;
  final CrossAxisAlignment align;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          amount,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            color: valueColor ?? AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _DeadlineBanner extends StatelessWidget {
  const _DeadlineBanner({required this.booking});

  final ClientBookingSummary booking;

  @override
  Widget build(BuildContext context) {
    final isOverdue = booking.isOverdue;
    final isUrgent = booking.isUrgent;
    final color = isOverdue
        ? AppColors.error
        : isUrgent
            ? const Color(0xFFB47B1E)
            : AppColors.primary;

    final typeText =
        booking.deadlineType == 'dp' ? 'Tenggat DP' : 'Tenggat Pelunasan';
    final days = booking.daysToDeadline;
    final countdown = isOverdue
        ? 'Melewati tenggat'
        : (days != null ? (days == 0 ? 'Hari ini' : 'H-$days') : '');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isOverdue ? Icons.warning_amber_rounded : Icons.schedule_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$typeText: ${formatDateShortId(booking.deadline!)}'
              '${countdown.isNotEmpty ? ' ($countdown)' : ''}',
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingTransactionsSheet extends StatelessWidget {
  const _BookingTransactionsSheet({required this.booking});

  final ClientBookingSummary booking;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppColors.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text('Rincian Pembayaran', style: AppTypography.heading(20)),
              const SizedBox(height: 2),
              Text(
                '${booking.title} · ${booking.invoiceNumber ?? '#${booking.id}'}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: booking.payments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final p = booking.payments[index];
                    final (statusColor, statusIcon) = switch (p.status) {
                      'verified' => (AppColors.success, Icons.check_circle_rounded),
                      'rejected' => (AppColors.error, Icons.cancel_rounded),
                      _ => (const Color(0xFFB47B1E), Icons.schedule_rounded),
                    };

                    final subtitleParts = [
                      p.bankInfo != null && p.bankInfo!.trim().isNotEmpty
                          ? p.bankInfo!.trim()
                          : p.methodLabel,
                      if (p.verifiedAt != null)
                        'Verif ${formatDateShortId(p.verifiedAt!)}'
                      else if (p.createdAt != null)
                        formatDateShortId(p.createdAt!),
                    ];

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(statusIcon, color: statusColor, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.typeLabel,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      subtitleParts.join(' · '),
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatRupiah(p.amount),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: statusColor,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    p.statusLabel,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (p.adminNote != null &&
                              p.adminNote!.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.only(left: 30),
                              child: Text(
                                'Catatan Admin: ${p.adminNote!.trim()}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
