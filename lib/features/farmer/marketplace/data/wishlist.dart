import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'product_aggregator.dart';

/// Wishlist item storing full product details
class WishlistItem {
  final String id;
  final String title;
  final String description;
  final String brand;
  final String category;
  final int pricePaise;
  final String pack;
  final String imageUrl;
  final ProductSource source;
  final String productUrl;
  final double rating;
  final int reviewCount;
  final bool inStock;
  final String? discount;
  final DateTime addedAt;

  const WishlistItem({
    required this.id,
    required this.title,
    required this.description,
    required this.brand,
    required this.category,
    required this.pricePaise,
    required this.pack,
    required this.imageUrl,
    required this.source,
    required this.productUrl,
    required this.rating,
    required this.reviewCount,
    required this.inStock,
    this.discount,
    required this.addedAt,
  });

  /// Create from AggregatedProduct
  factory WishlistItem.fromProduct(AggregatedProduct product) {
    return WishlistItem(
      id: product.id,
      title: product.title,
      description: product.description,
      brand: product.brand,
      category: product.category,
      pricePaise: product.pricePaise,
      pack: product.pack,
      imageUrl: product.imageUrl,
      source: product.source,
      productUrl: product.productUrl,
      rating: product.rating,
      reviewCount: product.reviewCount,
      inStock: product.inStock,
      discount: product.discount,
      addedAt: DateTime.now(),
    );
  }

  /// Convert to AggregatedProduct
  AggregatedProduct toProduct() {
    return AggregatedProduct(
      id: id,
      title: title,
      description: description,
      brand: brand,
      category: category,
      pricePaise: pricePaise,
      pack: pack,
      imageUrl: imageUrl,
      source: source,
      productUrl: productUrl,
      rating: rating,
      reviewCount: reviewCount,
      inStock: inStock,
      discount: discount,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'brand': brand,
    'category': category,
    'pricePaise': pricePaise,
    'pack': pack,
    'imageUrl': imageUrl,
    'source': source.name,
    'productUrl': productUrl,
    'rating': rating,
    'reviewCount': reviewCount,
    'inStock': inStock,
    'discount': discount,
    'addedAt': addedAt.toIso8601String(),
  };

  static WishlistItem fromJson(Map<String, dynamic> json) {
    return WishlistItem(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      brand: json['brand'] as String,
      category: json['category'] as String,
      pricePaise: json['pricePaise'] as int,
      pack: json['pack'] as String,
      imageUrl: json['imageUrl'] as String,
      source: ProductSource.values.firstWhere(
        (e) => e.name == json['source'],
        orElse: () => ProductSource.amazon,
      ),
      productUrl: json['productUrl'] as String,
      rating: (json['rating'] as num).toDouble(),
      reviewCount: json['reviewCount'] as int,
      inStock: json['inStock'] as bool,
      discount: json['discount'] as String?,
      addedAt: DateTime.parse(json['addedAt'] as String),
    );
  }
}

/// Repository for managing wishlist items
class WishlistRepository {
  WishlistRepository._();
  static const _key = 'agri_store_wishlist_v1';
  static final WishlistRepository instance = WishlistRepository._();

  Future<List<WishlistItem>> load() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final list = (jsonDecode(raw) as List)
        .map((e) => WishlistItem.fromJson(e as Map<String, dynamic>))
        .toList();
    // Sort by most recently added
    return list..sort((a, b) => b.addedAt.compareTo(a.addedAt));
  }

  Future<void> save(List<WishlistItem> items) async {
    final sp = await SharedPreferences.getInstance();
    final raw = jsonEncode(items.map((e) => e.toJson()).toList());
    await sp.setString(_key, raw);
  }

  /// Add item to wishlist
  Future<void> add(AggregatedProduct product) async {
    final current = await load();
    // Check if already exists
    if (current.any((item) => item.id == product.id)) {
      return; // Already in wishlist
    }
    final newItem = WishlistItem.fromProduct(product);
    await save([newItem, ...current]);
  }

  /// Remove item from wishlist
  Future<void> remove(String productId) async {
    final current = await load();
    final updated = current.where((item) => item.id != productId).toList();
    await save(updated);
  }

  /// Check if product is in wishlist
  Future<bool> contains(String productId) async {
    final current = await load();
    return current.any((item) => item.id == productId);
  }

  /// Toggle wishlist status
  Future<bool> toggle(AggregatedProduct product) async {
    final isInWishlist = await contains(product.id);
    if (isInWishlist) {
      await remove(product.id);
      return false;
    } else {
      await add(product);
      return true;
    }
  }

  Future<void> clear() => save(const []);

  /// Get count of items in wishlist
  Future<int> count() async {
    final items = await load();
    return items.length;
  }
}
