import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sapore_kasir/features/kitchen/kitchen_repository.dart';
import 'package:sapore_kasir/features/printing/printer_controller.dart';
import 'package:sapore_kasir/features/printing/printer_prefs.dart';
import 'package:sapore_kasir/features/printing/thermal_printer.dart';

class _FakePrinter implements ThermalPrinter {
  bool connected = false;
  List<int> last = const [];
  @override
  Future<bool> ensurePermission() async => true;
  @override
  Future<List<PrinterDevice>> pairedDevices() async => const [];
  @override
  Future<bool> isConnected() async => connected;
  @override
  Future<bool> connect(String mac) async => connected = true;
  @override
  Future<bool> write(List<int> bytes) async {
    last = bytes;
    return true;
  }
  @override
  Future<void> disconnect() async => connected = false;
}

class _FakeKitchen extends KitchenRepository {
  _FakeKitchen() : super(Dio());
  final calls = <String>[];
  @override
  Future<bool> printKitchen(String orderUuid, {bool afterReceipt = false}) async {
    calls.add(orderUuid);
    return true;
  }
}

const _receipt = {
  'kind': 'order', 'business': 'SAPORÉ', 'paper': 80, 'number': 'ORD-1', 'date': '20/11/2026 10:15',
  'lines': [], 'subtotal': '0', 'tax_rate': '10', 'tax': '0', 'service_rate': '5', 'service': '0', 'total': '0',
  'payment_method': 'Tunai', 'amount_paid': '0', 'change': '0', 'refunded_total': '0',
};

int _count(List<int> bytes, List<int> pattern) {
  var n = 0;
  for (var i = 0; i + pattern.length <= bytes.length; i++) {
    var ok = true;
    for (var j = 0; j < pattern.length; j++) {
      if (bytes[i + j] != pattern[j]) {
        ok = false;
        break;
      }
    }
    if (ok) n++;
  }
  return n;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<(ProviderContainer, _FakePrinter, _FakeKitchen)> ready() async {
    final p = _FakePrinter();
    final k = _FakeKitchen();
    final c = ProviderContainer(overrides: [
      thermalPrinterProvider.overrideWithValue(p),
      kitchenRepositoryProvider.overrideWithValue(k),
    ]);
    await c.read(printerControllerProvider.notifier).select(const PrinterDevice('RPP02N', 'AA:BB'));
    return (c, p, k);
  }

  test('jumlah salinan menggandakan cetakan (tiap salinan diawali reset printer)', () async {
    final (c, printer, _) = await ready();
    addTearDown(c.dispose);
    await c.read(printerPrefsProvider.notifier).update(const PrinterPrefs(copies: 1));
    await c.read(printerControllerProvider.notifier).printReceipt(_receipt);
    expect(_count(printer.last, [0x1B, 0x40]), 1);

    await c.read(printerPrefsProvider.notifier).update(const PrinterPrefs(copies: 3));
    await c.read(printerControllerProvider.notifier).printReceipt(_receipt);
    expect(_count(printer.last, [0x1B, 0x40]), 3);
  });

  test('opsi dapur dimatikan: server dapur tidak dipanggil', () async {
    final (c, _, kitchen) = await ready();
    addTearDown(c.dispose);

    await c.read(printerPrefsProvider.notifier).update(const PrinterPrefs(kitchen: false));
    await c.read(printerControllerProvider.notifier).printReceipt(_receipt, orderUuid: 'u1');
    await Future<void>.delayed(Duration.zero);
    expect(kitchen.calls, isEmpty);

    await c.read(printerPrefsProvider.notifier).update(const PrinterPrefs(kitchen: true));
    await c.read(printerControllerProvider.notifier).printReceipt(_receipt, orderUuid: 'u2');
    await Future<void>.delayed(Duration.zero);
    expect(kitchen.calls, ['u2']);
  });

  test('pengaturan cetak tersimpan dan dibaca kembali', () async {
    final c1 = ProviderContainer();
    await c1.read(printerPrefsProvider.notifier).update(const PrinterPrefs(paper: 58, copies: 2, autoPrint: true, kitchen: false));
    c1.dispose();

    final c2 = ProviderContainer();
    addTearDown(c2.dispose);
    c2.read(printerPrefsProvider); // memulai pemuatan
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final p = c2.read(printerPrefsProvider);
    expect((p.paper, p.copies, p.autoPrint, p.kitchen), (58, 2, true, false));
  });

  test('bawaan: ikuti server, 1 salinan, tidak otomatis, dapur ikut', () {
    const p = PrinterPrefs();
    expect((p.paper, p.copies, p.autoPrint, p.kitchen), (0, 1, false, true));
  });
}
