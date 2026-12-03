import 'package:flutter_test/flutter_test.dart';
import 'package:w51/core/utils/formatters.dart';

void main() {
  test('formatRupiah memakai titik sebagai pemisah ribuan', () {
    expect(formatRupiah(247459800), 'IDR 247.459.800');
    expect(formatRupiah(1000000), 'IDR 1.000.000');
    expect(formatRupiah(850000, prefix: 'Rp'), 'Rp 850.000');
    expect(formatRupiah(999), 'IDR 999');
    expect(formatRupiah(0), 'IDR 0');
  });

  test('formatNumber tanpa awalan', () {
    expect(formatNumber(61865), '61.865');
    expect(formatNumber(384), '384');
  });

  test('formatDateId memakai nama hari dan bulan Indonesia', () {
    expect(formatDateId(DateTime(2026, 10, 24)), 'Sabtu, 24 Oktober 2026');
    expect(formatDateId(DateTime(2026, 1, 5)), 'Senin, 5 Januari 2026');
  });

  test('formatTimeWita menambah nol di depan', () {
    expect(formatTimeWita(15, 30), '15:30 WITA');
    expect(formatTimeWita(8, 5), '08:05 WITA');
  });

  test('formatTimeString mengekstrak wall-clock HH:mm tanpa pergeseran timezone', () {
    expect(formatTimeString('2026-12-14 09:00:00'), '09:00');
    expect(formatTimeString('2026-12-14T09:00:00.000000Z'), '09:00');
    expect(formatTimeString('08:30:00'), '08:30');
    expect(formatTimeString('23:45'), '23:45');
    expect(formatTimeString(null), '');
  });

  test('formatDateRangeId memformat rentang tanggal multi-hari dengan rapi', () {
    expect(
      formatDateRangeId(DateTime(2026, 12, 14), DateTime(2026, 12, 14)),
      '14 Des 2026',
    );
    expect(
      formatDateRangeId(DateTime(2026, 12, 14), DateTime(2026, 12, 15)),
      '14 – 15 Des 2026',
    );
    expect(
      formatDateRangeId(DateTime(2026, 11, 30), DateTime(2026, 12, 1)),
      '30 Nov – 1 Des 2026',
    );
    expect(
      formatDateRangeId(DateTime(2026, 12, 31), DateTime(2027, 1, 1)),
      '31 Des 2026 – 1 Jan 2027',
    );
  });
}
