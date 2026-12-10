import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'order_models.dart';

/// Mengganti isi order yang masih Open (PUT /orders/{uuid}). Harga dihitung ulang server.
class OrderEditRepository {
  OrderEditRepository(this._dio);
  final Dio _dio;

  Future<OrderDto> update(String uuid, Map<String, dynamic> body) async {
    try {
      final r = await _dio.put('/orders/$uuid', data: body);
      return OrderDto.fromJson(r.data as Map<String, dynamic>);
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

final orderEditRepositoryProvider = Provider((ref) => OrderEditRepository(ref.watch(dioProvider)));
