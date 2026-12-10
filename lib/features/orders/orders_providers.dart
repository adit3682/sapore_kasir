import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'order_detail.dart';
import 'orders_repository.dart';

/// Tidak autoDispose: dari layar kasir, ketukan pada ikon riwayat bisa langsung membuka filter "Open".
final historyStatusProvider = StateProvider<String?>((_) => null);
final historyDateProvider = StateProvider.autoDispose<DateTime>((_) => DateTime.now());

final orderListProvider = FutureProvider.autoDispose<List<OrderDetail>>((ref) {
  final status = ref.watch(historyStatusProvider);
  final date = ref.watch(historyDateProvider);
  // Order tersimpan (Open) ditampilkan semuanya, apa pun tanggalnya: bisa dibuat kemarin dan belum dibayar.
  return ref.watch(ordersRepositoryProvider).list(
        status: status,
        date: status == 'open' ? null : DateFormat('yyyy-MM-dd').format(date),
      );
});

/// Jumlah order tersimpan yang menunggu pembayaran (lencana di layar kasir). Diperbarui tiap 20 detik dan saat di-invalidate.
final openOrdersCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final timer = Timer(const Duration(seconds: 20), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final open = await ref.watch(ordersRepositoryProvider).list(status: 'open');
  return open.length;
});

final orderDetailProvider = FutureProvider.autoDispose.family<OrderDetail, String>(
  (ref, uuid) => ref.watch(ordersRepositoryProvider).get(uuid),
);

typedef ReceiptKey = ({String uuid, String? returnUuid});

final receiptProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, ReceiptKey>(
  (ref, k) => ref.watch(ordersRepositoryProvider).receipt(k.uuid, returnUuid: k.returnUuid),
);
