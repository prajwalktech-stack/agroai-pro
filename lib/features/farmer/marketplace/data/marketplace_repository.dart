import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';

import 'marketplace_store.dart';

class MarketplaceRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  MarketplaceRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  // Collection references
  CollectionReference get _storesCollection =>
      _firestore.collection('marketplace_stores');

  CollectionReference? get _favoritesCollection {
    final userId = _currentUserId;
    if (userId == null) return null;
    return _firestore
        .collection('farmers')
        .doc(userId)
        .collection('marketplace_favorites');
  }

  CollectionReference? get _recentSearchesCollection {
    final userId = _currentUserId;
    if (userId == null) return null;
    return _firestore
        .collection('farmers')
        .doc(userId)
        .collection('marketplace_searches');
  }

  String? get _currentUserId => _auth.currentUser?.uid;

  // ==================== STORE QUERIES ====================

  /// Search stores by free-text query with autocomplete support
  Stream<List<MarketplaceStore>> searchStores({
    required String query,
    GeoPoint? nearLocation,
    double radiusKm = 50.0,
    List<String>? categories,
    int limit = 50,
  }) {
    Query storeQuery = _storesCollection;

    // Filter by categories if specified
    if (categories != null && categories.isNotEmpty) {
      storeQuery = storeQuery.where('categories', arrayContainsAny: categories);
    }

    return storeQuery.limit(limit).snapshots().map((snapshot) {
      final stores = snapshot.docs
          .map((doc) => MarketplaceStore.fromFirestore(doc))
          .toList();

      // Filter by search query (name, description, categories, products)
      final queryLower = query.toLowerCase();
      final filtered = stores.where((store) {
        return store.name.toLowerCase().contains(queryLower) ||
            store.description.toLowerCase().contains(queryLower) ||
            store.categories.any(
              (cat) => cat.toLowerCase().contains(queryLower),
            ) ||
            store.inventory.any(
              (inv) =>
                  inv.productName.toLowerCase().contains(queryLower) ||
                  inv.category.toLowerCase().contains(queryLower),
            );
      }).toList();

      // Filter by location if specified
      if (nearLocation != null) {
        filtered.removeWhere((store) {
          final distance = _calculateDistance(
            nearLocation.latitude,
            nearLocation.longitude,
            store.latitude,
            store.longitude,
          );
          return distance > radiusKm;
        });

        // Sort by distance
        filtered.sort((a, b) {
          final distA = _calculateDistance(
            nearLocation.latitude,
            nearLocation.longitude,
            a.latitude,
            a.longitude,
          );
          final distB = _calculateDistance(
            nearLocation.latitude,
            nearLocation.longitude,
            b.latitude,
            b.longitude,
          );
          return distA.compareTo(distB);
        });
      }

      return filtered;
    });
  }

  /// Get nearby stores within radius
  Stream<List<MarketplaceStore>> getNearbyStores({
    required double latitude,
    required double longitude,
    double radiusKm = 50.0,
    List<String>? categories,
    int limit = 50,
  }) {
    // Calculate bounding box for initial filtering
    final boundingBox = _calculateBoundingBox(latitude, longitude, radiusKm);

    Query query = _storesCollection
        .where(
          'location',
          isGreaterThan: GeoPoint(
            boundingBox['minLat']!,
            boundingBox['minLon']!,
          ),
        )
        .where(
          'location',
          isLessThan: GeoPoint(boundingBox['maxLat']!, boundingBox['maxLon']!),
        );

    if (categories != null && categories.isNotEmpty) {
      query = query.where('categories', arrayContainsAny: categories);
    }

    return query.limit(limit).snapshots().map((snapshot) {
      final stores = snapshot.docs
          .map((doc) => MarketplaceStore.fromFirestore(doc))
          .toList();

      // Filter by exact distance
      final filtered = stores.where((store) {
        final distance = _calculateDistance(
          latitude,
          longitude,
          store.latitude,
          store.longitude,
        );
        return distance <= radiusKm;
      }).toList();

      // Sort by distance
      filtered.sort((a, b) {
        final distA = _calculateDistance(
          latitude,
          longitude,
          a.latitude,
          a.longitude,
        );
        final distB = _calculateDistance(
          latitude,
          longitude,
          b.latitude,
          b.longitude,
        );
        return distA.compareTo(distB);
      });

      return filtered;
    });
  }

  /// Get store by ID
  Stream<MarketplaceStore?> getStore(String storeId) {
    return _storesCollection.doc(storeId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return MarketplaceStore.fromFirestore(doc);
    });
  }

  /// Search stores by specific product
  Stream<List<MarketplaceStore>> searchByProduct({
    required String productName,
    GeoPoint? nearLocation,
    double radiusKm = 50.0,
    StockStatus? requiredStatus,
  }) {
    return searchStores(
      query: productName,
      nearLocation: nearLocation,
      radiusKm: radiusKm,
    ).map((stores) {
      // Further filter by product availability
      return stores.where((store) {
        return store.inventory.any((inv) {
          final hasProduct = inv.productName.toLowerCase().contains(
            productName.toLowerCase(),
          );
          if (!hasProduct) return false;
          if (requiredStatus == null) return true;
          return inv.status == requiredStatus;
        });
      }).toList();
    });
  }

  /// Get stores by category
  Stream<List<MarketplaceStore>> getStoresByCategory({
    required String category,
    GeoPoint? nearLocation,
    double radiusKm = 50.0,
  }) {
    return getNearbyStores(
      latitude: nearLocation?.latitude ?? 0,
      longitude: nearLocation?.longitude ?? 0,
      radiusKm: radiusKm,
      categories: [category],
    );
  }

  // ==================== FAVORITES ====================

  /// Get user's favorite stores
  Stream<List<FavoriteStore>> getFavorites() {
    final collection = _favoritesCollection;
    if (collection == null) return Stream.value([]);

    return collection.orderBy('addedAt', descending: true).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs
          .map((doc) => FavoriteStore.fromFirestore(doc))
          .toList();
    });
  }

  /// Check if store is favorited
  Stream<bool> isFavorite(String storeId) {
    final collection = _favoritesCollection;
    if (collection == null) return Stream.value(false);

    return collection
        .where('storeId', isEqualTo: storeId)
        .limit(1)
        .snapshots()
        .map((snapshot) => snapshot.docs.isNotEmpty);
  }

  /// Add store to favorites
  Future<void> addToFavorites({
    required String storeId,
    required String storeName,
    String? notes,
  }) async {
    final collection = _favoritesCollection;
    if (collection == null) throw Exception('User not authenticated');

    // Check if already exists
    final existing = await collection
        .where('storeId', isEqualTo: storeId)
        .limit(1)
        .get();

    if (existing.docs.isEmpty) {
      await collection.add({
        'storeId': storeId,
        'storeName': storeName,
        'addedAt': FieldValue.serverTimestamp(),
        'notes': notes,
      });
    }
  }

  /// Remove store from favorites
  Future<void> removeFromFavorites(String storeId) async {
    final collection = _favoritesCollection;
    if (collection == null) return;

    final docs = await collection.where('storeId', isEqualTo: storeId).get();

    for (final doc in docs.docs) {
      await doc.reference.delete();
    }
  }

  // ==================== RECENT SEARCHES ====================

  /// Get recent searches
  Stream<List<RecentSearch>> getRecentSearches({int limit = 10}) {
    final collection = _recentSearchesCollection;
    if (collection == null) return Stream.value([]);

    return collection
        .orderBy('searchedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => RecentSearch.fromFirestore(doc))
              .toList();
        });
  }

  /// Add to recent searches
  Future<void> addRecentSearch({
    required String query,
    String? placeId,
    String? category,
  }) async {
    final collection = _recentSearchesCollection;
    if (collection == null) return;

    // Remove duplicate if exists
    final existing = await collection
        .where('query', isEqualTo: query)
        .limit(1)
        .get();

    for (final doc in existing.docs) {
      await doc.reference.delete();
    }

    // Add new search
    await collection.add({
      'query': query,
      'placeId': placeId,
      'category': category,
      'searchedAt': FieldValue.serverTimestamp(),
    });

    // Keep only last 20 searches
    final allSearches = await collection
        .orderBy('searchedAt', descending: true)
        .get();

    if (allSearches.docs.length > 20) {
      for (var i = 20; i < allSearches.docs.length; i++) {
        await allSearches.docs[i].reference.delete();
      }
    }
  }

  /// Clear recent searches
  Future<void> clearRecentSearches() async {
    final collection = _recentSearchesCollection;
    if (collection == null) return;

    final searches = await collection.get();

    for (final doc in searches.docs) {
      await doc.reference.delete();
    }
  }

  // ==================== STORE MANAGEMENT ====================

  /// Create or update a store (for store owners/admins)
  Future<String> saveStore(MarketplaceStore store) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not authenticated');

    final data = store.toFirestore();
    data['ownerUserId'] = userId;
    data['lastUpdated'] = FieldValue.serverTimestamp();

    if (store.id.isEmpty) {
      // Create new
      data['createdAt'] = FieldValue.serverTimestamp();
      final doc = await _storesCollection.add(data);
      return doc.id;
    } else {
      // Update existing
      await _storesCollection.doc(store.id).set(data, SetOptions(merge: true));
      return store.id;
    }
  }

  /// Update store inventory
  Future<void> updateInventory({
    required String storeId,
    required List<ProductInventory> inventory,
  }) async {
    await _storesCollection.doc(storeId).update({
      'inventory': inventory.map((e) => e.toFirestore()).toList(),
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  /// Update single product status
  Future<void> updateProductStatus({
    required String storeId,
    required String productId,
    required StockStatus status,
  }) async {
    final doc = await _storesCollection.doc(storeId).get();
    if (!doc.exists) return;

    final store = MarketplaceStore.fromFirestore(doc);
    final updatedInventory = store.inventory.map((inv) {
      if (inv.productId == productId) {
        return ProductInventory(
          productId: inv.productId,
          productName: inv.productName,
          category: inv.category,
          status: status,
          price: inv.price,
          unit: inv.unit,
          lastUpdated: DateTime.now(),
        );
      }
      return inv;
    }).toList();

    await updateInventory(storeId: storeId, inventory: updatedInventory);
  }

  // ==================== UTILITY METHODS ====================

  /// Calculate distance between two points in kilometers
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2) / 1000;
  }

  /// Calculate bounding box for geolocation queries
  Map<String, double> _calculateBoundingBox(
    double lat,
    double lon,
    double radiusKm,
  ) {
    const earthRadiusKm = 6371.0;
    final latDelta = (radiusKm / earthRadiusKm) * (180 / math.pi);
    final lonDelta =
        (radiusKm / (earthRadiusKm * math.cos(lat * math.pi / 180))) *
        (180 / math.pi);

    return {
      'minLat': lat - latDelta,
      'maxLat': lat + latDelta,
      'minLon': lon - lonDelta,
      'maxLon': lon + lonDelta,
    };
  }

  /// Get distance from location to store
  double getDistanceToStore({
    required double fromLat,
    required double fromLon,
    required MarketplaceStore store,
  }) {
    return _calculateDistance(
      fromLat,
      fromLon,
      store.latitude,
      store.longitude,
    );
  }

  /// Get suggestions for autocomplete based on existing stores and products
  Future<List<String>> getSearchSuggestions(String query) async {
    if (query.trim().isEmpty) return [];

    final queryLower = query.toLowerCase();
    final suggestions = <String>{};

    // Get stores matching the query
    final storesSnapshot = await _storesCollection.limit(20).get();

    for (final doc in storesSnapshot.docs) {
      final store = MarketplaceStore.fromFirestore(doc);

      // Add store name if matches
      if (store.name.toLowerCase().contains(queryLower)) {
        suggestions.add(store.name);
      }

      // Add categories if match
      for (final category in store.categories) {
        if (category.toLowerCase().contains(queryLower)) {
          suggestions.add(category);
        }
      }

      // Add product names if match
      for (final inv in store.inventory) {
        if (inv.productName.toLowerCase().contains(queryLower)) {
          suggestions.add(inv.productName);
        }
      }
    }

    return suggestions.take(10).toList();
  }
}
