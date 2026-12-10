# Tambalan app kasir: pilih meja di checkout

Pasangkan backend `sapore-manajemen-meja.zip` lebih dulu. Lalu:

1. Salin isi zip ini ke proyek Flutter (menimpa `lib/features/orders/order_models.dart`, menambah folder `lib/features/tables/` dan `test/tables_test.dart`). Tidak ada dependency baru.
2. Edit `lib/features/pos/checkout_page.dart` (file ini sudah kamu pakai, jadi tidak saya timpa):

**Import** (bagian atas):
```dart
import '../tables/table_picker.dart';
import '../tables/tables_repository.dart';
```

**State**, di bawah `final _cash = TextEditingController();`:
```dart
  int? _tableId;
```

**`_draft()`**: tambahkan satu argumen pada `OrderDraft(...)`:
```dart
        diningTableId: _orderType == 'dine_in' ? _tableId : null,
```

**`_create()`**: di dalam `on ApiException catch (e) {`, tambahkan satu baris pertama supaya daftar meja diperbarui bila meja ternyata sudah dipakai:
```dart
      ref.invalidate(tablesProvider);
```

**`_details()`**: tambahkan di awal fungsi (setelah `final cart = ...`):
```dart
    final tables = ref.watch(tablesProvider).valueOrNull;
    final tablesOn = tables?.enabled ?? false;
    final needTable = tablesOn && (tables?.required ?? false) && _orderType == 'dine_in';
```
Ganti `TextField(controller: _table, ...)` (Nomor meja / nama) dengan:
```dart
      if (tablesOn && _orderType == 'dine_in')
        TablePicker(selectedId: _tableId, onChanged: (v) => setState(() => _tableId = v))
      else if (!tablesOn)
        TextField(controller: _table, decoration: const InputDecoration(labelText: 'Nomor meja / nama (opsional)')),
```
Dan pada tombol "Lanjut ke Pembayaran", ganti kondisi `onPressed`:
```dart
        onPressed: _busy || cart.isEmpty || (needTable && _tableId == null) ? null : _create,
```

## Perilaku
- Fitur mati di server: tampilan sama seperti sebelumnya (teks bebas nomor meja).
- Fitur aktif: pilihan meja per area (meja terisi dinonaktifkan), tombol muat ulang, dan tombol lanjut terkunci bila meja wajib tetapi belum dipilih. Take Away tidak menampilkan meja.
- Offline: daftar meja tidak bisa dimuat, app memberi tahu dan pesanan tetap bisa masuk antrean tanpa meja (server menolak bila meja wajib: order masuk "Perlu tindakan").
- Bila meja ternyata dipakai order lain, server membalas 422 "Meja X sedang dipakai order ORD-..." dan daftar meja dimuat ulang.
