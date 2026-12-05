# Sistem Desain Dompetku: Utilitarian Ledger

Dokumen arah desain resmi untuk aplikasi mobile Dompetku (Flutter Android & iOS).

## Design Read
Reading this as: mobile personal finance ledger app for daily Indonesian spenders (Android & iOS), in a Utilitarian Ledger style, dial ENERGY 1 / RHYTHM 2 / MOTION 1.

## Identitas & Alasan Keputusan (R-31)
- **Mengapa Utilitarian Ledger:** Pencatatan uang harian membutuhkan kejernihan seperti buku kas kertas yang tenang, bukan dekorasi neon atau kartu melayang.
- **Mengapa Kertas Hangat & Tinta Arang Zamrud (`#F7F6F2` / `#161C19` dan `#121715` / `#EDF2EF`):** Menghindari hitam/putih absolut yang menyilaukan mata saat mencatat transaksi malam atau siang hari, sekaligus menjaga kontras di atas 14:1.
- **Mengapa Satu Aksen Zamrud (`#0F766E` terang / `#2DD4BF` gelap):** Aksen dibatasi hanya untuk tombol utama `+ Catat`, penanda tab aktif, cincin fokus, dan filter terpilih agar hierarki langsung terbaca dalam sekali lirik.
- **Mengapa Tipografi Sistem 2 Ketebalan (400 & 600) + `tabular-nums`:** Font bawaan Android/iOS memuat seketika tanpa beban jaringan, dan angka lebar tetap membuat kolom nominal Rupiah sejajar lurus dari atas ke bawah.
- **Mengapa Tangga Permukaan Garis Tipis (`1px rule`) & Sumur Berwarna (`paper2`):** Memisahkan baris transaksi dan grup tanggal menggunakan garis tipis 1px tanpa menumpuk kartu di dalam kartu atau bayangan kabur.
- **Mengapa Radius Diskret Konsentris (`4`, `6`, `10`, `14`):** Membedakan chip status (`4`), tombol/input (`6`), panel ringkasan (`10`), dan lembar bawah (`14`) secara fungsional, bukan bentuk kapsul seragam.

## Tiga Dial
- **ENERGY:** `1` (Tenang, langsung ke angka saldo dan transaksi tanpa ornamen pembuka).
- **RHYTHM:** `2` (Konsisten dengan variasi fungsional antara blok neraca utama, pita metrik bersekat garis 1px, grafik proporsi, dan daftar buku kas harian).
- **MOTION:** `1` (Transisi status mikro 120ms s/d 220ms hanya untuk perubahan tab, lembar bawah, dan indikator sinkronisasi; nol animasi berulang tanpa pemicu; patuh pada pengaturan kurangi gerakan sistem).

## Motif Identitas
Pita buku kas bersekat garis tipis `1px` dengan nominal Rupiah rata kanan berfitur `tabular-nums`, tombol sembunyikan saldo `Rp ••••••` satu ketukan, serta lembar input numpad kalkulator bawaan di bagian bawah.
