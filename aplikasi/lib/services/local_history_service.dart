// lib/services/local_history_service.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

typedef OrderMap = Map<String, dynamic>;
typedef OrderList = List<OrderMap>;

class LocalHistoryService {
  static const String _storageKey = 'local_order_histories_v1';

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

  Future<void> saveOrder(OrderMap order) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getLocalOrders();

    final orderId = (order['id'] ?? '').toString();
    final OrderList updated = [
      order,
      ...current.where((item) => (item['id'] ?? '').toString() != orderId),
    ];

    await prefs.setString(_storageKey, jsonEncode(updated));
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    final prefs = await SharedPreferences.getInstance();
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

    await prefs.setString(_storageKey, jsonEncode(updated));
  }

  Future<void> clearLocalOrders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
