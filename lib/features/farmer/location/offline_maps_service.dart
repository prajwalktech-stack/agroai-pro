import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Map tile for offline storage
class MapTile {
  final int x;
  final int y;
  final int zoom;
  final String filePath;
  final DateTime downloadedAt;

  const MapTile({
    required this.x,
    required this.y,
    required this.zoom,
    required this.filePath,
    required this.downloadedAt,
  });

  String get tileKey => '${zoom}_${x}_$y';

  Map<String, dynamic> toJson() {
    return {
      'x': x,
      'y': y,
      'zoom': zoom,
      'filePath': filePath,
      'downloadedAt': downloadedAt.toIso8601String(),
    };
  }

  factory MapTile.fromJson(Map<String, dynamic> json) {
    return MapTile(
      x: json['x'] as int,
      y: json['y'] as int,
      zoom: json['zoom'] as int,
      filePath: json['filePath'] as String,
      downloadedAt: DateTime.parse(json['downloadedAt'] as String),
    );
  }
}

/// Offline map region
class OfflineMapRegion {
  final String id;
  final String name;
  final LatLng center;
  final double radiusKm;
  final List<int> zoomLevels;
  final DateTime createdAt;
  final DateTime? lastUpdated;
  final int tileCount;
  final double sizeInMB;
  final String? userId;

  const OfflineMapRegion({
    required this.id,
    required this.name,
    required this.center,
    required this.radiusKm,
    required this.zoomLevels,
    required this.createdAt,
    this.lastUpdated,
    required this.tileCount,
    required this.sizeInMB,
    this.userId,
  });

  factory OfflineMapRegion.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final centerData = data['center'] as GeoPoint;

    return OfflineMapRegion(
      id: doc.id,
      name: data['name'] as String,
      center: LatLng(centerData.latitude, centerData.longitude),
      radiusKm: (data['radiusKm'] as num).toDouble(),
      zoomLevels: (data['zoomLevels'] as List<dynamic>).cast<int>(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      lastUpdated: data['lastUpdated'] != null
          ? (data['lastUpdated'] as Timestamp).toDate()
          : null,
      tileCount: data['tileCount'] as int,
      sizeInMB: (data['sizeInMB'] as num).toDouble(),
      userId: data['userId'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'center': GeoPoint(center.latitude, center.longitude),
      'radiusKm': radiusKm,
      'zoomLevels': zoomLevels,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': lastUpdated != null
          ? Timestamp.fromDate(lastUpdated!)
          : null,
      'tileCount': tileCount,
      'sizeInMB': sizeInMB,
      'userId': userId,
    };
  }
}

/// Cached POI (Point of Interest)
class CachedPOI {
  final String id;
  final String name;
  final LatLng location;
  final String type; // store, field, custom
  final String? address;
  final String? phone;
  final Map<String, dynamic>? metadata;
  final DateTime cachedAt;

  const CachedPOI({
    required this.id,
    required this.name,
    required this.location,
    required this.type,
    this.address,
    this.phone,
    this.metadata,
    required this.cachedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'location': {
        'latitude': location.latitude,
        'longitude': location.longitude,
      },
      'type': type,
      'address': address,
      'phone': phone,
      'metadata': metadata,
      'cachedAt': cachedAt.toIso8601String(),
    };
  }

  factory CachedPOI.fromJson(Map<String, dynamic> json) {
    final locationData = json['location'] as Map<String, dynamic>;
    return CachedPOI(
      id: json['id'] as String,
      name: json['name'] as String,
      location: LatLng(
        locationData['latitude'] as double,
        locationData['longitude'] as double,
      ),
      type: json['type'] as String,
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
      cachedAt: DateTime.parse(json['cachedAt'] as String),
    );
  }
}

/// Download progress
class DownloadProgress {
  final int totalTiles;
  final int downloadedTiles;
  final double totalSizeMB;
  final double downloadedSizeMB;
  final bool isComplete;

  const DownloadProgress({
    required this.totalTiles,
    required this.downloadedTiles,
    required this.totalSizeMB,
    required this.downloadedSizeMB,
    required this.isComplete,
  });

  double get progress {
    if (totalTiles == 0) return 0;
    return downloadedTiles / totalTiles;
  }

  double get percentComplete => progress * 100;
}

/// Offline maps service
class OfflineMapsService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final SharedPreferences _prefs;

