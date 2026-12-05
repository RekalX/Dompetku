# Dompetku (Flutter Android & iOS)

Aplikasi pencatatan keuangan pribadi (*local-first* SQLite dengan sinkronisasi cloud opsional berbasis Firebase Auth dan Cloud Firestore) untuk Android (API 26+) dan iOS.

## Fitur Utama (MVP v1.0)
- **Catat Transaksi Cepat:** Pengeluaran, Pemasukan, dan Transfer antar dompet dengan numpad kalkulator bawaan (`15000 + 3000`).
- **Presisi Integer Rupiah:** Seluruh perhitungan saldo, biaya admin transfer, arus kas, dan anggaran memakai bilangan bulat 64-bit (`int` Dart VM) tanpa *floating-point drift*.
- **Multi-Dompet & Kategori:** Tambah, ubah, arsipkan dompet dan kategori kustom, termasuk opsi mengecualikan dompet tertentu dari total saldo bersih.
- **Anggaran Bulanan:** Batas pengeluaran total dan per kategori dengan indikator `Aman (< 75%)`, `Waspada (75% s/d 99%)`, dan `Melebihi batas (>= 100%)`, serta salin anggaran bulan sebelumnya dalam 1 ketukan.
- **Analitik Grafik Canvas:** Grafik donat proporsi pengeluaran per kategori dan grafik batang perbandingan arus kas 6 bulan terakhir.
- **Local-First + Firebase Cloud Sync:** Tetap berfungsi penuh saat offline di SQLite lokal, dengan antrean `sync_outbox` dan resolusi *Last-Write-Wins* (`updated_at` & *tombstone* `deleted_at`) ke Cloud Firestore.
- **Ekspor & Cadangan Portabel:** Ekspor laporan transaksi `.csv` serta ekspor/impor cadangan penuh `.json`.

## Mengaktifkan Sinkronisasi Firebase
Aplikasi langsung berjalan dalam mode lokal tanpa konfigurasi tambahan. Untuk mengaktifkan login dan sinkronisasi Firebase di Android & iOS:
1. Buat proyek di Firebase Console lalu aktifkan **Authentication (Email/Password)** dan **Cloud Firestore**.
2. Jalankan `flutterfire configure` pada root proyek atau letakkan `google-services.json` di `android/app/` dan `GoogleService-Info.plist` di `ios/Runner/`.

## Menjalankan Analisis & Pengujian
```powershell
flutter analyze
flutter test
```
