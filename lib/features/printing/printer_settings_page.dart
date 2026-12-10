import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sapore_theme.dart';
import 'printer_controller.dart';
import 'printer_prefs.dart';

class PrinterSettingsPage extends ConsumerWidget {
  const PrinterSettingsPage({super.key});

  void _toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

  Widget _heading(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, color: SaporeColors.navy)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sel = ref.watch(printerControllerProvider);
    final prefs = ref.watch(printerPrefsProvider);
    final devices = ref.watch(pairedPrintersProvider);
    final ctrl = ref.read(printerControllerProvider.notifier);
    final prefsCtrl = ref.read(printerPrefsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Printer'),
        actions: [
          IconButton(tooltip: 'Muat ulang daftar', icon: const Icon(Icons.refresh), onPressed: () => ref.invalidate(pairedPrintersProvider)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.print),
              title: Text(sel.isSet ? sel.name ?? sel.mac! : 'Belum ada printer dipilih'),
              subtitle: Text(sel.isSet ? sel.mac! : 'Pilih dari daftar printer Bluetooth di bawah'),
              trailing: sel.isSet ? IconButton(icon: const Icon(Icons.close), onPressed: ctrl.clear) : null,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: const Icon(Icons.receipt),
            label: const Text('Cetak Tes'),
            onPressed: sel.isSet
                ? () async {
                    final err = await ctrl.printTest();
                    if (context.mounted) _toast(context, err ?? 'Perintah cetak terkirim');
                  }
                : null,
          ),

          _heading('Pengaturan cetak (perangkat ini)'),
          const Text('Lebar kertas struk'),
          const SizedBox(height: 6),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Ikuti server')),
              ButtonSegment(value: 58, label: Text('58 mm')),
              ButtonSegment(value: 80, label: Text('80 mm')),
            ],
            selected: {prefs.paper},
            onSelectionChanged: (s) => prefsCtrl.update(prefs.copyWith(paper: s.first)),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('"Ikuti server" memakai lebar di Pengaturan Usaha (web). Pilih 58 atau 80 mm bila printer di HP ini berbeda.',
                style: TextStyle(fontSize: 12, color: SaporeColors.textMuted)),
          ),
          const SizedBox(height: 14),
          const Text('Jumlah salinan struk kasir'),
          const SizedBox(height: 6),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('1')),
              ButtonSegment(value: 2, label: Text('2')),
              ButtonSegment(value: 3, label: Text('3')),
            ],
            selected: {prefs.copies},
            onSelectionChanged: (s) => prefsCtrl.update(prefs.copyWith(copies: s.first)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Cetak struk otomatis setelah pembayaran'),
            subtitle: const Text('Struk langsung tercetak begitu pembayaran berhasil, tanpa menekan tombol Cetak.'),
            value: prefs.autoPrint,
            onChanged: (v) => prefsCtrl.update(prefs.copyWith(autoPrint: v)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ikut cetak struk dapur'),
            subtitle: const Text('Setelah struk kasir tercetak, minta server mencetak struk dapur. Printer dan bentuknya diatur di web.'),
            value: prefs.kitchen,
            onChanged: (v) => prefsCtrl.update(prefs.copyWith(kitchen: v)),
          ),

          _heading('Printer Bluetooth yang sudah dipasangkan'),
          const Text(
            'Pasangkan (pair) printer lebih dulu lewat Pengaturan Bluetooth HP, lalu muat ulang daftar ini.',
            style: TextStyle(fontSize: 12, color: SaporeColors.textMuted),
          ),
          const SizedBox(height: 8),
          devices.when(
            loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            error: (e, _) => Padding(padding: const EdgeInsets.all(8), child: Text('$e')),
            data: (list) => list.isEmpty
                ? const Padding(padding: EdgeInsets.all(8), child: Text('Belum ada perangkat Bluetooth yang dipasangkan.'))
                : Column(children: [
                    for (final d in list)
                      RadioListTile<String>(
                        value: d.mac,
                        groupValue: sel.mac,
                        title: Text(d.name),
                        subtitle: Text(d.mac),
                        onChanged: (_) => ctrl.select(d),
                      ),
                  ]),
          ),

          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: SaporeColors.warmCream, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE3DDD2))),
            child: const Text(
              'Printer dapur dan printer kasir jaringan (IP:9100) tidak diatur di sini, melainkan di web: Pengaturan > Printer dan Pengaturan > Cetak Dapur.',
              style: TextStyle(fontSize: 12, color: SaporeColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
