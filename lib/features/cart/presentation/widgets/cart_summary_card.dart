import 'package:material_ui/material_ui.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/app/theme/app_radius.dart';
import 'package:w51/app/theme/app_typography.dart';
import 'package:w51/core/config/app_features.dart';
import 'package:w51/core/utils/formatters.dart';

class CartSummaryCard extends StatelessWidget {
  const CartSummaryCard({
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.deposit,
    required this.onTerms,
    super.key,
  });

  final int subtotal;
  final int discount;
  final int total;
  final int deposit;
  final VoidCallback onTerms;

  @override
  Widget build(BuildContext context) {
    const claims = AppFeatures.escrowClaims;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Rincian Pembayaran',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              TextButton(
                onPressed: onTerms,
                child: Text(
                  claims ? 'Ketentuan Garansi Aman' : 'Ketentuan Layanan',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _Line('Subtotal Item Terpilih', formatRupiah(subtotal)),
          _Line(
            'Potongan Kupon Promo',
            '- ${formatRupiah(discount)}',
            valueColor: AppColors.primary,
          ),
          if (claims)
            const _Line(
              'Biaya Layanan Escrow Concierge',
              'GRATIS',
              valueColor: AppColors.success,
            ),
          const Divider(height: 24, color: AppColors.outline),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Nilai Kontrak',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      claims
                          ? 'Termasuk pajak & asuransi venue'
                          : 'Nilai akhir dihitung saat pesanan dikirim',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(formatRupiah(total), style: AppTypography.heading(20)),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceTint,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  claims ? Icons.verified_outlined : Icons.info_outline,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: claims
                      ? Text.rich(
                          TextSpan(
                            style: const TextStyle(fontSize: 13, height: 1.4),
                            children: [
                              const TextSpan(text: 'Cukup bayar DP '),
                              TextSpan(
                                text: formatRupiah(deposit),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const TextSpan(
                                text:
                                    ' hari ini untuk mengunci tanggal & harga '
                                    'spesial vendor!',
                              ),
                            ],
                          ),
                        )
                      : const Text(
                          'Pembayaran lewat transfer bank dengan unggah bukti. '
                          'Pilih DP atau pelunasan di langkah berikutnya.',
                          style: TextStyle(fontSize: 13, height: 1.4),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
