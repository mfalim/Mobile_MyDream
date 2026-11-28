import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/app/theme/app_typography.dart';
import 'package:w51/core/utils/formatters.dart';
import 'package:w51/core/widgets/app_image.dart';
import 'package:w51/core/widgets/badge_pill.dart';
import 'package:w51/features/vendors/domain/entities/vendor_entities.dart';
import 'package:w51/features/vendors/presentation/providers/saved_vendors_provider.dart';

/// Dua kartu per baris dengan tinggi seragam terukur (tanpa IntrinsicHeight
/// yang berat saat scroll), atau SliverGrid untuk halaman Vendors.
class FeaturedVendorGrid extends ConsumerWidget {
  const FeaturedVendorGrid({
    required this.vendors,
    required this.onOpen,
    required this.onChat,
    super.key,
  });

  final List<FeaturedVendor> vendors;
  final ValueChanged<FeaturedVendor> onOpen;
  final ValueChanged<FeaturedVendor> onChat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedVendorsProvider);
    final toggle = ref.read(savedVendorsProvider.notifier).toggle;
    final extent = 120 + MediaQuery.textScalerOf(context).scale(242);

    Widget card(FeaturedVendor v) => FeaturedVendorCard(
          vendor: v,
          saved: saved.contains(v.id),
          uniformHeight: true,
          onToggleSaved: () => toggle(v.id),
          onOpen: () => onOpen(v),
          onChat: () => onChat(v),
        );

    final rows = <Widget>[];
    for (var i = 0; i < vendors.length; i += 2) {
      final left = vendors[i];
      final right = i + 1 < vendors.length ? vendors[i + 1] : null;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: RepaintBoundary(
            child: SizedBox(
              height: extent,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: card(left)),
                  const SizedBox(width: 12),
                  Expanded(
                    child:
                        right == null ? const SizedBox.shrink() : card(right),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

/// SliverGrid 2 kolom lazy tanpa IntrinsicHeight untuk performa scroll 60/120fps.
class FeaturedVendorSliverGrid extends ConsumerWidget {
  const FeaturedVendorSliverGrid({
    required this.vendors,
    required this.onOpen,
    required this.onChat,
    super.key,
  });

  final List<FeaturedVendor> vendors;
  final ValueChanged<FeaturedVendor> onOpen;
  final ValueChanged<FeaturedVendor> onChat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedVendorsProvider);
    final toggle = ref.read(savedVendorsProvider.notifier).toggle;
    final extent = 120 + MediaQuery.textScalerOf(context).scale(242);

    return SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: extent,
      ),
      itemCount: vendors.length,
      itemBuilder: (context, index) {
        final v = vendors[index];
        return FeaturedVendorCard(
          vendor: v,
          saved: saved.contains(v.id),
          uniformHeight: true,
          onToggleSaved: () => toggle(v.id),
          onOpen: () => onOpen(v),
          onChat: () => onChat(v),
        );
      },
    );
  }
}

class FeaturedVendorCard extends StatelessWidget {
  const FeaturedVendorCard({
    required this.vendor,
    required this.saved,
    required this.onToggleSaved,
    required this.onOpen,
    required this.onChat,
    this.uniformHeight = false,
    super.key,
  });

  final FeaturedVendor vendor;
  final bool saved;
  final VoidCallback onToggleSaved;
  final VoidCallback onOpen;
  final VoidCallback onChat;
  final bool uniformHeight;

  @override
  Widget build(BuildContext context) {
    final v = vendor;
    final badge = v.badge;
    final rating = v.rating;
    final reviews = v.reviewCount;
    final priceLabel = v.priceLabel;
    final original = v.originalPrice;
    final note = v.priceNote;
    final promo = v.promoBadge;

    final borderRadius = BorderRadius.circular(20);
    final bodyChildren = <Widget>[
      Text(
        v.categoryLabel.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.eyebrow.copyWith(fontSize: 10),
      ),
      const SizedBox(height: 4),
      Text(
        v.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.heading(16),
      ),
      if (rating != null) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(
              Icons.star,
              size: 14,
              color: AppColors.onGold,
            ),
            const SizedBox(width: 2),
            Expanded(
              child: Text(
                reviews == null ? '$rating' : '$rating ($reviews)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
      const SizedBox(height: 8),
      if (v.price > 0) ...[
        if (priceLabel != null)
          Text(
            priceLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatRupiah(v.price, prefix: 'Rp'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (original != null && original > v.price)
          Text(
            formatRupiah(original, prefix: 'Rp'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              decoration: TextDecoration.lineThrough,
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          )
        else if (note != null)
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
      ] else
        const Text(
          'Harga menyusul',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      if (promo != null) ...[
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: BadgePill(promo),
        ),
      ],
      if (uniformHeight) const Spacer() else const SizedBox(height: 12),
      Row(
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: IconButton(
              tooltip: 'Chat vendor',
              onPressed: onChat,
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surfaceTint,
                foregroundColor: AppColors.primary,
              ),
              icon: const Icon(
                Icons.chat_bubble_outline,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text(
                'Pricelist',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    ];

    final bodyPadding = Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: bodyChildren,
      ),
    );

    return Semantics(
      button: true,
      label: 'Buka detail ${v.name}',
      child: Material(
        color: AppColors.surface,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onOpen,
          borderRadius: borderRadius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                child: SizedBox(
                  height: 120,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(url: v.photoUrl, cacheWidth: 420),
                      if (badge != null)
                        Positioned(
                          top: 10,
                          left: 8,
                          right: 48,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: BadgePill(badge),
                          ),
                        ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: IconButton.filled(
                          tooltip:
                              saved ? 'Hapus dari simpanan' : 'Simpan vendor',
                          onPressed: onToggleSaved,
                          visualDensity: VisualDensity.compact,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.primary,
                          ),
                          icon: Icon(
                            saved ? Icons.bookmark : Icons.bookmark_border,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (uniformHeight) Expanded(child: bodyPadding) else bodyPadding,
            ],
          ),
        ),
      ),
    );
  }
}
