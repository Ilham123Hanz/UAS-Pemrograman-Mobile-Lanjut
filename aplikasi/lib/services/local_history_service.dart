// lib/services/local_history_service.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

typedef OrderMap = Map<String, dynamic>;
typedef OrderList = List<OrderMap>;

class LocalHistoryService {
  static const String _storageKey = 'local_order_histories_v1';

  /// Simulasi: pesanan berubah dari Diproses ke Dikirim setelah 30 detik.
  /// Status Selesai hanya diubah customer lewat tombol "Pesanan Sudah Diterima".
  static const Duration _shipAfter = Duration(seconds: 30);

  Future<OrderList> getLocalOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];

      final OrderList result = [];
      for (final item in decoded) {
        if (item is Map) {
          result.add(OrderMap.from(item));
        }
      }
      return result;
    } catch (_) {
      return [];
    }
  }

  Future<void> _write(OrderList orders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(orders));
  }

  Future<void> saveOrder(OrderMap order) async {
    final current = await getLocalOrders();

    final orderId = (order['id'] ?? '').toString();
    final OrderList updated = [
      order,
      ...current.where((item) => (item['id'] ?? '').toString() != orderId),
    ];

    await _write(updated);
  }

  /// Mengubah status satu pesanan lokal.
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    final current = await getLocalOrders();

    final OrderList updated = current.map((item) {
      if ((item['id'] ?? '').toString() == orderId) {
        return {
          ...item,
          'status': newStatus,
        };
      }
      return item;
    }).toList();

    await _write(updated);
  }

  /// Pesanan dengan status Diproses berubah menjadi Dikirim
  /// setelah [_shipAfter] sejak pesanan dibuat. Status lain tidak diubah.
  Future<OrderList> syncLocalStatuses() async {
    final current = await getLocalOrders();
    final now = DateTime.now();
    var changed = false;

    final OrderList updated = current.map((order) {
      if ((order['status'] ?? '').toString() != 'Diproses') return order;

      final created = DateTime.tryParse((order['createdAtIso'] ?? '').toString());
      if (created == null) return order;
      if (now.difference(created) < _shipAfter) return order;

      changed = true;
      return {...order, 'status': 'Dikirim'};
    }).toList();

    if (changed) await _write(updated);
    return updated;
  }

  Future<void> clearLocalOrders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
