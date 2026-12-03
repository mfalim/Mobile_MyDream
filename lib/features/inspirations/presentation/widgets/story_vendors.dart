import 'package:material_ui/material_ui.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/app/theme/app_radius.dart';
import 'package:w51/app/theme/app_typography.dart';
import 'package:w51/features/inspirations/domain/entities/inspiration_entities.dart';

class StoryVendors extends StatelessWidget {
  const StoryVendors({
    required this.title,
    required this.vendors,
    required this.onOpen,
    super.key,
  });

  final String title;
  final List<StoryVendor> vendors;

  /// Dipanggil untuk vendor yang punya `vendorId`.
  final ValueChanged<StoryVendor> onOpen;

  IconData _icon(StoryVendorKind kind) => switch (kind) {
        StoryVendorKind.planner => Icons.event_note_outlined,
        StoryVendorKind.decor => Icons.local_florist_outlined,
        StoryVendorKind.photographer => Icons.photo_camera_outlined,
        StoryVendorKind.other => Icons.storefront_outlined,
      };

  String? _rating(StoryVendor v) {
    final rating = v.rating;
    if (rating == null) return null;
    final reviews = v.reviewCount;
    return reviews == null
        ? 'Rating $rating'
        : 'Rating $rating ($reviews review)';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Icon(Icons.verified_outlined, color: AppColors.primary),
            const SizedBox(width: 6),
            Expanded(child: Text(title, style: AppTypography.heading(20))),
            const SizedBox(width: 8),
            const Text(
              'Terverifikasi MyDream',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final v in vendors)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.card,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(_icon(v.kind), color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        if (v.role.isNotEmpty)
                          Text(
                            v.role,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        if (_rating(v) != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            _rating(v)!,
                            style: const TextStyle(
                              color: AppColors.onGold,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (v.vendorId != null) ...[
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => onOpen(v),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.surfaceTint,
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text(
                        'Lihat\nVendor',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
