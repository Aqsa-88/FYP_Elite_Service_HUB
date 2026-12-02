import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/validators.dart';

/// Represents a single scheduled service item inside the customer's multi-service cart.
class CartItem {
  final String id;
  final String serviceId;
  final String providerId;
  final String title;
  final String categoryId;
  final String location;
  final String description;
  final String unitPrice;
  final String scheduledDate;
  final String scheduledTime;
  final String frequency;
  final String? serviceImage;

  const CartItem({
    required this.id,
    required this.serviceId,
    required this.providerId,
    required this.title,
    required this.categoryId,
    required this.location,
    required this.description,
    required this.unitPrice,
    required this.scheduledDate,
    required this.scheduledTime,
    this.frequency = 'One-Time',
    this.serviceImage,
  });

  double get numericPrice => AppValidators.extractNumericPrice(unitPrice);

  double get frequencyDiscount => AppValidators.calculateFrequencyDiscount(
        frequency: frequency,
        grossAmount: numericPrice,
      );

  double get netAmount {
    final val = numericPrice - frequencyDiscount;
    return val < 0 ? 0 : val;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'serviceId': serviceId,
        'providerId': providerId,
        'title': title,
        'categoryId': categoryId,
        'location': location,
        'description': description,
        'unitPrice': unitPrice,
        'scheduledDate': scheduledDate,
        'scheduledTime': scheduledTime,
        'frequency': frequency,
        if (serviceImage != null) 'serviceImage': serviceImage,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: (json['id'] ?? '').toString(),
      serviceId: (json['serviceId'] ?? '').toString(),
      providerId: (json['providerId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      unitPrice: (json['unitPrice'] ?? '0').toString(),
      scheduledDate: (json['scheduledDate'] ?? '').toString(),
      scheduledTime: (json['scheduledTime'] ?? '').toString(),
      frequency: (json['frequency'] ?? 'One-Time').toString(),
      serviceImage: json['serviceImage']?.toString(),
    );
  }
}

/// Manages persistent multi-service booking cart & combo bundle discounts (`5%` extra off on 2+ items).
class CartService extends ChangeNotifier {
  CartService._();
  static final CartService instance = CartService._();

  static const String _prefKey = 'elite_service_cart_v1';
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get isEmpty => _items.isEmpty;

  double get totalGross => _items.fold(0.0, (sum, item) => sum + item.numericPrice);

  double get totalFrequencyDiscount =>
      _items.fold(0.0, (sum, item) => sum + item.frequencyDiscount);

  /// Multi-service bundle bonus: extra 5% discount automatically when 2+ services are checked out together.
  double get multiBundleDiscount {
    if (_items.length < 2) return 0.0;
    final afterFreq = totalGross - totalFrequencyDiscount;
    if (afterFreq <= 0) return 0.0;
    return (afterFreq * 0.05).roundToDouble();
  }

  double get payableSubtotal {
    final val = totalGross - totalFrequencyDiscount - multiBundleDiscount;
    return val < 0 ? 0.0 : val;
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _items
          ..clear()
          ..addAll(
            decoded
                .whereType<Map>()
                .map((e) => CartItem.fromJson(Map<String, dynamic>.from(e))),
          );
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefKey,
        jsonEncode(_items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// Adds or replaces an item matching the same service + date + time slot.
  Future<void> addItem(CartItem item) async {
    _items.removeWhere(
      (existing) =>
          existing.serviceId == item.serviceId &&
          existing.scheduledDate == item.scheduledDate &&
          existing.scheduledTime == item.scheduledTime,
    );
    _items.add(item);
    notifyListeners();
    await _persist();
  }

  Future<void> removeItem(String itemId) async {
    _items.removeWhere((e) => e.id == itemId);
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    _items.clear();
    notifyListeners();
    await _persist();
  }
}
