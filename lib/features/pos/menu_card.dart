import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/sapore_theme.dart';
import '../catalog/catalog_controller.dart';
import '../catalog/catalog_item.dart';
import 'cart.dart';

/// Alamat foto dari server dipasang ulang ke alamat server yang dipakai app.
/// Server sering mengirim alamat berdasarkan APP_URL (mis. http://localhost) yang tidak bisa dijangkau dari HP.
/// Hanya bagian "/storage/..." yang dipakai; awalan subfolder aplikasi (bila ada) diambil dari alamat API.
String rebaseImageUrl(String url, String apiBase) {
  final u = Uri.tryParse(url);
  final b = Uri.tryParse(apiBase);
  if (u == null || b == null || b.host.isEmpty) return url;
  final i = u.path.indexOf('/storage/');
  if (i < 0) return url;
  final prefix = b.path.replaceAll(RegExp(r'/api/v1/?$'), '').replaceAll(RegExp(r'/+$'), '');
  return Uri(
    scheme: b.scheme,
    host: b.host,
    port: b.hasPort ? b.port : null,
    path: '$prefix${u.path.substring(i)}',
  ).toString();
}

class MenuCard extends ConsumerWidget {
  const MenuCard({super.key, required this.item});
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
    final apiBase = ref.watch(dioProvider).options.baseUrl;
    final image = item.imageUrl == null ? null : rebaseImageUrl(item.imageUrl!, apiBase);

    const empty = ColoredBox(
      color: SaporeColors.warmCream,
      child: Center(child: Icon(Icons.restaurant, color: SaporeColors.textMuted)),
    );
    // Ikon "gambar rusak" (bukan ikon sendok-garpu) = foto ada di server tetapi gagal dimuat dari HP.
    const broken = ColoredBox(
      color: SaporeColors.warmCream,
      child: Center(child: Icon(Icons.broken_image_outlined, color: SaporeColors.textMuted)),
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
              // Foto mengisi sisa tinggi kartu; teks di bawah selalu mendapat tinggi yang dibutuhkannya (tidak overflow).
              Expanded(
                child: image == null
                    ? empty
                    : CachedNetworkImage(
                        imageUrl: image,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => empty,
                        errorWidget: (_, __, ___) => broken,
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Row(children: [
                      Expanded(
                        child: Text(rupiah.format(item.price),
                            style: const TextStyle(color: SaporeColors.terracotta, fontWeight: FontWeight.w600)),
                      ),
                      if (left != null) StockChip(left: left) else const Icon(Icons.add_circle, color: SaporeColors.navy),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StockChip extends StatelessWidget {
  const StockChip({super.key, required this.left});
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
