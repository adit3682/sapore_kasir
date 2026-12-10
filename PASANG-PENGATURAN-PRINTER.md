# Pengaturan Printer di app kasir (tinggal timpa)

Salin isi zip ke proyek Flutter dan timpa bila ditanya. Tidak ada edit manual dan tidak ada dependency baru.

- `lib/features/printing/printer_prefs.dart` (baru: pengaturan cetak per perangkat)
- `lib/features/printing/printer_controller.dart` (cetak mengikuti pengaturan; sudah memuat pemanggilan struk dapur)
- `lib/features/printing/printer_settings_page.dart` (halaman Pengaturan Printer yang baru)
- `lib/features/pos/checkout_page.dart` (cetak otomatis setelah bayar; juga sudah memuat pilihan meja)
- `lib/features/orders/pay_order_page.dart` (cetak otomatis saat melunasi order Open)
- `test/printer_prefs_test.dart`

Lalu `flutter analyze` dan `flutter test`. Prasyarat: file `lib/features/kitchen/kitchen_repository.dart` (dari tambalan cetak dapur) dan
`lib/features/tables/` + `order_models.dart` (dari paket meja lengkap) sudah ada. Bila belum, pasang paketnya lebih dulu.

## Buka dari mana
Ikon **printer** di pojok kanan atas layar kasir.

## Isi halaman
- **Printer terpilih** dan **Cetak Tes**.
- **Lebar kertas struk**: Ikuti server (bawaan, dari Pengaturan Usaha di web), atau paksa 58 mm / 80 mm bila printer di HP ini berbeda.
- **Jumlah salinan** struk kasir: 1 sampai 3.
- **Cetak struk otomatis setelah pembayaran**: struk langsung tercetak begitu pembayaran berhasil (checkout dan pelunasan order Open). Gagal mencetak
  hanya memunculkan pemberitahuan, kasir tidak tertahan.
- **Ikut cetak struk dapur**: setelah struk kasir tercetak, app meminta server mencetak struk dapur (bentuk dan printernya diatur di web).
- **Daftar printer Bluetooth** yang sudah dipasangkan, dan keterangan bahwa printer dapur/kasir jaringan (IP:9100) diatur di web.

Semua pengaturan ini tersimpan di HP itu sendiri (tiap HP kasir bisa berbeda).
