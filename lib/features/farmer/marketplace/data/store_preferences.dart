import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class RecentSearchEntry {
  final String query;
  final String? placeId;
  final String? label;
  final double? lat;
  final double? lon;
  final DateTime timestamp;

  RecentSearchEntry({
    required this.query,
    this.placeId,
    this.label,
    this.lat,
    this.lon,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'query': query,
    'placeId': placeId,
    'label': label,
    'lat': lat,
    'lon': lon,
    'timestamp': timestamp.toIso8601String(),
  };

  factory RecentSearchEntry.fromJson(Map<String, dynamic> json) =>
      RecentSearchEntry(
        query: json['query'] as String,
        placeId: json['placeId'] as String?,
        label: json['label'] as String?,
        lat: (json['lat'] as num?)?.toDouble(),
        lon: (json['lon'] as num?)?.toDouble(),
        timestamp: json['timestamp'] == null
            ? DateTime.now()
            : DateTime.parse(json['timestamp'] as String),
      );
}

class StorePreferences {
  static const _favoritesKey = 'marketplace.favorites.v1';
  static const _recentSearchesKey = 'marketplace.recentSearches.v1';
  static const _recentSearchLimit = 12;

  const StorePreferences._();

  static Future<Set<String>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_favoritesKey);
    if (list == null) return <String>{};
    return list.toSet();
  }

  static Future<void> saveFavorites(Set<String> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, favorites.toList());
  }

  static Future<List<RecentSearchEntry>> loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = prefs.getString(_recentSearchesKey);
    if (payload == null || payload.isEmpty) {
      return <RecentSearchEntry>[];
    }
    try {
      final raw = jsonDecode(payload);
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(RecentSearchEntry.fromJson)
            .toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      }
      return <RecentSearchEntry>[];
    } catch (_) {
      return <RecentSearchEntry>[];
    }
  }

  static Future<void> addRecentSearch(RecentSearchEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadRecentSearches();
    final filtered = existing
        .where(
          (e) =>
              !(e.placeId != null &&
                  entry.placeId != null &&
                  e.placeId == entry.placeId &&
                  e.query == entry.query),
        )
        .toList();
    filtered.insert(0, entry);
    if (filtered.length > _recentSearchLimit) {
      filtered.removeRange(_recentSearchLimit, filtered.length);
    }
    final encoded = jsonEncode(filtered.map((e) => e.toJson()).toList());
    await prefs.setString(_recentSearchesKey, encoded);
  }

  static Future<void> clearRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recentSearchesKey);
  }
}
