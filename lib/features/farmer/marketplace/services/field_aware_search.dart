import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import '../data/marketplace_store.dart';

/// Extension for field-aware marketplace search
extension FieldAwareSearch on List<MarketplaceStore> {
  /// Sort stores by distance to a specific field location
  List<MarketplaceStore> sortByDistanceToField({
    required LatLng fieldLocation,
    bool ascending = true,
  }) {
    final storesWithDistance = map((store) {
      final distance = Geolocator.distanceBetween(
        fieldLocation.latitude,
        fieldLocation.longitude,
        store.location.latitude,
        store.location.longitude,
      );
      return _StoreDistance(store: store, distance: distance);
    }).toList();

    storesWithDistance.sort((a, b) {
      final comparison = a.distance.compareTo(b.distance);
      return ascending ? comparison : -comparison;
    });

    return storesWithDistance.map((sd) => sd.store).toList();
  }

  /// Score stores based on multiple factors related to field
  List<MarketplaceStore> scoreByFieldRelevance({
    required LatLng fieldLocation,
    String? searchQuery,
    List<String>? requiredProductCategories,
    double maxDistanceKm = 50,
  }) {
    final scoredStores = map((store) {
      double score = 0;

      // Distance score (closer is better) - 40% weight
      final distance =
          Geolocator.distanceBetween(
            fieldLocation.latitude,
            fieldLocation.longitude,
            store.location.latitude,
            store.location.longitude,
          ) /
          1000; // Convert to km

      if (distance > maxDistanceKm) {
        return _ScoredStore(store: store, score: 0, distance: distance);
      }

      final distanceScore = (1 - (distance / maxDistanceKm)) * 40;
      score += distanceScore;

      // Product availability score - 30% weight
      if (requiredProductCategories != null &&
          requiredProductCategories.isNotEmpty) {
        final availableCategories = store.inventory
            .where((p) => p.status == StockStatus.inStock)
            .map((p) => p.category)
            .toSet();

        final matchCount = requiredProductCategories
            .where((cat) => availableCategories.contains(cat))
            .length;

        final productScore =
            (matchCount / requiredProductCategories.length) * 30;
        score += productScore;
      }

      // Rating score - 20% weight
      final ratingScore = (store.rating ?? 0) * 4; // Max 20 points (5 * 4)
      score += ratingScore;

      // Search query match - 10% weight
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        bool matches = false;

        // Check store name
        if (store.name.toLowerCase().contains(query)) {
          matches = true;
        }

        // Check product names
        if (!matches) {
          matches = store.inventory.any(
            (p) =>
                p.productName.toLowerCase().contains(query) ||
                p.category.toLowerCase().contains(query),
          );
        }

        if (matches) {
          score += 10;
        }
      }

      return _ScoredStore(store: store, score: score, distance: distance);
    }).toList();

    // Filter out zero scores and sort by score
    scoredStores.removeWhere((ss) => ss.score == 0);
    scoredStores.sort((a, b) => b.score.compareTo(a.score));

    return scoredStores.map((ss) => ss.store).toList();
  }

  /// Find stores on the way from field to destination
  List<MarketplaceStore> findStoresOnRoute({
    required LatLng fieldLocation,
    required LatLng destination,
    double maxDeviationKm = 5,
  }) {
    return where((store) {
      final storeLatLng = LatLng(
        store.location.latitude,
        store.location.longitude,
      );

      final deviationDistance = _calculateDeviationFromRoute(
        start: fieldLocation,
        end: destination,
        point: storeLatLng,
      );

      return deviationDistance <= maxDeviationKm;
    }).toList();
  }

  /// Group stores by proximity to multiple fields
  Map<String, List<MarketplaceStore>> groupByNearestField({
    required Map<String, LatLng> fields, // fieldId -> location
    double maxDistanceKm = 10,
  }) {
    final result = <String, List<MarketplaceStore>>{};

    // Initialize empty lists for each field
    for (final fieldId in fields.keys) {
      result[fieldId] = [];
    }

    // Assign each store to nearest field(s)
    for (final store in this) {
      for (final entry in fields.entries) {
        final distance =
            Geolocator.distanceBetween(
              entry.value.latitude,
              entry.value.longitude,
              store.location.latitude,
              store.location.longitude,
            ) /
            1000;

        if (distance <= maxDistanceKm) {
          result[entry.key]!.add(store);
        }
      }
    }

    return result;
  }
}

