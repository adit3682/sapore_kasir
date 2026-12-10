import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';

class DiningTableDto {
  DiningTableDto({
    required this.id,
    required this.name,
    required this.area,
    required this.capacity,
    required this.occupied,
    required this.state,
    required this.selectable,
    this.orderNumber,
  });

  final int id;
  final String name;
  final String? area;
  final int capacity;
  final bool occupied;

  /// free = kosong, open = ada order belum dibayar, seated = sudah dibayar tetapi pelanggan masih duduk.
  final String state;

  /// open tidak bisa dipilih (order lain belum dibayar); seated boleh (tambah pesanan).
  final bool selectable;
  final String? orderNumber;

  bool get isSeated => state == 'seated';

  factory DiningTableDto.fromJson(Map<String, dynamic> j) {
    final occupied = j['occupied'] as bool? ?? false;
    return DiningTableDto(
      id: j['id'] as int,
      name: '${j['name']}',
      area: j['area'] as String?,
      capacity: (j['capacity'] as num?)?.toInt() ?? 0,
      occupied: occupied,
      // Server lama belum mengirim state/selectable: terisi dianggap open (tidak bisa dipilih).
      state: j['state'] as String? ?? (occupied ? 'open' : 'free'),
      selectable: j['selectable'] as bool? ?? !occupied,
      orderNumber: j['order_number'] as String?,
    );
  }
}

/// `enabled` false = server tidak memakai manajemen meja; `required` true = Dine In wajib pilih meja.
class TablesInfo {
  const TablesInfo({this.enabled = false, this.required = false, this.tables = const []});
  final bool enabled;
  final bool required;
  final List<DiningTableDto> tables;

  factory TablesInfo.fromJson(Map<String, dynamic> j) => TablesInfo(
        enabled: j['enabled'] as bool? ?? false,
        required: j['required'] as bool? ?? false,
        tables: ((j['data'] as List?) ?? const [])
            .map((e) => DiningTableDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class TablesRepository {
  TablesRepository(this._dio);
  final Dio _dio;

  Future<TablesInfo> fetch() async {
    try {
      final r = await _dio.get('/tables');
      return TablesInfo.fromJson(r.data as Map<String, dynamic>);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Kosongkan meja yang sudah dibayar (pelanggan pergi). Server menolak bila masih ada order belum dibayar.
  Future<void> release(int tableId) async {
    try {
      await _dio.post('/tables/$tableId/release');
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

final tablesRepositoryProvider = Provider((ref) => TablesRepository(ref.watch(dioProvider)));

/// Daftar meja terbaru. Gagal (offline) = error; layar checkout lalu jalan tanpa pilihan meja.
final tablesProvider = FutureProvider.autoDispose<TablesInfo>((ref) => ref.watch(tablesRepositoryProvider).fetch());
