import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/sapore_theme.dart';
import '../auth/auth_controller.dart';
import '../catalog/catalog_controller.dart';
import '../catalog/catalog_item.dart';
import '../orders/orders_providers.dart';
import '../orders/pending_queue.dart';
import 'cart.dart';
import 'menu_card.dart';

final _searchProvider = StateProvider.autoDispose<String>((_) => '');
final _categoryProvider = StateProvider.autoDispose<String?>((_) => null);

class PosPage extends ConsumerWidget {
  const PosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final catalog = ref.watch(catalogControllerProvider);
    final cart = ref.watch(cartProvider);
    final pendingCount = ref.watch(pendingQueueProvider).length;
    final openCount = ref.watch(openOrdersCountProvider).valueOrNull ?? 0;
    final wide = MediaQuery.sizeOf(context).width >= 720;

    return Scaffold(
      appBar: AppBar(
        // Dua baris agar tidak terpotong ("SAPOR...") oleh deretan ikon di sebelah kanan.
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('SAPORÉ', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 18)),
            if (user?.branch != null)
              Text('Kasir · ${user!.branch}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Printer struk',
            icon: const Icon(Icons.print_outlined),
            onPressed: () => context.push('/printer'),
          ),
          IconButton(
            tooltip: openCount > 0 ? 'Riwayat order ($openCount tersimpan, belum dibayar)' : 'Riwayat order',
            icon: Badge(
              label: Text('$openCount'),
              isLabelVisible: openCount > 0,
              backgroundColor: SaporeColors.terracotta,
              child: const Icon(Icons.receipt_long),
            ),
            onPressed: () {
              // ada order tersimpan: langsung buka filter "Open"
              ref.read(historyStatusProvider.notifier).state = openCount > 0 ? 'open' : null;
              context.push('/orders');
            },
          ),
          IconButton(
            tooltip: 'Antrean offline',
            icon: Badge(
              label: Text('$pendingCount'),
              isLabelVisible: pendingCount > 0,
              child: const Icon(Icons.cloud_upload_outlined),
            ),
            onPressed: () => context.push('/pending'),
          ),
          IconButton(
            tooltip: 'Sinkron katalog',
            icon: const Icon(Icons.sync),
            onPressed: () => ref.read(catalogControllerProvider.notifier).sync(),
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: catalog.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$e'),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: () => ref.invalidate(catalogControllerProvider), child: const Text('Coba lagi')),
          ]),
        ),
        data: (state) => Column(
          children: [
            if (state.syncError != null)
              Container(
                width: double.infinity,
                color: SaporeColors.terracotta.withValues(alpha: 0.15),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text('Mode offline: memakai katalog tersimpan. ${state.syncError}',
                    style: const TextStyle(fontSize: 12)),
              ),
            Expanded(
              child: wide
                  ? Row(children: [
                      Expanded(child: _CatalogPane(items: state.items, categories: state.categories)),
                      const SizedBox(width: 340, child: _CartPanel()),
                    ])
                  : _CatalogPane(items: state.items, categories: state.categories),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide || cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: SaporeColors.warmCream,
                    builder: (_) => SizedBox(
                      height: MediaQuery.sizeOf(context).height * 0.8,
                      child: const _CartPanel(inSheet: true),
                    ),
                  ),
                  child: Text('Pesanan (${cart.count}) · ${rupiah.format(cart.subtotal)}'),
                ),
              ),
            ),
    );
  }
}

class _CatalogPane extends ConsumerWidget {
  const _CatalogPane({required this.items, required this.categories});
  final List<CatalogItem> items;
  final List<String> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(_searchProvider).toLowerCase();
    final cat = ref.watch(_categoryProvider);
    final shown = items.where((i) {
      if (cat != null && (i.category ?? 'Lainnya') != cat) return false;
      return q.isEmpty || i.name.toLowerCase().contains(q) || i.code.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: TextField(
            onChanged: (v) => ref.read(_searchProvider.notifier).state = v,
            decoration: const InputDecoration(hintText: 'Cari menu...', prefixIcon: Icon(Icons.search), isDense: true),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              for (final c in [null, ...categories])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c ?? 'Semua'),
                    selected: cat == c,
                    selectedColor: SaporeColors.terracotta,
                    labelStyle: TextStyle(color: cat == c ? Colors.white : SaporeColors.textDark),
                    onSelected: (_) => ref.read(_categoryProvider.notifier).state = c,
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? const Center(child: Text('Menu tidak ditemukan'))
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    childAspectRatio: 0.85, // kartu lebih tinggi: ruang untuk foto + nama + harga
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: shown.length,
                  itemBuilder: (_, i) => MenuCard(item: shown[i]),
                ),
        ),
      ],
    );
  }
}

class _CartPanel extends ConsumerWidget {
  const _CartPanel({this.inSheet = false});
  final bool inSheet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);

    return Container(
      color: SaporeColors.warmCream,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Pesanan Saat Ini', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SaporeColors.navy)),
          ),
          Expanded(
            child: cart.isEmpty
                ? const Center(child: Text('Belum ada item', style: TextStyle(color: SaporeColors.textMuted)))
                : ListView(
                    children: [
                      for (final l in cart.lines)
                        ListTile(
                          title: Text(l.item.name),
                          subtitle: Text('${rupiah.format(l.item.price)} × ${l.qty}'),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => notifier.decrement(l.item.key)),
                            Text(rupiah.format(l.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                            IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => notifier.remove(l.item.key)),
                          ]),
                        ),
                    ],
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: SaporeColors.cardCream,
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Subtotal'),
                Text(rupiah.format(cart.subtotal), style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 4),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Pajak & service dihitung server saat pembayaran.',
                    style: TextStyle(fontSize: 11, color: SaporeColors.textMuted)),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: cart.isEmpty
                    ? null
                    : () {
                        final router = GoRouter.of(context);
                        if (inSheet) Navigator.of(context).pop();
                        router.push('/checkout');
                      },
                child: const Text('Bayar Sekarang'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: cart.isEmpty ? null : notifier.clear, child: const Text('Kosongkan')),
            ]),
          ),
        ],
      ),
    );
  }
}
