# Tambalan app kasir: struk dapur ikut tercetak

Pasangkan backend `sapore-cetak-dapur.zip` lebih dulu (dan atur printer + Pengaturan > Cetak Dapur di web). Lalu:

1. Salin isi zip ini ke proyek Flutter: menambah `lib/features/kitchen/kitchen_repository.dart` dan `test/kitchen_print_test.dart`,
   serta menimpa `lib/features/printing/printer_controller.dart` (isinya sama seperti sebelumnya, ditambah pemanggilan dapur). Tidak ada dependency baru.
2. Edit `lib/features/orders/receipt_page.dart` (halaman struk): ganti pemanggilan cetak supaya mengirim `orderUuid` untuk struk order (bukan retur):

```dart
final err = await ref.read(printerControllerProvider.notifier)
    .printReceipt(data, orderUuid: returnUuid == null ? uuid : null);
```
3. (Opsional) Tombol manual **Cetak ke Dapur** di `lib/features/orders/order_detail_page.dart`, di daftar tombol aksi (untuk order dibayar atau Open):

```dart
OutlinedButton.icon(
  icon: const Icon(Icons.local_fire_department_outlined),
  label: const Text('Cetak ke Dapur'),
  onPressed: () async {
    try {
      final printed = await ref.read(kitchenRepositoryProvider).printKitchen(uuid);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(printed ? 'Struk dapur dikirim' : 'Cetak dapur belum aktif atau tidak ada printer dapur')));
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  },
),
```
dengan `import '../kitchen/kitchen_repository.dart';` di bagian atas.

## Perilaku
- Setelah struk kasir **berhasil tercetak di printer Bluetooth HP** (layar Pembayaran berhasil, halaman struk, atau Bayar order Open), app meminta server mencetak
  struk dapur (`trigger=receipt`). Server hanya mencetak bila pengaturannya "ikut tercetak saat kasir mencetak struk" dan order belum pernah dicetak ke dapur.
- Bentuk struk (gabungan atau dipisah makanan/minuman), printer tujuan, dan jumlah salinan diatur di web, bukan di app.
- Bila HP sedang offline atau server dapur tidak terjangkau, struk kasir tetap tercetak; dapur tidak ikut (bisa dicetak dari web: Penjualan > Antrean Cetak atau tombol Cetak ke Dapur).
- Mode "langsung saat order dibuat" tidak butuh perubahan di app: server mencetak sendiri ketika order dikirim (termasuk dari antrean offline saat tersinkron).
