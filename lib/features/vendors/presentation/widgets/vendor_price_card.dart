import 'package:material_ui/material_ui.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/app/theme/app_radius.dart';
import 'package:w51/core/utils/icon_mapper.dart';
import 'package:w51/features/vendors/domain/entities/vendor_detail.dart';

/// Ringkasan fakta vendor. Harga vendor sengaja TIDAK ditampilkan ke client
/// (sama seperti website); harga hanya dihitung di total Custom Order.
class VendorPriceCard extends StatelessWidget {
  const VendorPriceCard({required this.detail, super.key});

  final VendorDetail detail;

  @override
  Widget build(BuildContext context) {
    final d = detail;
    if (d.facts.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 8,
        children: [
          for (final f in d.facts) _Fact(icon: iconFor(f.iconKey), text: f.text),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Flexible(
          child:
              Text(text, style: const TextStyle(fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }
}
