import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapore_kasir/features/orders/order_detail.dart';
import 'package:sapore_kasir/features/orders/orders_providers.dart';
import 'package:sapore_kasir/features/orders/orders_repository.dart';

OrderDetail _o(String uuid) => OrderDetail.fromJson({
      'uuid': uuid, 'number': 'ORD-$uuid', 'status': 'open', 'subtotal': '1', 'tax_rate': '10', 'tax_amount': '0',
      'service_rate': '5', 'service_amount': '0', 'total': '1', 'items': [],
    });

class _FakeOrders extends OrdersRepository {
  _FakeOrders() : super(Dio());
  final calls = <({String? status, String? date})>[];
  @override
  Future<List<OrderDetail>> list({String? status, String? date}) async {
    calls.add((status: status, date: date));
    return status == 'open' ? [_o('a'), _o('b')] : [];
  }
}

void main() {
  test('jumlah order tersimpan dihitung dari semua order Open, tanpa batas tanggal', () async {
    final fake = _FakeOrders();
    final c = ProviderContainer(overrides: [ordersRepositoryProvider.overrideWithValue(fake)]);
    addTearDown(c.dispose);

    expect(await c.read(openOrdersCountProvider.future), 2);
    expect(fake.calls.single.status, 'open');
    expect(fake.calls.single.date, isNull);
  });

  test('filter Open tidak mengirim tanggal; filter lain tetap per tanggal', () async {
    final fake = _FakeOrders();
    final c = ProviderContainer(overrides: [ordersRepositoryProvider.overrideWithValue(fake)]);
    addTearDown(c.dispose);
    final sub = c.listen(orderListProvider, (_, __) {});
    addTearDown(sub.close);

    c.read(historyStatusProvider.notifier).state = 'open';
    await c.read(orderListProvider.future);
    expect(fake.calls.last.date, isNull);

    c.read(historyStatusProvider.notifier).state = 'paid';
    await c.read(orderListProvider.future);
    expect(fake.calls.last.status, 'paid');
    expect(fake.calls.last.date, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
  });
}
