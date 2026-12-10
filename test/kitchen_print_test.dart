import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sapore_kasir/features/kitchen/kitchen_repository.dart';
import 'package:sapore_kasir/features/printing/printer_controller.dart';
import 'package:sapore_kasir/features/printing/thermal_printer.dart';

class _FakePrinter implements ThermalPrinter {
  _FakePrinter({this.canWrite = true});
  final bool canWrite;
  bool connected = false;
  @override
  Future<bool> ensurePermission() async => true;
  @override
  Future<List<PrinterDevice>> pairedDevices() async => const [];
  @override
  Future<bool> isConnected() async => connected;
  @override
  Future<bool> connect(String mac) async => connected = true;
  @override
  Future<bool> write(List<int> bytes) async => canWrite;
  @override
  Future<void> disconnect() async => connected = false;
}

class _FakeKitchen extends KitchenRepository {
  _FakeKitchen({this.fail = false}) : super(Dio());
  final bool fail;
  final calls = <String>[];
  @override
  Future<bool> printKitchen(String orderUuid, {bool afterReceipt = false}) async {
    calls.add('$orderUuid:$afterReceipt');
    if (fail) throw Exception('offline');
    return true;
  }
}

const _receipt = {
  'kind': 'order', 'business': 'SAPORÉ', 'paper': 58, 'number': 'ORD-1', 'date': '20/11/2026 10:15',
  'lines': [], 'subtotal': '0', 'tax_rate': '10', 'tax': '0', 'service_rate': '5', 'service': '0', 'total': '0',
  'payment_method': 'Tunai', 'amount_paid': '0', 'change': '0', 'refunded_total': '0',
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ProviderContainer> ready(_FakePrinter p, _FakeKitchen k) async {
    final c = ProviderContainer(overrides: [
      thermalPrinterProvider.overrideWithValue(p),
      kitchenRepositoryProvider.overrideWithValue(k),
    ]);
    await c.read(printerControllerProvider.notifier).select(const PrinterDevice('RPP02N', 'AA:BB'));
    return c;
  }

  test('struk order tercetak -> dapur diminta ikut mencetak (trigger receipt)', () async {
    final k = _FakeKitchen();
    final c = await ready(_FakePrinter(), k);
    addTearDown(c.dispose);

    final err = await c.read(printerControllerProvider.notifier).printReceipt(_receipt, orderUuid: 'u1');
    await Future<void>.delayed(Duration.zero);

    expect(err, isNull);
    expect(k.calls, ['u1:true']);
  });

  test('struk retur (tanpa orderUuid) tidak memicu dapur', () async {
    final k = _FakeKitchen();
    final c = await ready(_FakePrinter(), k);
    addTearDown(c.dispose);

    await c.read(printerControllerProvider.notifier).printReceipt(_receipt);
    await Future<void>.delayed(Duration.zero);
    expect(k.calls, isEmpty);
  });

  test('cetak struk gagal -> dapur tidak dipanggil', () async {
    final k = _FakeKitchen();
    final c = await ready(_FakePrinter(canWrite: false), k);
    addTearDown(c.dispose);

    final err = await c.read(printerControllerProvider.notifier).printReceipt(_receipt, orderUuid: 'u1');
    await Future<void>.delayed(Duration.zero);
    expect(err, contains('Gagal mengirim'));
    expect(k.calls, isEmpty);
  });

  test('server dapur gagal tidak mengganggu hasil cetak struk kasir', () async {
    final k = _FakeKitchen(fail: true);
    final c = await ready(_FakePrinter(), k);
    addTearDown(c.dispose);

    final err = await c.read(printerControllerProvider.notifier).printReceipt(_receipt, orderUuid: 'u1');
    await Future<void>.delayed(Duration.zero);
    expect(err, isNull);
    expect(k.calls.length, 1);
  });
}
