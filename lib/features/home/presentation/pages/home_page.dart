import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:w51/app/router/route_names.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/app/theme/app_spacing.dart';
import 'package:w51/app/theme/app_typography.dart';
import 'package:w51/core/utils/date_helpers.dart';
import 'package:w51/core/utils/formatters.dart';
import 'package:w51/core/widgets/error_state.dart';
import 'package:w51/features/auth/domain/entities/app_user.dart';
import 'package:w51/features/auth/presentation/providers/auth_provider.dart';
import 'package:w51/features/contact/presentation/contact_actions.dart';
import 'package:w51/features/home/domain/entities/home_entities.dart';
import 'package:w51/features/home/presentation/providers/home_provider.dart';
import 'package:w51/features/home/presentation/widgets/aura_pay_banner.dart';
import 'package:w51/features/home/presentation/widgets/couple_cta_card.dart';
import 'package:w51/features/home/presentation/widgets/curated_vendors_section.dart';
import 'package:w51/features/home/presentation/widgets/deals_section.dart';
import 'package:w51/features/home/presentation/widgets/inspirations_section.dart';
import 'package:w51/features/home/presentation/widgets/service_grid.dart';
import 'package:w51/features/home/presentation/widgets/wedding_countdown_card.dart';
import 'package:w51/features/inspirations/presentation/pages/public_events_page.dart';
import 'package:w51/features/inspirations/presentation/providers/inspirations_provider.dart';
import 'package:w51/features/my_wedding/presentation/providers/couple_provider.dart';
import 'package:w51/features/notifications/presentation/widgets/notification_bell_button.dart';
import 'package:w51/features/packages/presentation/providers/packages_provider.dart';
import 'package:w51/features/payment/presentation/providers/payments_provider.dart';
import 'package:w51/features/payment/presentation/widgets/dp_reminder_card.dart';
import 'package:w51/features/vendors/presentation/providers/vendor_filter_provider.dart';
import 'package:w51/features/vendors/presentation/providers/vendors_provider.dart';
import 'package:w51/core/config/app_features.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(homeDataProvider);
    return SafeArea(
      bottom: false,
      child: home.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => ErrorState(
          message: 'Beranda gagal dimuat.',
          onRetry: () {
            ref.invalidate(vendorsDataProvider);
            ref.invalidate(packagesProvider);
            ref.invalidate(inspirationsDataProvider);
            ref.invalidate(homeDataProvider);
          },
        ),
        data: (data) => _HomeContent(data: data),
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({required this.data});

  final HomeData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = SizedBox(height: AppSpacing.lg);
    final couple = ref.watch(coupleProvider);
    final user = ref.watch(authProvider);
    final isGuest = user == null;
    final isMember = user?.role == 'member';
    final activeBooking = (!isGuest && !isMember)
        ? ref
            .watch(clientBookingsProvider)
            .value
            ?.where((b) => b.needsPayment)
            .firstOrNull
        : null;

    void goVendors() {
      ref.read(vendorFilterProvider.notifier).reset();
      context.go(AppRoutes.vendors);
    }

    void openCategory(ServiceCategory service) {
      final route = service.route;
      if (route != null) {
        context.push(route);
        return;
      }
      final filter = ref.read(vendorFilterProvider.notifier)..reset();
      filter.setCategory(service.vendorCategory);
      context.go(AppRoutes.vendors);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.md,
        AppSpacing.screenPadding,
        AppSpacing.lg,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WEDDING ORGANIZER',
                      style: AppTypography.eyebrow.copyWith(
                        fontSize: 10,
                        letterSpacing: 1.4,
                        color: AppColors.gold,
                      ),
                    ),
                    Text('MyDream', style: AppTypography.heading(22)),
                  ],
                ),
              ),
              const NotificationBellButton(filledSurface: true),
            ],
          ),
        ),
        if (isMember)
          _MemberWorkspaceCtaCard(user: user!)
        else if (couple != null)
          WeddingCountdownCard(
            countdown: data.countdown,
            coupleNames: couple.shortNames,
            dateLabel: formatDateId(couple.weddingDate),
            daysLeft: math.max(0, daysUntil(couple.weddingDate)),
            onDetail: () => context.go(AppRoutes.myWedding),
          )
        else
          CoupleCtaCard(
            isGuest: isGuest,
            onStart: () => context.push(AppRoutes.coupleSetup),
          ),
        if (activeBooking != null) ...[
          gap,
          DpReminderCard(booking: activeBooking),
        ],
        if (!isGuest && !isMember) ...[
          const SizedBox(height: AppSpacing.md),
          _ClientPortalQuickActions(
            onBookings: () => context.push(AppRoutes.clientBookings),
            onRundown: () => context.push(AppRoutes.clientRundown),
          ),
        ],
        gap,
        ServiceGrid(services: data.services, onSelected: openCategory),
        if (data.deals.isNotEmpty) ...[
          gap,
          DealsSection(
            deals: data.deals,
            onSeeAll: () => context.push(AppRoutes.packages),
            onOpen: (deal) =>
                context.push(AppRoutes.packageDetailPath(deal.id)),
            onAction: (deal) =>
                context.push(AppRoutes.packageDetailPath(deal.id)),
          ),
        ],
        if (AppFeatures.payAndInstallments) ...[gap, const AuraPayBanner()],
        if (data.vendors.isNotEmpty) ...[
          gap,
          CuratedVendorsSection(
            categories: data.vendorCategories,
            vendors: data.vendors,
            onSeeAll: goVendors,
            onOpen: (v) => context.push(AppRoutes.vendorDetailPath(v.id)),
            onAsk: (v) => contactVendor(context, ref, v.id),
          ),
        ],
        if (data.events.isNotEmpty) ...[
          gap,
          PublicEventsSection(
            events: data.events,
            onSeeAll: () => context.go(AppRoutes.events),
            onOpen: (e) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PublicEventDetailPage(event: e),
              ),
            ),
          ),
        ],
        if (data.articles.isNotEmpty) ...[
          gap,
          InspirationsSection(
            articles: data.articles,
            onSeeAll: () => context.go(AppRoutes.inspirations),
            onOpen: (a) => context.push(AppRoutes.storyPath(a.id)),
          ),
        ],
      ],
    );
  }
}

