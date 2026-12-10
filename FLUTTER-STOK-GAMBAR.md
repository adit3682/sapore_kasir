# Tambalan app kasir: foto produk, sisa porsi harian, perbaikan status "returned"

Pasangkan backend `sapore-stok-harian-gambar.zip` lebih dulu. Lalu di proyek Flutter:

1. Salin isi zip ini ke proyek (menimpa 3 file katalog, menambah `test/stock_image_test.dart`).
2. `pubspec.yaml`: tambahkan di bawah `dependencies:` -> `cached_network_image: ^3.4.1`, lalu `flutter pub get`.
3. Lakukan edit kecil berikut (file ini sudah kamu ubah sendiri, jadi tidak saya timpa).

## lib/features/orders/order_detail.dart  (perbaikan bug)
Backend mengubah status order menjadi `returned` setelah retur pertama. Tanpa perbaikan ini, tombol Struk dan Retur
lanjutan hilang dari order yang pernah diretur. Ganti baris `isPaid`:

```dart
  /// 'returned' = sudah pernah diretur; tetap order yang dibayar (struk dan retur lanjutan masih berlaku).
  bool get isPaid => order.status == 'paid' || order.status == 'returned';
  bool get isReturned => order.status == 'returned';
```

## lib/features/orders/orders_history_page.dart
- `_statusLabels` menjadi: `{null: 'Semua', 'open': 'Open', 'paid': 'Lunas', 'returned': 'Diretur', 'void': 'Void'}`
- Di `StatusBadge`, tambahkan di `switch` setelah `'open' => SaporeColors.terracotta,`:  `'returned' => SaporeColors.navy,`

## lib/features/pos/pos_page.dart
1. Tambahkan import: `import 'package:cached_network_image/cached_network_image.dart';`
2. Di `_CatalogPane`, ubah `childAspectRatio: 1.45,` menjadi `childAspectRatio: 1.0,`
3. Ganti seluruh class `_MenuCard` dengan dua class berikut:

```dart
class _MenuCard extends ConsumerWidget {
  const _MenuCard({required this.item});
  final CatalogItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPackage = item.type == 'package';
    final left = ref.watch(catalogControllerProvider).valueOrNull?.remaining[item.key];
    final inCart = ref
        .watch(cartProvider)
        .lines
        .where((l) => l.item.key == item.key)
        .fold<int>(0, (s, l) => s + l.qty);
    final soldOut = left != null && left <= 0;
    final atLimit = left != null && inCart >= left;
    const placeholder = ColoredBox(
      color: SaporeColors.warmCream,
      child: Center(child: Icon(Icons.restaurant, color: SaporeColors.textMuted)),
    );

    return Opacity(
      opacity: soldOut ? 0.5 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: soldOut
              ? null
              : () {
                  if (atLimit) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sisa hanya $left porsi')));
                    return;
                  }
                  ref.read(cartProvider.notifier).add(item);
                },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 4, color: isPackage ? SaporeColors.terracotta : SaporeColors.navy),
              if (item.imageUrl != null)
                Expanded(
                  flex: 3,
                  child: CachedNetworkImage(
                    imageUrl: item.imageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => placeholder,
                    errorWidget: (_, __, ___) => placeholder,
                  ),
                ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Row(children: [
                        Expanded(
                          child: Text(_rupiah.format(item.price),
                              style: const TextStyle(color: SaporeColors.terracotta, fontWeight: FontWeight.w600)),
                        ),
                        if (left != null) _StockChip(left: left) else const Icon(Icons.add_circle, color: SaporeColors.navy),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StockChip extends StatelessWidget {
  const _StockChip({required this.left});
  final int left;

  @override
  Widget build(BuildContext context) {
    final color = left <= 0
        ? const Color(0xFFB84A4A)
        : left <= 3
            ? const Color(0xFFC98A2B)
            : SaporeColors.sage;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
      child: Text(left <= 0 ? 'Habis' : 'Sisa $left',
          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
```

## Perilaku
- Kartu menu menampilkan foto (di-cache di HP), lencana "Sisa N" (oranye bila <= 3) atau "Habis" (kartu redup dan tidak bisa diketuk).
- Menambah melebihi sisa ditolak di layar; yang berwenang tetap server (422 bila habis saat order dikirim).
- Sisa porsi hanya diambil saat sinkron katalog (tombol sinkron atau saat app dibuka). Saat offline, angka terakhir yang diketahui tetap dipakai.
