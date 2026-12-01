# Handoff Konteks Project Mobile_MyDream (Flutter)

> **Tanggal Handoff:** 1 Desember 2026  
> **Branch Aktif:** `alif`  
> **Commit Terakhir:** `97f23f5` (*menghapus harga vendor pada view client, memperbaiki format url image kategori vendor*)  
> **Backend Terkait:** Repo `MyDream` (Laravel + MySQL, branch `alif`, URL default di `lib/core/config/app_config.dart`: `https://mydreamorganizer.duckdns.org/api`)  
> **Cara Melanjutkan di Komputer Baru:** Buka project `Mobile_MyDream` di Antigravity lalu mulai chat dengan: *"Baca `docs/HANDOFF.md` untuk melanjutkan konteks pekerjaan sebelumnya."*

---

## 1. Aturan Bisnis & Keselarasan dengan Website (`MyDream`)
- **Harga Vendor Satuan WAJIB Disembunyikan dari Client:**
  - Client **tidak boleh** melihat harga per vendor satuan di layar mana pun (Beranda, Daftar Vendor, Detail Vendor, Detail Paket, maupun Keranjang Custom Order).
  - Yang boleh tampil hanyalah **Harga Paket** dan **Total Custom Order setelah minimal 2 vendor terpilih**.
- **Minimal Custom Vendor = 2:**
  - `kMinCustomVendors = 2` (sudah disamakan dengan validasi website & `User/CheckoutController.php` di Laravel; sebelumnya di mobile masih 3).
- **Fitur yang Sengaja Dinonaktifkan (`lib/core/config/app_features.dart`):**
  - `payAndInstallments = false`, `vendorRewards = false`, `guestQr = false`, `storeReview = false`, `languageSwitch = false`, `visionBoard = false`, `escrowClaims = false`.
  - `passwordRecovery = true` (via OTP Email).
  - *Catatan:* jika suatu saat `vendorRewards` diaktifkan, pastikan cashback/cicilan di halaman detail vendor tidak membocorkan harga vendor satuan.
- **Tidak Ada Pengajuan Vendor di Luar Rekanan:** di website sudah dihapus dan di mobile memang tidak ada.

---

## 2. Perubahan Kode yang Sudah Selesai

### A. Sembunyikan Harga Vendor Satuan di Seluruh Layar Client
- `lib/core/widgets/booking_bar.dart`: properti `totalPrice` diubah menjadi opsional (`int?`). Halaman paket tetap menampilkan harga paket, sedangkan halaman vendor hanya menampilkan caption *"Custom Order"* dan tombol **Tambah**.
- `lib/features/vendors/presentation/widgets/featured_vendor_card.dart`: menghapus tampilan harga, label harga, harga coret, dan *"Harga menyusul"*; tombol *"Pricelist"* diubah menjadi *"Lihat Detail"*.
- `lib/features/vendors/presentation/widgets/vendor_price_card.dart` & `lib/features/vendors/presentation/pages/vendor_detail_page.dart`: menghapus tampilan harga vendor, badge *"Hemat %"*, dan *"Best Price Guarantee"* (hanya menyisakan fakta vendor).
- `lib/features/home/presentation/widgets/curated_vendors_section.dart`: menghapus teks *"Mulai dari Rp..."* pada kartu Vendor Pilihan di Beranda.
- `lib/features/home/data/home_composer.dart`: menghapus badge *"Hemat"* dan `originalPrice` pada kartu paket Beranda yang sebelumnya dihitung dari penjumlahan harga vendor satuan.
- `lib/features/packages/presentation/widgets/package_vendor_tile.dart` & `lib/features/packages/presentation/pages/package_detail_page.dart`: menghapus baris *"Nilai Rp..."* per vendor serta teks *"Beli terpisah Rp..."* / *"Hemat Rp..."*; hanya menampilkan **Harga Paket**.
- `lib/features/cart/presentation/providers/cart_provider.dart`, `cart_page.dart`, `custom_order_section.dart`, `cart_checkout_bar.dart`:
  - `kMinCustomVendors = 2`.
  - Menghapus harga per item vendor di daftar Custom Order.
  - Menyembunyikan `CartSummaryCard` dan menampilkan `-` pada `CartCheckoutBar` jika jumlah vendor custom `< 2` agar harga 1 vendor tidak bocor lewat total.

### B. Perbaikan Foto Kategori Vendor Tidak Muncul
- **Akar masalah:** API Laravel (`GET /api/catalog/categories`) sudah mengirim `image` & `image_url`, tetapi Flutter belum memetakan field tersebut dan `_CategoryTile` masih *hardcode* `ImagePlaceholder`.
- **Perubahan:**
  - `lib/features/vendors/domain/entities/vendor_entities.dart`: menambah field opsional `imageUrl` pada `VendorCategory`.
  - `lib/features/vendors/data/datasources/vendors_remote_datasource.dart`: memetakan `jsonString(json['image_url']) ?? jsonString(json['image'])`.
  - `lib/features/vendors/presentation/widgets/category_grid.dart`: mengganti `ImagePlaceholder` menjadi `AppImage(url: category.imageUrl, icon: category.icon)` (dengan cache & fallback otomatis ke ikon kategori jika foto kosong).

### C. Riwayat Fitur Sebelumnya di Branch `alif` (Konteks Commit Terakhir)
- `1dfff41`: integrasi OTP email, notifikasi FCM, Cart API, hapus voucher, lengkapi UI riwayat & rundown.
- `77c59b1`: perbaikan URL foto, penambahan menu blog & event publik.
- `2758195`: penyesuaian alur booking mobile & integrasi API package/vendor/inspiration client.

---

## 3. Hal yang Belum Diverifikasi / Tindak Lanjut di Komputer Baru
1. **Verifikasi Build & Static Analysis (PRIORITAS):**
   - Di komputer sebelumnya Flutter SDK tidak terpasang, sehingga seluruh perubahan di atas **belum sempat dijalankan `flutter analyze` maupun diuji langsung di emulator/HP**.
   - Langkah pertama di komputer baru:
     ```bash
     flutter pub get
     flutter analyze
     ```
   - Uji manual layar: Beranda (Vendor Pilihan & Paket), Daftar Kategori Vendor (cek foto tampil), Detail Vendor (cek tidak ada harga), Detail Paket (cek tidak ada harga per vendor), dan Keranjang Custom Order (cek 1 vendor tidak menampilkan total, 2+ vendor baru menampilkan total).
2. **Keamanan Field `price` di API `/api/vendors` (Opsional):**
   - Saat ini respons JSON `GET /api/vendors` dari backend Laravel masih menyertakan field `price` (hanya disembunyikan di UI Flutter, masih dipakai untuk menghitung `customTotal` di `CartProvider`).
   - Jika suatu saat ingin menghilangkan `price` sepenuhnya dari payload API untuk role client, perhitungan total Custom Order di mobile perlu dipindahkan ke endpoint backend Laravel.
3. **Konsistensi Label Status Bahasa Indonesia di Mobile (Opsional):**
   - Di sisi Web Laravel, semua status bahasa Inggris (`initiated`, `verified`, `rejected`, `pending`, `approved`, absensi kru, dll.) sudah diseragamkan ke bahasa Indonesia lewat `App\Support\Label`. Jika di mobile masih ditemukan status berbahasa Inggris mentah dari API, bisa dibuat helper serupa di `lib/core/utils/`.