class _MemberWorkspaceCtaCard extends StatelessWidget {
  const _MemberWorkspaceCtaCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.badge_rounded, size: 14, color: AppColors.onGold),
                    const SizedBox(width: 5),
                    Text(
                      user.callSign != null ? 'Call Sign: ${user.callSign}' : 'Kru WO',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.onGold,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const Text(
                'Mode Operasional',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Halo, ${user.name}',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Anda sedang login sebagai Kru Lapangan. Pantau tugas checklist rundown dan koordinasi tim.',
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.85),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => context.go(AppRoutes.memberDashboard),
              icon: const Icon(Icons.checklist_rtl_rounded, size: 18),
              label: const Text('Buka Workspace Kru WO'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.onGold,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClientPortalQuickActions extends StatelessWidget {
  const _ClientPortalQuickActions({
    required this.onBookings,
    required this.onRundown,
  });

  final VoidCallback onBookings;
  final VoidCallback onRundown;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _PortalShortcutTile(
            icon: Icons.receipt_long_outlined,
            title: 'Riwayat & Tagihan',
            subtitle: 'Invoice & status bayar',
            onTap: onBookings,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PortalShortcutTile(
            icon: Icons.event_note_outlined,
            title: 'Rundown & Vendor',
            subtitle: 'Timeline & konfirmasi',
            onTap: onRundown,
          ),
        ),
      ],
    );
  }
}

class _PortalShortcutTile extends StatelessWidget {
  const _PortalShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.outline.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

