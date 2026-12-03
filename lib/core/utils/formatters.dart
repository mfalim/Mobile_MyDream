/// 247459800 -> "IDR 247.459.800"
String formatRupiah(int amount, {String prefix = 'IDR'}) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '$prefix $buffer';
}

/// 61865 -> "61.865"
String formatNumber(int amount) => formatRupiah(amount, prefix: '').trim();

const _dayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const _monthNames = [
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
  'Desember',
];

/// DateTime(2026, 10, 24) -> "Sabtu, 24 Oktober 2026"
String formatDateId(DateTime d) =>
    '${_dayNames[d.weekday - 1]}, ${d.day} ${_monthNames[d.month - 1]} ${d.year}';

/// 15, 30 -> "15:30 WITA"
String formatTimeWita(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} WITA';

const _monthShort = [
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
  'Des',
];

/// DateTime(2026, 10, 24) -> "24 Okt 2026"
String formatDateShortId(DateTime d) =>
    '${d.day} ${_monthShort[d.month - 1]} ${d.year}';

/// Rentang tanggal singkat dalam bahasa Indonesia:
/// - 1 hari: "14 Des 2026"
/// - Bulan & tahun sama: "14 – 15 Des 2026"
/// - Tahun sama, beda bulan: "30 Nov – 1 Des 2026"
/// - Lintas tahun: "30 Des 2026 – 1 Jan 2027"
String formatDateRangeId(DateTime start, DateTime? end) {
  final s = DateTime(start.year, start.month, start.day);
  final e = end == null ? s : DateTime(end.year, end.month, end.day);
  if (!e.isAfter(s)) {
    return formatDateShortId(s);
  }
  if (s.year == e.year && s.month == e.month) {
    return '${s.day} – ${e.day} ${_monthShort[e.month - 1]} ${e.year}';
  }
  if (s.year == e.year) {
    return '${s.day} ${_monthShort[s.month - 1]} – ${e.day} ${_monthShort[e.month - 1]} ${e.year}';
  }
  return '${formatDateShortId(s)} – ${formatDateShortId(e)}';
}

/// Format string waktu wall-clock tanpa pergeseran timezone lokal
/// (misal "2026-11-09 09:00:00", "2026-11-09T09:00:00.000000Z", atau "09:30:00" -> "09:00" / "09:30").
String formatTimeString(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final trimmed = raw.trim();

  final timeRegex = RegExp(r'(?:[T\s]|^)(\d{1,2}):(\d{2})');
  final match = timeRegex.firstMatch(trimmed);
  if (match != null) {
    final h = match.group(1)!.padLeft(2, '0');
    final m = match.group(2)!;
    return '$h:$m';
  }

  return trimmed;
}

/// Format string tanggal tanpa pergeseran hari akibat timezone
/// (misal "2026-10-24", "2026-10-24T00:00:00.000000Z" -> "24 Okt 2026")
String formatDateString(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final trimmed = raw.trim();

  final dateMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
  if (dateMatch != null) {
    final y = int.parse(dateMatch.group(1)!);
    final m = int.parse(dateMatch.group(2)!);
    final d = int.parse(dateMatch.group(3)!);
    return formatDateShortId(DateTime(y, m, d));
  }

  final parsed = DateTime.tryParse(trimmed);
  if (parsed != null) {
    return formatDateShortId(parsed);
  }
  return trimmed;
}

