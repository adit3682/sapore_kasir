# Simpan Order dan Tambah / Ubah Pesanan di app kasir (tinggal timpa)

Pasang backend `sapore-api-order-tersimpan.zip` lebih dulu (endpoint `PUT /api/v1/orders/{uuid}`), lalu salin isi zip ini ke proyek Flutter dan timpa:
- `lib/features/pos/checkout_page.dart` (tombol Simpan Order + mode ubah; tetap memuat pilihan meja dan cetak otomatis)
- `lib/features/pos/checkout_edit.dart` (baru)
- `lib/features/orders/order_edit_repository.dart` (baru)
- `lib/features/orders/order_detail.dart` (membaca meja terpilih)
- `lib/features/orders/order_detail_page.dart` (tombol Tambah / Ubah Pesanan)
- `lib/features/orders/pending_orders_page.dart` (antrean menandai order "Belum dibayar")
- `lib/features/orders/orders_providers.dart` (daftar Open tanpa batas tanggal + penghitung order tersimpan)
- `lib/features/pos/pos_page.dart` (lencana jumlah order tersimpan pada ikon riwayat; sudah memuat kartu menu berfoto)
- `lib/features/pos/menu_card.dart` (kartu menu; sama dengan paket kartu menu)
- `lib/features/orders/pay_order_page.dart` (menyegarkan lencana; tetap memuat cetak otomatis)
- `test/order_saved_test.dart`, `test/open_orders_test.dart`

Tanpa edit manual dan tanpa dependency baru. Lalu `flutter analyze` dan `flutter test`. Prasyarat: paket meja lengkap, pengaturan printer, dan tambalan status meja sudah terpasang
(file ini memakai `tables/`, `printer_prefs.dart`, dan `orders_providers.dart` dari paket-paket itu).

## Alurnya
1. Kasir memilih menu, **Bayar Sekarang**, isi Dine In/Take Away dan meja, lalu:
   - **Lanjut ke Pembayaran**: seperti biasa (keluar dari layar bayar = order di-void).
   - **Simpan Order (bayar nanti)**: order disimpan belum dibayar. Meja menjadi "Menunggu bayar", dapur menerima sesuai pengaturan Cetak Dapur,
     keranjang dikosongkan, dan muncul layar "Order tersimpan" dengan tombol **Bayar Sekarang** atau **Kembali ke Kasir**.
2. Order tersimpan ada di **Riwayat > Open** (ikon struk di layar kasir). Di detailnya: **Bayar**, **Tambah / Ubah Pesanan**, atau **Void**.
3. **Tambah / Ubah Pesanan** memuat isi order ke keranjang. Tambah atau kurangi menu di layar kasir, lalu buka Bayar Sekarang lagi (mode ubah:
   judul "Ubah Pesanan") dan **Simpan Perubahan** atau **Lanjut ke Pembayaran**. Order yang sama diperbarui, bukan dibuat baru.
4. Offline: **Simpan Order** masuk antrean dan dibuat di server saat koneksi kembali (ditandai "Belum dibayar (disimpan)" di antrean).
   Mengubah order yang sudah ada butuh koneksi.

## Lencana "order tersimpan"
Ikon struk di layar kasir menampilkan **jumlah order tersimpan yang belum dibayar** (diperbarui tiap 20 detik dan setelah simpan/bayar/void). Mengetuknya saat ada
order tersimpan langsung membuka Riwayat dengan filter **Open**. Filter Open menampilkan semua order belum dibayar apa pun tanggalnya (order kemarin tidak hilang);
filter lain tetap per tanggal.

## Catatan
- Bila memakai Cetak Dapur mode "Ikut tercetak saat kasir mencetak struk", order yang baru disimpan belum ke dapur sampai struk dicetak.
  Untuk restoran yang bayar di belakang, pilih mode "Langsung saat order dibuat" di web (Pengaturan > Cetak Dapur): tambahan pesanan juga tercetak sebagai TAMBAHAN.
- Menu pada order tersimpan yang sudah tidak ada di katalog (dinonaktifkan) dilewati saat memuat ke keranjang, dengan pemberitahuan.
