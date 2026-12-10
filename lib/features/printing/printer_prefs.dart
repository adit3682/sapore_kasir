import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan cetak khusus perangkat ini (disimpan di HP, bukan di server).
class PrinterPrefs {
  const PrinterPrefs({this.paper = 0, this.copies = 1, this.autoPrint = false, this.kitchen = true});

  /// 0 = ikuti pengaturan server (Pengaturan Usaha > Struk), 58 atau 80 mm = paksa untuk printer di HP ini.
  final int paper;

  /// Jumlah salinan struk kasir (1-3).
  final int copies;

  /// Cetak struk otomatis begitu pembayaran berhasil.
  final bool autoPrint;

  /// Setelah struk tercetak, minta server mencetak struk dapur juga (bentuk dan printer dapur diatur di web).
  final bool kitchen;

  PrinterPrefs copyWith({int? paper, int? copies, bool? autoPrint, bool? kitchen}) => PrinterPrefs(
        paper: paper ?? this.paper,
        copies: copies ?? this.copies,
        autoPrint: autoPrint ?? this.autoPrint,
        kitchen: kitchen ?? this.kitchen,
      );
}

class PrinterPrefsController extends Notifier<PrinterPrefs> {
  static const _paper = 'printer_paper_v1';
  static const _copies = 'printer_copies_v1';
  static const _auto = 'printer_auto_v1';
  static const _kitchen = 'printer_kitchen_v1';
  bool _dirty = false;

  @override
  PrinterPrefs build() {
    _load();
    return const PrinterPrefs();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (_dirty) return;
    state = PrinterPrefs(
      paper: const [0, 58, 80].contains(p.getInt(_paper)) ? p.getInt(_paper)! : 0,
      copies: (p.getInt(_copies) ?? 1).clamp(1, 3),
      autoPrint: p.getBool(_auto) ?? false,
      kitchen: p.getBool(_kitchen) ?? true,
    );
  }

  Future<void> update(PrinterPrefs next) async {
    _dirty = true;
    state = next;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_paper, next.paper);
    await p.setInt(_copies, next.copies.clamp(1, 3));
    await p.setBool(_auto, next.autoPrint);
    await p.setBool(_kitchen, next.kitchen);
  }
}

final printerPrefsProvider = NotifierProvider<PrinterPrefsController, PrinterPrefs>(PrinterPrefsController.new);
