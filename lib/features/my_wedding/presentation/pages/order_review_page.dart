import 'package:flutter/material.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/app/theme/app_spacing.dart';
import 'package:w51/features/my_wedding/data/datasources/wedding_events_mock_datasource.dart';

class OrderReviewPage extends StatefulWidget {
  const OrderReviewPage({required this.orderId, super.key});
  final String orderId;

  @override
  State<OrderReviewPage> createState() => _OrderReviewPageState();
}

class _OrderReviewPageState extends State<OrderReviewPage> {
  final _formKey = GlobalKey<FormState>();
  final _excerpt = TextEditingController();
  final _comment = TextEditingController();
  int? _rating;
  bool _published = false;

  @override
  void dispose() {
    _excerpt.dispose();
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final events = WeddingEventsMockDatasource().fetch();
    final matches = events.where((e) => e.id == widget.orderId);
    final event = matches.isEmpty ? null : matches.first;
    if (event == null) {
      return Scaffold(
          appBar: AppBar(title: const Text('Buat Ulasan')),
          body: const Center(child: Text('Event tidak ditemukan.')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Ulasan')),
      body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text('Cerita & Pengalaman',
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: AppColors.primary)),
              const SizedBox(height: 4),
              Text('Tulis Cerita Acara',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Bagikan pengalaman Anda selama acara berlangsung.'),
              const SizedBox(height: AppSpacing.md),
              if (_published) ...[
                const Card(
                    child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Row(children: [
                          Icon(Icons.check_circle, color: AppColors.success),
                          SizedBox(width: 10),
                          Expanded(
                              child: Text(
                                  'Ulasan berhasil disimpan pada prototype ini.'))
                        ]))),
                const SizedBox(height: 12),
              ],
              Card(
                color: AppColors.surface,
                child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Acara yang dipilih',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(color: AppColors.textSecondary)),
                          const SizedBox(height: 5),
                          Text(event.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 16)),
                          Text('${_dateLabel(event.date)} · ${event.type}',
                              style: const TextStyle(
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: AppSpacing.md),
                          _readonly('Judul Artikel / Cerita', event.name),
                          _readonly('Kategori', 'Ulasan Client'),
                          _readonly('Penulis / Author', 'Client MyDream'),
                          _readonly(
                              'Tanggal Tayang', _dateLabel(DateTime.now())),
                          const SizedBox(height: 8),
                          _input('Ringkasan / Excerpt (opsional)', _excerpt,
                              maxLength: 300,
                              maxLines: 2,
                              hint: 'Ringkasan singkat cerita Anda...'),
                          const SizedBox(height: 14),
                          const Text('Rating acara *',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Row(children: [
                            for (var star = 1; star <= 5; star++)
                              IconButton(
                                onPressed: () => setState(() => _rating = star),
                                icon: Icon(
                                    star <= (_rating ?? 0)
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: AppColors.gold,
                                    size: 32),
                                tooltip: '$star bintang',
                              )
                          ]),
                          const Text('Pilih rating dari 1 sampai 5 bintang.',
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12)),
                          const SizedBox(height: 14),
                          _input('Isi Cerita / Pengalaman (opsional)', _comment,
                              maxLength: 1000,
                              maxLines: 5,
                              hint:
                                  'Ceritakan momen dan pengalaman Anda selama acara berlangsung...'),
                          const SizedBox(height: 14),
                          const Text('Foto Sampul (opsional)',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          OutlinedButton.icon(
                              onPressed: () => ScaffoldMessenger.of(context)
                                  .showSnackBar(const SnackBar(
                                      content: Text(
                                          'Pilih foto akan tersedia setelah integrasi upload.'))),
                              icon: const Icon(
                                  Icons.add_photo_alternate_outlined),
                              label: const Text('Pilih Foto')),
                          const SizedBox(height: 12),
                          Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                  color: AppColors.surfaceTint,
                                  borderRadius: BorderRadius.circular(14)),
                              child: const Row(children: [
                                Icon(Icons.public, color: AppColors.primary),
                                SizedBox(width: 8),
                                Expanded(
                                    child: Text(
                                        'Ulasan akan dipublikasikan pada halaman Blog.',
                                        style: TextStyle(fontSize: 13)))
                              ])),
                          const SizedBox(height: 16),
                          SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                  onPressed: _publish,
                                  icon: const Icon(Icons.send),
                                  label: const Text('Publikasikan Cerita'))),
                        ])),
              ),
            ],
          )),
    );
  }

  Widget _readonly(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
            initialValue: value,
            readOnly: true,
            decoration: InputDecoration(
                labelText: label,
                filled: true,
                fillColor: AppColors.surfaceTint,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none))),
      );

  Widget _input(String label, TextEditingController controller,
          {required int maxLength, int maxLines = 1, required String hint}) =>
      TextFormField(
        controller: controller,
        maxLength: maxLength,
        maxLines: maxLines,
        decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            alignLabelWithHint: maxLines > 1,
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
      );

  void _publish() {
    if (_rating == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih rating acara terlebih dahulu.')));
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _published = true);
  }
}

String _dateLabel(DateTime date) {
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember'
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