/// Helper class for store with distance
class _StoreDistance {
  final MarketplaceStore store;
  final double distance;

  const _StoreDistance({required this.store, required this.distance});
}

/// Helper class for scored store
class _ScoredStore {
  final MarketplaceStore store;
  final double score;
  final double distance;

  const _ScoredStore({
    required this.store,
    required this.score,
    required this.distance,
  });
}

/// Calculate perpendicular distance from a point to a line segment
double _calculateDeviationFromRoute({
  required LatLng start,
  required LatLng end,
  required LatLng point,
}) {
  // Convert to radians
  final lat1 = start.latitude * 0.017453292519943295; // pi/180
  final lon1 = start.longitude * 0.017453292519943295;
  final lat2 = end.latitude * 0.017453292519943295;
  final lon2 = end.longitude * 0.017453292519943295;
  final latP = point.latitude * 0.017453292519943295;
  final lonP = point.longitude * 0.017453292519943295;

  // Calculate cross-track distance using perpendicular projection
  final y = (lat2 - lat1) * (latP - lat1) + (lon2 - lon1) * (lonP - lon1);
  final x = (lat2 - lat1) * (lat2 - lat1) + (lon2 - lon1) * (lon2 - lon1);

  if (x == 0) {
    // Start and end are the same point
    return Geolocator.distanceBetween(
          start.latitude,
          start.longitude,
          point.latitude,
          point.longitude,
        ) /
        1000;
  }

  final t = y / x;

  if (t < 0) {
    // Closest point is before start
    return Geolocator.distanceBetween(
          start.latitude,
          start.longitude,
          point.latitude,
          point.longitude,
        ) /
        1000;
  } else if (t > 1) {
    // Closest point is after end
    return Geolocator.distanceBetween(
          end.latitude,
          end.longitude,
          point.latitude,
          point.longitude,
        ) /
        1000;
  } else {
    // Closest point is on the line segment
    final closestLat = lat1 + t * (lat2 - lat1);
    final closestLon = lon1 + t * (lon2 - lon1);

    return Geolocator.distanceBetween(
          closestLat * 57.29577951308232, // 180/pi
          closestLon * 57.29577951308232,
          point.latitude,
          point.longitude,
        ) /
        1000;
  }
}

/// Field-aware search parameters
class FieldSearchParams {
  final LatLng? fieldLocation;
  final String? fieldName;
  final List<String>? requiredCategories;
  final double maxDistanceKm;
  final bool sortByDistance;
  final String? searchQuery;

  const FieldSearchParams({
    this.fieldLocation,
    this.fieldName,
    this.requiredCategories,
    this.maxDistanceKm = 50,
    this.sortByDistance = true,
    this.searchQuery,
  });

  bool get hasFieldContext => fieldLocation != null;
}

/// Enhanced marketplace search results with field context
class FieldAwareSearchResult {
  final List<MarketplaceStore> stores;
  final LatLng? fieldLocation;
  final double? averageDistance;
  final int totalResults;
  final String? fieldName;

  const FieldAwareSearchResult({
    required this.stores,
    this.fieldLocation,
    this.averageDistance,
    required this.totalResults,
    this.fieldName,
  });

  factory FieldAwareSearchResult.fromStores(
    List<MarketplaceStore> stores, {
    LatLng? fieldLocation,
    String? fieldName,
  }) {
    double? avgDistance;

    if (fieldLocation != null && stores.isNotEmpty) {
      final totalDistance = stores.fold<double>(0, (sum, store) {
        return sum +
            Geolocator.distanceBetween(
              fieldLocation.latitude,
              fieldLocation.longitude,
              store.location.latitude,
              store.location.longitude,
            );
      });
      avgDistance = totalDistance / stores.length / 1000; // km
    }

    return FieldAwareSearchResult(
      stores: stores,
      fieldLocation: fieldLocation,
      averageDistance: avgDistance,
      totalResults: stores.length,
      fieldName: fieldName,
    );
  }
}
