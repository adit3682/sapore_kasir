import 'package:flutter_test/flutter_test.dart';
import 'package:sapore_kasir/features/orders/order_detail.dart';
import 'package:sapore_kasir/features/orders/pending_orders_page.dart';
import 'package:sapore_kasir/features/orders/pending_queue.dart';
import 'package:sapore_kasir/features/pos/checkout_edit.dart';

PendingOrder _pending(Map<String, dynamic> payload) =>
    PendingOrder(uuid: 'u', payload: payload, createdAt: DateTime(2026, 12, 9));

Map<String, dynamic> _order(String status, {int? table}) => {
      'uuid': 'u1', 'number': 'ORD-1', 'status': status, 'subtotal': '40000.00', 'tax_rate': '10.00',
      'tax_amount': '4000.00', 'service_rate': '5.00', 'service_amount': '2000.00', 'total': '46000.00',
      'order_type': 'dine_in', 'table_label': 'Meja 7', 'dining_table_id': table,
      'items': [
        {'order_item_id': 1, 'type': 'menu', 'item_id': 5, 'name': 'Nasi Goreng', 'unit_price': '40000.00', 'qty': '1.00', 'line_total': '40000.00'},
      ],
    };

void main() {
  test('antrean: order yang disimpan tanpa bayar ditandai belum dibayar', () {
    final saved = _pending({'uuid': 'u', 'items': [{'type': 'menu', 'id': 1, 'qty': 2}]});
    expect(pendingTitle(saved), '2 item · Belum dibayar (disimpan)');

    final paid = _pending({'uuid': 'u', 'items': [{'type': 'menu', 'id': 1, 'qty': 1}], 'pay': {'method': 'qris'}});
    expect(pendingTitle(paid), '1 item · QRIS');
  });

  test('OrderDetail membaca meja terpilih untuk mode ubah', () {
    final o = OrderDetail.fromJson(_order('open', table: 7));
    expect(o.isOpen, isTrue);
    expect(o.diningTableId, 7);
    expect(o.items.single.itemId, 5);
    expect(OrderDetail.fromJson(_order('open')).diningTableId, isNull);
  });

  test('CheckoutEdit membawa data order yang diubah', () {
    const e = CheckoutEdit(uuid: 'u1', orderType: 'dine_in', tableId: 7, tableLabel: 'Meja 7');
    expect((e.uuid, e.orderType, e.tableId, e.tableLabel), ('u1', 'dine_in', 7, 'Meja 7'));
  });
}
