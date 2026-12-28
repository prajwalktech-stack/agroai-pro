import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'store_category.dart';

enum StockStatus { inStock, low, unavailable }

extension StockStatusExt on StockStatus {
  String get label {
    switch (this) {
      case StockStatus.inStock:
        return 'In stock';
      case StockStatus.low:
        return 'Low';
      case StockStatus.unavailable:
        return 'Unavailable';
    }
  }

  int get priority {
    switch (this) {
      case StockStatus.inStock:
        return 2;
      case StockStatus.low:
        return 1;
      case StockStatus.unavailable:
        return 0;
    }
  }

  String get storageValue {
    switch (this) {
      case StockStatus.inStock:
        return 'inStock';
      case StockStatus.low:
        return 'low';
      case StockStatus.unavailable:
        return 'unavailable';
    }
  }
}

StockStatus parseStockStatus(String? value) {
  switch (value) {
    case 'low':
      return StockStatus.low;
    case 'unavailable':
      return StockStatus.unavailable;
    case 'inStock':
    default:
      return StockStatus.inStock;
  }
}

class StoreInventoryEntry {
  final String productName;
  final String category;
  final StockStatus status;
  final DateTime updatedAt;

  const StoreInventoryEntry({
    required this.productName,
    required this.category,
    required this.status,
    required this.updatedAt,
  });

  StoreInventoryEntry copyWith({
    String? productName,
    String? category,
    StockStatus? status,
    DateTime? updatedAt,
  }) => StoreInventoryEntry(
    productName: productName ?? this.productName,
    category: category ?? this.category,
    status: status ?? this.status,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'productName': productName,
    'category': category,
    'status': status.storageValue,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory StoreInventoryEntry.fromJson(Map<String, dynamic> json) =>
      StoreInventoryEntry(
        productName: json['productName'] as String,
        category: json['category'] as String? ?? 'Other',
        status: parseStockStatus(json['status'] as String? ?? ''),
        updatedAt: json['updatedAt'] == null
            ? DateTime.now()
            : DateTime.parse(json['updatedAt'] as String),
      );
}

class StoreInventoryRepository {
  static const _storageKey = 'marketplace.inventory.v1';

  const StoreInventoryRepository._();

  static Future<Map<String, List<StoreInventoryEntry>>> _loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      return {};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded.map(
          (key, value) => MapEntry(
            key,
            (value as List)
                .whereType<Map<String, dynamic>>()
                .map(StoreInventoryEntry.fromJson)
                .toList()
              ..sort((a, b) => b.status.priority.compareTo(a.status.priority)),
          ),
        );
      }
    } catch (_) {
      return {};
    }
    return {};
  }

  static Future<void> _persist(
    Map<String, List<StoreInventoryEntry>> payload,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = payload.map(
      (key, value) => MapEntry(key, value.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(_storageKey, jsonEncode(encoded));
  }

  static Future<List<StoreInventoryEntry>> loadInventory(
    String placeId, {
    required StoreCategory category,
  }) async {
    final cache = await _loadAll();
    final cached = cache[placeId];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    final generated = _generateDefaultInventory(category);
    cache[placeId] = generated;
    await _persist(cache);
    return generated;
  }

  static Future<void> saveInventory(
    String placeId,
    List<StoreInventoryEntry> entries,
  ) async {
    final cache = await _loadAll();
    cache[placeId] = entries
      ..sort((a, b) => b.status.priority.compareTo(a.status.priority));
    await _persist(cache);
  }

  static List<StoreInventoryEntry> _generateDefaultInventory(
    StoreCategory category,
  ) {
    final catalog = CatalogService.instance;
    final rand = Random();
    final categoryName = switch (category) {
      StoreCategory.agricultural => 'Fertilizers',
      StoreCategory.fertilizer => 'Fertilizers',
      StoreCategory.machinery => 'Tools and Machinery',
      StoreCategory.seeds => 'Seeds',
      StoreCategory.mandis => 'Cattle Feed',
      StoreCategory.veterinary => 'Cattle Feed',
      StoreCategory.pesticides => 'Pesticides',
      StoreCategory.irrigation => 'Tools and Machinery',
      StoreCategory.organic => 'Organic Crop Nutrition',
      StoreCategory.dairy => 'Cattle Feed',
      StoreCategory.poultry => 'Cattle Feed',
      StoreCategory.greenhouse => 'Tools and Machinery',
      StoreCategory.tools => 'Tools and Machinery',
      StoreCategory.storage => 'Tools and Machinery',
      StoreCategory.testing => 'Pesticides',
      StoreCategory.repair => 'Tools and Machinery',
      StoreCategory.insurance => 'Fertilizers',
    };

    final items = catalog
        .byCategorySorted(categoryName, sort: Sort.popularity)
        .take(5)
        .toList();

    if (items.isEmpty) {
      return [
        StoreInventoryEntry(
          productName: 'Urea',
          category: categoryName,
          status: StockStatus.inStock,
          updatedAt: DateTime.now(),
        ),
      ];
    }

    final shuffled = items..shuffle(rand);
    final statuses = [
      StockStatus.inStock,
      StockStatus.low,
      StockStatus.unavailable,
    ];

    return List.generate(
      min(shuffled.length, 3),
      (index) => StoreInventoryEntry(
        productName: shuffled[index].title,
        category: shuffled[index].category,
        status: statuses[index % statuses.length],
        updatedAt: DateTime.now(),
      ),
    );
  }
}
