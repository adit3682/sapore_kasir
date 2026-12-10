import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'catalog_item.dart';

class CatalogRepository {
  CatalogRepository(this._dio);
  final Dio _dio;

  /// Tanpa [updatedSince]: semua item aktif. Dengan: item yang berubah (termasuk yang dinonaktifkan).
  /// `dailyStock` = sisa porsi hari ini (kunci "menu-ID"/"package-ID"), selalu lengkap, bukan delta.
  Future<({String serverTime, List<CatalogItem> items, Map<String, int> dailyStock})> fetch({String? updatedSince}) async {
    try {
      final r = await _dio.get('/catalog', queryParameters: {
        if (updatedSince != null) 'updated_since': updatedSince,
      });
      final list = (r.data['data'] as List)
          .map((e) => CatalogItem.fromJson(e as Map<String, dynamic>))
          .toList();
      final stock = <String, int>{};
      final raw = r.data['daily_stock'];
      if (raw is Map) raw.forEach((k, v) => stock['$k'] = (v as num).toInt());
      return (serverTime: r.data['server_time'] as String, items: list, dailyStock: stock);
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

final catalogRepositoryProvider = Provider((ref) => CatalogRepository(ref.watch(dioProvider)));
