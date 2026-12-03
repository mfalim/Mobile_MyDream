import 'package:w51/core/errors/app_exceptions.dart';
import 'package:w51/features/info/data/datasources/info_datasource.dart';
import 'package:w51/features/info/domain/entities/info_document.dart';

/// MOCK: teks contoh untuk prototype, BUKAN ketentuan resmi. Teks resmi
/// nanti diisi oleh tim dan diambil dari server.
class InfoMockDatasource implements InfoDatasource {
  @override
  Future<InfoDocument> fetch(String slug) async {
    final doc = _documents[slug];
    if (doc == null) throw NotFoundException('info $slug');
    return doc;
  }

  static const _documents = <String, InfoDocument>{
    'terms': InfoDocument(
      slug: 'terms',
      title: 'Syarat & Ketentuan Layanan',
      updatedLabel: 'Berlaku untuk penggunaan aplikasi',
      sections: [
        InfoSection(
          heading: 'Ruang lingkup layanan',
          body: 'Aplikasi ini disediakan untuk membantu calon pengantin '
              'menjelajahi katalog paket dan vendor rekanan, melakukan '
              'pemesanan acara (paket maupun custom order minimal 2 vendor), '
              'serta memantau jadwal dan progres persiapan acara. Saat ini '
              'cakupan layanan berfokus pada wilayah Provinsi Jawa Timur.',
        ),
        InfoSection(
          heading: 'Akun dan keakuratan data',
          body: 'Pengguna wajib mengisi data akun, data mempelai, nomor yang '
              'dapat dihubungi, serta lokasi acara dengan benar. Pengguna '
              'bertanggung jawab menjaga kerahasiaan kata sandi, sesi login, '
              'dan kode OTP yang dikirim ke email terdaftar.',
        ),
        InfoSection(
          heading: 'Pemesanan dan durasi acara',
          body: 'Setiap pemesanan yang dibuat melalui checkout berdurasi '
              'bawaan 1 hari pada tanggal pelaksanaan yang dipilih. Apabila '
              'acara berlangsung lebih dari 1 hari atau memiliki permintaan '
              'khusus, pengguna dapat menuliskannya pada kolom catatan saat '
              'checkout agar dapat dikoordinasikan dan disesuaikan oleh Admin.',
        ),
        InfoSection(
          heading: 'Pembayaran dan verifikasi',
          body: 'Pembayaran uang muka (DP) maupun pelunasan dilakukan melalui '
              'metode pembayaran yang tersedia di dalam aplikasi. Untuk '
              'pembayaran transfer manual, status pembayaran akan diperbarui '
              'setelah bukti transfer diperiksa dan diverifikasi oleh Admin.',
        ),
        InfoSection(
          heading: 'Perubahan jadwal dan pembatalan',
          body: 'Permintaan perubahan tanggal, lokasi, penambahan atau '
              'penggantian vendor, maupun pembatalan pemesanan dilakukan '
              'melalui koordinasi langsung dengan Admin pengelola sesuai '
              'kesepakatan bersama.',
        ),
      ],
    ),
    'guarantee': InfoDocument(
      slug: 'guarantee',
      title: 'Ketentuan Transaksi',
      updatedLabel: 'Berlaku untuk penggunaan aplikasi',
      sections: [
        InfoSection(
          heading: 'Verifikasi pembayaran',
          body: 'Setiap pembayaran yang dikirimkan melalui aplikasi dicatat '
              'beserta riwayat statusnya dan diverifikasi oleh Admin sebelum '
              'jadwal pelaksanaan dikunci bersama vendor rekanan.',
        ),
        InfoSection(
          heading: 'Koordinasi jadwal',
          body: 'Setelah pemesanan disetujui, jadwal tugas vendor dan '
              'penugasan tim lapangan dapat dipantau langsung melalui menu '
              'Rundown dan Riwayat Pesanan di aplikasi.',
        ),
      ],
    ),
    'privacy': InfoDocument(
      slug: 'privacy',
      title: 'Kebijakan Privasi',
      updatedLabel: 'Berlaku untuk penggunaan aplikasi',
      sections: [
        InfoSection(
          heading: 'Data yang dikumpulkan',
          body: 'Aplikasi mengumpulkan informasi yang diberikan pengguna '
              'untuk keperluan pemesanan dan operasional acara, meliputi data '
              'akun (nama, username, email, serta identitas Google bila masuk '
              'menggunakan Google), data acara (nama mempelai, nomor kontak, '
              'tanggal, estimasi tamu, alamat venue, tautan peta opsional, '
              'dan catatan), bukti pembayaran, serta cerita atau foto yang '
              'diunggah pengguna secara sukarela.',
        ),
        InfoSection(
          heading: 'Tujuan penggunaan data',
          body: 'Data digunakan semata-mata untuk memproses pemesanan, '
              'menyusun jadwal vendor dan penugasan tim lapangan, '
              'memverifikasi pembayaran, mengirimkan kode OTP ke email, serta '
              'mengirimkan notifikasi terkait status acara ke perangkat '
              'pengguna.',
        ),
        InfoSection(
          heading: 'Berbagi data terbatas',
          body: 'Informasi terkait jadwal dan lokasi acara hanya dibagikan '
              'kepada Admin pengelola, vendor rekanan, dan tim lapangan yang '
              'terlibat langsung dalam pelaksanaan acara pengguna. Data '
              'pengguna tidak dijual kepada pihak ketiga mana pun.',
        ),
        InfoSection(
          heading: 'Penyimpanan dan keamanan',
          body: 'Kata sandi pengguna disimpan dalam bentuk terenkripsi (hash) '
              'dan akses API dilindungi menggunakan token autentikasi. '
              'Pengguna dapat memperbarui data profil di aplikasi atau '
              'menghubungi Admin pengelola apabila ingin meminta koreksi '
              'maupun penghapusan data akun.',
        ),
      ],
    ),
  };
}