  OfflineMapsService({
    required SharedPreferences prefs,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _prefs = prefs;

  static Future<OfflineMapsService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return OfflineMapsService(prefs: prefs);
  }

  CollectionReference get _regionsCollection =>
      _firestore.collection('offline_map_regions');

  String? get _currentUserId => _auth.currentUser?.uid;

  // Keys for SharedPreferences
  static const String _tilesKey = 'offline_map_tiles';
  static const String _poisKey = 'offline_cached_pois';

  /// Download map tiles for a region
  Future<void> downloadRegion({
    required String name,
    required LatLng center,
    required double radiusKm,
    List<int> zoomLevels = const [12, 13, 14, 15],
    required Function(DownloadProgress) onProgress,
  }) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not authenticated');

    // Calculate tiles needed
    final tiles = _calculateTilesToDownload(center, radiusKm, zoomLevels);
    final totalTiles = tiles.length;

    developer.log('Starting download of $totalTiles tiles');

    int downloadedTiles = 0;
    double downloadedSizeMB = 0;
    const estimatedTileSizeKB = 15; // Approximate tile size

    // Download tiles (in a real implementation, use actual tile server)
    for (final tile in tiles) {
      try {
        // NOTE: This is a placeholder. In real implementation:
        // 1. Download from actual tile server (e.g., OpenStreetMap, Mapbox)
        // 2. Handle rate limiting
        // 3. Use proper HTTP client with retry logic
        await _downloadTile(tile);

        downloadedTiles++;
        downloadedSizeMB += estimatedTileSizeKB / 1024;

        onProgress(
          DownloadProgress(
            totalTiles: totalTiles,
            downloadedTiles: downloadedTiles,
            totalSizeMB: (totalTiles * estimatedTileSizeKB) / 1024,
            downloadedSizeMB: downloadedSizeMB,
            isComplete: downloadedTiles == totalTiles,
          ),
        );

        // Rate limiting - don't overwhelm the server
        await Future.delayed(const Duration(milliseconds: 100));
      } catch (e) {
        developer.log('Error downloading tile ${tile.tileKey}: $e');
      }
    }

    // Save region info
    await _saveRegion(
      name: name,
      center: center,
      radiusKm: radiusKm,
      zoomLevels: zoomLevels,
      tileCount: downloadedTiles,
      sizeInMB: downloadedSizeMB,
    );

    developer.log(
      'Downloaded $downloadedTiles tiles (${downloadedSizeMB.toStringAsFixed(2)} MB)',
    );
  }

  List<MapTile> _calculateTilesToDownload(
    LatLng center,
    double radiusKm,
    List<int> zoomLevels,
  ) {
    final tiles = <MapTile>[];

    for (final zoom in zoomLevels) {
      // Calculate tile range
      final centerTile = _latLngToTile(center, zoom);
      final tileRadius = _calculateTileRadius(radiusKm, zoom);

      for (
        int x = centerTile.x - tileRadius;
        x <= centerTile.x + tileRadius;
        x++
      ) {
        for (
          int y = centerTile.y - tileRadius;
          y <= centerTile.y + tileRadius;
          y++
        ) {
          // Check if tile is within circular region
          final tileCenter = _tileToLatLng(x, y, zoom);
          final distance = _calculateDistance(center, tileCenter);

          if (distance <= radiusKm) {
            tiles.add(
              MapTile(
                x: x,
                y: y,
                zoom: zoom,
                filePath: '',
                downloadedAt: DateTime.now(),
              ),
            );
          }
        }
      }
    }

    return tiles;
  }

  ({int x, int y}) _latLngToTile(LatLng latLng, int zoom) {
    final n = 1 << zoom;
    final latRad = latLng.latitude * math.pi / 180;

    final x = ((latLng.longitude + 180.0) / 360.0 * n).floor();
    final y =
        ((1.0 - math.log(math.tan(latRad) + (1 / math.cos(latRad))) / math.pi) /
                2.0 *
                n)
            .floor();

    return (x: x, y: y);
  }

  LatLng _tileToLatLng(int x, int y, int zoom) {
    final n = 1 << zoom;
    final lon = x / n * 360.0 - 180.0;
    final piY = math.pi * (1.0 - 2.0 * y / n);
    final latRad = math.atan((math.exp(piY) - math.exp(-piY)) / 2);
    final lat = latRad * 180.0 / math.pi;

    return LatLng(lat, lon);
  }

  int _calculateTileRadius(double radiusKm, int zoom) {
    // Approximate: at zoom 15, 1 tile ≈ 1.2 km
    // Each zoom level doubles the number of tiles
    const kmPerTileAtZoom15 = 1.2;
    final kmPerTile = kmPerTileAtZoom15 * (1 << (15 - zoom));
    return (radiusKm / kmPerTile).ceil();
  }

