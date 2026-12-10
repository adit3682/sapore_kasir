import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Data order tersimpan yang sedang diubah. Diisi dari detail order, dibaca (lalu dikosongkan) oleh layar checkout.
class CheckoutEdit {
  const CheckoutEdit({required this.uuid, required this.orderType, this.tableId, this.tableLabel = ''});
  final String uuid;
  final String orderType; // dine_in | take_away
  final int? tableId;
  final String tableLabel;
}

final checkoutEditProvider = StateProvider<CheckoutEdit?>((_) => null);
