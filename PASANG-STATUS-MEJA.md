# Status meja di app kasir: terisi setelah dibayar + tombol kosongkan

Pasang backend `sapore-manajemen-meja.zip` terbaru lebih dulu (dan `php artisan migrate`). Lalu salin isi zip ini ke proyek Flutter dan timpa:
- `lib/features/tables/tables_repository.dart`
- `lib/features/tables/table_picker.dart`
- `test/tables_test.dart`

Tidak ada edit manual dan tidak ada dependency baru. `flutter analyze`, `flutter test`.

## Perilaku di app
- Meja **kosong**: chip biasa. Meja **belum dibayar** (ada order lain yang menunggu bayar): abu-abu, tidak bisa dipilih.
- Meja **terisi** (sudah dibayar, pelanggan masih duduk): chip kuning bertuliskan "terisi". Tetap bisa dipilih untuk **tambah pesanan**.
  Ikon sapu di chip itu **mengosongkan** meja (dengan konfirmasi) setelah pelanggan pergi.
- Server lama yang belum mengirim status: meja terisi dianggap belum dibayar (tidak bisa dipilih), seperti sebelumnya.