  double _calculateDistance(LatLng point1, LatLng point2) {
    const double earthRadius = 6371; // km

    final lat1 = point1.latitude * math.pi / 180;
    final lat2 = point2.latitude * math.pi / 180;
    final dLat = (point2.latitude - point1.latitude) * math.pi / 180;
    final dLon = (point2.longitude - point1.longitude) * math.pi / 180;

    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  Future<void> _downloadTile(MapTile tile) async {
    // NOTE: This is a placeholder implementation
    // In production, you would:
    // 1. Use a proper tile server URL (OpenStreetMap, Mapbox, etc.)
    // 2. Download the actual tile image
    // 3. Store it in app documents directory
    // 4. Handle caching and expiration

    final directory = await getApplicationDocumentsDirectory();
    final tilesDir = Directory('${directory.path}/map_tiles/${tile.zoom}');
    await tilesDir.create(recursive: true);

    final filePath = '${tilesDir.path}/${tile.x}_${tile.y}.png';

    // Simulate tile download
    final file = File(filePath);
    await file.writeAsBytes([]);

    // Save tile metadata
    await _saveTileMetadata(tile.copyWith(filePath: filePath));
  }

  Future<void> _saveTileMetadata(MapTile tile) async {
    final tilesJson = _prefs.getString(_tilesKey) ?? '{}';
    final tiles = json.decode(tilesJson) as Map<String, dynamic>;

    tiles[tile.tileKey] = tile.toJson();

    await _prefs.setString(_tilesKey, json.encode(tiles));
  }

  Future<void> _saveRegion({
    required String name,
    required LatLng center,
    required double radiusKm,
    required List<int> zoomLevels,
    required int tileCount,
    required double sizeInMB,
  }) async {
    final userId = _currentUserId;
    if (userId == null) return;

    final region = OfflineMapRegion(
      id: '',
      name: name,
      center: center,
      radiusKm: radiusKm,
      zoomLevels: zoomLevels,
      createdAt: DateTime.now(),
      tileCount: tileCount,
      sizeInMB: sizeInMB,
      userId: userId,
    );

    await _regionsCollection.add(region.toFirestore());
  }

  /// Get downloaded regions
  Stream<List<OfflineMapRegion>> getDownloadedRegions() {
    final userId = _currentUserId;
    if (userId == null) return Stream.value([]);

    return _regionsCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => OfflineMapRegion.fromFirestore(doc))
              .toList();
        });
  }

  /// Delete a downloaded region
  Future<void> deleteRegion(String regionId) async {
    // Delete tiles (implementation depends on tile storage structure)
    // Delete metadata
    await _regionsCollection.doc(regionId).delete();

    developer.log('Deleted region: $regionId');
  }

  /// Cache POIs for offline use
  Future<void> cachePOIs(List<CachedPOI> pois) async {
    final poisJson = pois.map((p) => p.toJson()).toList();
    await _prefs.setString(_poisKey, json.encode(poisJson));

    developer.log('Cached ${pois.length} POIs');
  }

  /// Get cached POIs
  Future<List<CachedPOI>> getCachedPOIs() async {
    final poisJson = _prefs.getString(_poisKey);
    if (poisJson == null) return [];

    final poisList = json.decode(poisJson) as List<dynamic>;
    return poisList
        .map((p) => CachedPOI.fromJson(p as Map<String, dynamic>))
        .toList();
  }

  /// Get POIs near a location (from cache)
  Future<List<CachedPOI>> getNearbyPOIs(
    LatLng location,
    double radiusKm,
  ) async {
    final allPOIs = await getCachedPOIs();

    return allPOIs.where((poi) {
      final distance = _calculateDistance(location, poi.location);
      return distance <= radiusKm;
    }).toList();
  }

  /// Check if a location has offline maps available
  Future<bool> hasOfflineMaps(LatLng location, int zoom) async {
    final tile = _latLngToTile(location, zoom);
    final tileKey = '${zoom}_${tile.x}_${tile.y}';

    final tilesJson = _prefs.getString(_tilesKey) ?? '{}';
    final tiles = json.decode(tilesJson) as Map<String, dynamic>;

    return tiles.containsKey(tileKey);
  }

  /// Get total storage used by offline maps
  Future<double> getTotalStorageMB() async {
    final directory = await getApplicationDocumentsDirectory();
    final tilesDir = Directory('${directory.path}/map_tiles');

    if (!await tilesDir.exists()) return 0;

    int totalBytes = 0;
    await for (final entity in tilesDir.list(recursive: true)) {
      if (entity is File) {
        totalBytes += await entity.length();
      }
    }

    return totalBytes / (1024 * 1024);
  }

  /// Clear all offline map data
  Future<void> clearAllOfflineMaps() async {
    final directory = await getApplicationDocumentsDirectory();
    final tilesDir = Directory('${directory.path}/map_tiles');

    if (await tilesDir.exists()) {
      await tilesDir.delete(recursive: true);
    }

    await _prefs.remove(_tilesKey);
    await _prefs.remove(_poisKey);

    developer.log('Cleared all offline maps');
  }
}

extension on MapTile {
  MapTile copyWith({
    int? x,
    int? y,
    int? zoom,
    String? filePath,
    DateTime? downloadedAt,
  }) {
    return MapTile(
      x: x ?? this.x,
      y: y ?? this.y,
      zoom: zoom ?? this.zoom,
      filePath: filePath ?? this.filePath,
      downloadedAt: downloadedAt ?? this.downloadedAt,
    );
  }
}
