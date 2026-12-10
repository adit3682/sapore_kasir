import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/sapore_theme.dart';
import 'tables_repository.dart';

/// Pilihan meja per area. Tidak menampilkan apa pun bila manajemen meja mati di server.
/// Meja "terisi" (sudah dibayar) tetap bisa dipilih untuk tambah pesanan dan bisa dikosongkan dari sini.
class TablePicker extends ConsumerWidget {
  const TablePicker({super.key, required this.selectedId, required this.onChanged});
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  Future<void> _release(BuildContext context, WidgetRef ref, DiningTableDto t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Kosongkan ${t.name}?'),
        content: const Text('Pelanggan sudah pergi? Meja akan kembali berstatus kosong.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Kosongkan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(tablesRepositoryProvider).release(t.id);
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
    ref.invalidate(tablesProvider);
  }

  Widget _chip(BuildContext context, WidgetRef ref, DiningTableDto t) {
    final selected = selectedId == t.id;
    final fg = selected ? Colors.white : SaporeColors.textDark;

    if (t.state == 'open') {
      return ChoiceChip(
        label: Text('${t.name} · belum dibayar'),
        selected: false,
        onSelected: null, // order lain di meja ini belum dibayar
        labelStyle: const TextStyle(color: SaporeColors.textMuted),
      );
    }
    if (t.isSeated) {
      return InputChip(
        label: Text('${t.name} · terisi'),
        selected: selected,
        selectedColor: SaporeColors.navy,
        backgroundColor: const Color(0xFFFBEFC9),
        labelStyle: TextStyle(color: selected ? Colors.white : const Color(0xFF8A6410)),
        onSelected: (sel) => onChanged(sel ? t.id : null), // tambah pesanan di meja yang sudah dibayar
        deleteIcon: const Icon(Icons.cleaning_services_outlined, size: 18),
        deleteIconColor: selected ? Colors.white : const Color(0xFF8A6410),
        deleteButtonTooltipMessage: 'Kosongkan meja',
        onDeleted: () => _release(context, ref, t),
      );
    }
    return ChoiceChip(
      label: Text(t.name),
      selected: selected,
      selectedColor: SaporeColors.navy,
      labelStyle: TextStyle(color: fg),
      onSelected: (sel) => onChanged(sel ? t.id : null),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tablesProvider);
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      ),
      error: (_, __) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: Text('Daftar meja tidak tersedia (offline). Pesanan tetap bisa dikirim tanpa meja.',
            style: TextStyle(fontSize: 12, color: SaporeColors.textMuted)),
      ),
      data: (info) {
        if (!info.enabled) return const SizedBox.shrink();
        final byArea = <String, List<DiningTableDto>>{};
        for (final t in info.tables) {
          byArea.putIfAbsent(t.area ?? 'Tanpa area', () => []).add(t);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Text(info.required ? 'Meja (wajib)' : 'Meja', style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton(
                tooltip: 'Muat ulang meja',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.refresh, size: 18),
                onPressed: () => ref.invalidate(tablesProvider),
              ),
            ]),
            if (info.tables.isEmpty) const Text('Belum ada meja aktif di cabang ini.'),
            for (final e in byArea.entries) ...[
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 4),
                child: Text(e.key, style: const TextStyle(fontSize: 12, color: SaporeColors.textMuted)),
              ),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final t in e.value) _chip(context, ref, t)]),
            ],
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Meja "terisi" sudah dibayar dan masih ditempati: boleh dipilih untuk tambah pesanan. Ikon sapu mengosongkannya.',
                  style: TextStyle(fontSize: 11, color: SaporeColors.textMuted)),
            ),
          ],
        );
      },
    );
  }
}
