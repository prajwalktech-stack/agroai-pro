import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'product_aggregator.dart';

class OrderItem {
  final String productId;
  final int qty;
  // Store full product details for order history display
  final String? productTitle;
  final String? productBrand;
  final String? productPack;
  final String? productSource;
  final int? productPricePaise;

  const OrderItem({
    required this.productId,
    required this.qty,
    this.productTitle,
    this.productBrand,
    this.productPack,
    this.productSource,
    this.productPricePaise,
  });

  /// Create OrderItem from AggregatedProduct
  factory OrderItem.fromProduct(AggregatedProduct product, {int qty = 1}) {
    return OrderItem(
      productId: product.id,
      qty: qty,
      productTitle: product.title,
      productBrand: product.brand,
      productPack: product.pack,
      productSource: product.sourceName,
      productPricePaise: product.pricePaise,
    );
  }

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'qty': qty,
    if (productTitle != null) 'productTitle': productTitle,
    if (productBrand != null) 'productBrand': productBrand,
    if (productPack != null) 'productPack': productPack,
    if (productSource != null) 'productSource': productSource,
    if (productPricePaise != null) 'productPricePaise': productPricePaise,
  };

  static OrderItem fromJson(Map<String, dynamic> j) => OrderItem(
    productId: j['productId'] as String,
    qty: j['qty'] as int,
    productTitle: j['productTitle'] as String?,
    productBrand: j['productBrand'] as String?,
    productPack: j['productPack'] as String?,
    productSource: j['productSource'] as String?,
    productPricePaise: j['productPricePaise'] as int?,
  );
}

class Order {
  final String id;
  final DateTime placedAt;
  final List<OrderItem> items;
  final int totalPaise;
  final String status; // e.g., Paid, Delivered

  const Order({
    required this.id,
    required this.placedAt,
    required this.items,
    required this.totalPaise,
    required this.status,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'placedAt': placedAt.toIso8601String(),
    'items': items.map((e) => e.toJson()).toList(),
    'totalPaise': totalPaise,
    'status': status,
  };

  static Order fromJson(Map<String, dynamic> j) => Order(
    id: j['id'] as String,
    placedAt: DateTime.parse(j['placedAt'] as String),
    items: (j['items'] as List)
        .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    totalPaise: j['totalPaise'] as int,
    status: j['status'] as String,
  );
}

class OrdersRepository {
  OrdersRepository._();
  static const _key = 'agri_store_orders_v1';
  static final OrdersRepository instance = OrdersRepository._();

  Future<List<Order>> load() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final list = (jsonDecode(raw) as List)
        .map((e) => Order.fromJson(e as Map<String, dynamic>))
        .toList();
    return list..sort((a, b) => b.placedAt.compareTo(a.placedAt));
  }

  Future<void> save(List<Order> orders) async {
    final sp = await SharedPreferences.getInstance();
    final raw = jsonEncode(orders.map((e) => e.toJson()).toList());
    await sp.setString(_key, raw);
  }

  Future<void> clear() => save(const []);
}
