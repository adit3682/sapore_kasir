import 'package:flutter_test/flutter_test.dart';
import 'package:sapore_kasir/features/catalog/catalog_controller.dart';
import 'package:sapore_kasir/features/catalog/catalog_item.dart';
import 'package:sapore_kasir/features/orders/order_detail.dart';

Map<String, dynamic> _order(String status) => {
      'uuid': 'u1', 'number': 'ORD-1', 'status': status, 'subtotal': '100000.00', 'tax_rate': '10.00',
      'tax_amount': '10000.00', 'service_rate': '5.00', 'service_amount': '5000.00', 'total': '115000.00',
      'items': [
        {'order_item_id': 1, 'returned_qty': '1.00', 'type': 'menu', 'item_id': 1, 'name': 'Nasi Goreng',
         'unit_price': '40000.00', 'qty': '3.00', 'line_total': '120000.00'},
      ],
    };

void main() {
  test('CatalogItem membaca image_url dan menyimpannya ke cache', () {
    final it = CatalogItem.fromJson({
      'type': 'menu', 'id': 1, 'code': 'MN-1', 'name': 'Sapi BBQ', 'category': 'Main',
      'price': '90000.00', 'is_active': true, 'image_url': 'https://x.test/storage/menu-images/a.jpg',
    });
    expect(it.imageUrl, endsWith('a.jpg'));
    expect(CatalogItem.fromJson(it.toJson()).imageUrl, it.imageUrl);
    expect(CatalogItem.fromJson({...it.toJson(), 'image_url': null}).imageUrl, isNull);
  });

  test('mergeCatalog mempertahankan foto dari server', () {
    final a = CatalogItem(type: 'menu', id: 1, code: 'A', name: 'A', category: 'X', price: 1, isActive: true);
    final changed = CatalogItem(type: 'menu', id: 1, code: 'A', name: 'A', category: 'X', price: 1, isActive: true, imageUrl: 'https://x/a.jpg');
    expect(mergeCatalog([a], [changed]).single.imageUrl, 'https://x/a.jpg');
  });

  test('CatalogState: sisa porsi default kosong (tanpa batas)', () {
    expect(const CatalogState().remaining, isEmpty);
    expect(const CatalogState(remaining: {'menu-1': 7}).remaining['menu-1'], 7);
  });

  test("order berstatus 'returned' tetap dianggap dibayar: struk dan retur lanjutan tersedia", () {
    final o = OrderDetail.fromJson(_order('returned'));
    expect(o.isPaid, isTrue);
    expect(o.isReturned, isTrue);
    expect(o.canStillReturn, isTrue); // masih ada sisa 2 dari 3
    expect(OrderDetail.fromJson(_order('paid')).isReturned, isFalse);
    expect(OrderDetail.fromJson(_order('open')).isPaid, isFalse);
  });
}
