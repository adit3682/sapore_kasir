import 'package:flutter_test/flutter_test.dart';
import 'package:sapore_kasir/features/orders/order_models.dart';
import 'package:sapore_kasir/features/tables/tables_repository.dart';

void main() {
  test('TablesInfo membaca enabled, required, dan status tiap meja', () {
    final info = TablesInfo.fromJson({
      'enabled': true,
      'required': true,
      'data': [
        {'id': 2, 'name': 'Meja 2', 'area': 'Indoor', 'capacity': 4, 'occupied': false, 'state': 'free', 'selectable': true, 'order_number': null},
        {'id': 10, 'name': 'Meja 10', 'area': null, 'capacity': 6, 'occupied': true, 'state': 'open', 'selectable': false, 'order_number': 'ORD-2026-00012'},
        {'id': 11, 'name': 'Meja 11', 'area': null, 'capacity': 2, 'occupied': true, 'state': 'seated', 'selectable': true, 'order_number': 'ORD-2026-00013'},
      ],
    });
    expect(info.enabled && info.required, isTrue);
    expect(info.tables.length, 3);
    expect(info.tables[1].state, 'open');
    expect(info.tables[1].selectable, isFalse);
    expect(info.tables[2].isSeated, isTrue);
    expect(info.tables[2].selectable, isTrue);
    expect(info.tables[2].orderNumber, 'ORD-2026-00013');
  });

  test('server lama tanpa state: terisi dianggap belum dibayar dan tidak bisa dipilih', () {
    final t = DiningTableDto.fromJson({'id': 1, 'name': 'Meja 1', 'capacity': 4, 'occupied': true});
    expect(t.state, 'open');
    expect(t.selectable, isFalse);
    final free = DiningTableDto.fromJson({'id': 2, 'name': 'Meja 2', 'capacity': 4, 'occupied': false});
    expect((free.state, free.selectable), ('free', true));
  });

  test('TablesInfo bawaan: fitur mati', () {
    final info = TablesInfo.fromJson({'enabled': false, 'required': false, 'data': []});
    expect(info.enabled, isFalse);
    expect(const TablesInfo().tables, isEmpty);
  });

  test('OrderDraft mengirim dining_table_id hanya bila ada', () {
    final withTable = OrderDraft(uuid: 'x', orderType: 'dine_in', items: const [], diningTableId: 7).toJson();
    expect(withTable['dining_table_id'], 7);
    final without = OrderDraft(uuid: 'x', orderType: 'take_away', items: const []).toJson();
    expect(without.containsKey('dining_table_id'), isFalse);
  });
}
