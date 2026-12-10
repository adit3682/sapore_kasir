# Pilih meja otomatis di app kasir (tinggal timpa)

Paket ini sudah lengkap: tidak ada edit manual.

1. Salin isi zip ke proyek Flutter dan timpa bila ditanya:
   - `lib/features/pos/checkout_page.dart` (halaman checkout lengkap, sudah memuat pilihan meja)
   - `lib/features/orders/order_models.dart` (OrderDraft mengirim `dining_table_id`)
   - `lib/features/tables/` (repository meja + widget pilihan meja)
   - `test/tables_test.dart`
2. `flutter pub get` (tanpa dependency baru), `flutter analyze`, `flutter test`.

## Yang berubah di layar checkout
- Server dengan manajemen meja aktif (otomatis aktif begitu ada meja di web: Penjualan > Meja): untuk **Dine In**, kasir **memilih meja dari daftar** per area.
  Meja yang sedang terisi tampil nonaktif ("terisi"); tombol muat ulang ada di atas daftar. Tidak ada kolom ketik.
- **Take Away**: tidak ada pilihan meja.
- Bila "Dine In wajib memilih meja" aktif di web, tombol lanjut terkunci ("Pilih meja dulu") sampai meja dipilih.
- Manajemen meja mati di server, atau daftar meja tidak bisa dimuat (offline): kolom ketik nomor meja seperti sebelumnya.
- Meja dipakai kasir lain saat order dikirim: server menolak dengan pesan jelas dan daftar meja dimuat ulang. Batal di layar pembayaran melepas meja (order di-void).
