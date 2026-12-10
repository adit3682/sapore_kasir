# Perbaikan kartu menu (foto, overflow, judul app bar)

Tinggal timpa, tanpa edit manual:
- `lib/features/pos/pos_page.dart` (halaman kasir lengkap; versi sebelumnya ikut tergantikan)
- `lib/features/pos/menu_card.dart` (baru: kartu menu + lencana sisa porsi)
- `test/menu_card_test.dart`

Lalu `flutter analyze` dan `flutter test`.

## Yang diperbaiki
1. **"BOTTOM OVERFLOWED BY 3.6 PIXELS"**: area teks kartu kini setinggi isinya; fotolah yang mengisi sisa tinggi. Kartu juga sedikit lebih tinggi (rasio 0.85).
2. **Foto**: semua kartu punya area foto. Tanpa foto = ikon sendok-garpu abu-abu. Foto ada tetapi gagal dimuat = ikon **gambar rusak**,
   jadi kamu bisa membedakan "belum ada foto" dari "foto tidak terjangkau".
3. **Alamat foto otomatis disesuaikan**: server mengirim alamat foto berdasarkan `APP_URL` di `.env` (sering masih `http://localhost`). App kini memakai
   hanya bagian `/storage/...` dan menyambungkannya ke alamat server yang dipakai app, jadi foto tetap termuat walau `APP_URL` salah.
4. **Judul app bar** tidak lagi terpotong ("SAPOR..."): SAPORÉ di baris atas, "Kasir · nama cabang" di baris bawah.

## Bila ikon gambar rusak tetap muncul
- Di server jalankan `php artisan storage:link` (sekali), dan pastikan foto terbuka dari browser HP: `http://IP-SERVER/storage/menu-images/namafile.jpg`.
- Android memblokir http biasa kecuali `android:usesCleartextTraffic="true"` ada di `AndroidManifest.xml` (sama seperti untuk API).
- Ubah `APP_URL` di `.env` server menjadi `http://IP-SERVER` lalu `php artisan config:cache` (tidak wajib lagi untuk app, tetapi tetap benar untuk web).
