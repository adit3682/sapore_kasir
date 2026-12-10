import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';

class KitchenRepository {
  KitchenRepository(this._dio);
  final Dio _dio;

  /// Meminta server mencetak struk dapur (printer jaringan di dapur).
  /// [afterReceipt] true = dipanggil setelah struk kasir tercetak: server hanya mencetak bila pengaturannya
  /// "ikut tercetak saat struk dicetak" dan order belum pernah ke dapur. false = tombol manual (selalu cetak).
  /// Mengembalikan true bila server membuat pekerjaan cetak.
  Future<bool> printKitchen(String orderUuid, {bool afterReceipt = false}) async {
    try {
      final r = await _dio.post(
        '/orders/$orderUuid/print-kitchen',
        queryParameters: {if (afterReceipt) 'trigger': 'receipt'},
      );
      return (r.data as Map)['printed'] == true;
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

final kitchenRepositoryProvider = Provider((ref) => KitchenRepository(ref.watch(dioProvider)));
