import 'dart:async';
import 'dart:developer' as developer;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Geofence types
enum GeofenceType { field, store, custom }

/// Geofence trigger
enum GeofenceTrigger {
  enter,
  exit,
  dwell, // Stay in area for certain duration
}

/// Geofence definition
class Geofence {
  final String id;
  final String name;
  final GeofenceType type;
  final LatLng center;
  final double radiusMeters;
  final List<LatLng>? polygon; // For non-circular geofences
  final GeofenceTrigger trigger;
  final int dwellTimeSeconds; // Required for dwell triggers
  final bool isActive;
  final String? userId;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

  const Geofence({
    required this.id,
    required this.name,
    required this.type,
    required this.center,
    required this.radiusMeters,
    this.polygon,
    required this.trigger,
    this.dwellTimeSeconds = 300, // 5 minutes default
    this.isActive = true,
    this.userId,
    required this.createdAt,
    this.metadata,
  });

  factory Geofence.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final centerData = data['center'] as GeoPoint;
    final polygonData = data['polygon'] as List<dynamic>?;

    return Geofence(
      id: doc.id,
      name: data['name'] as String,
      type: GeofenceType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => GeofenceType.custom,
      ),
      center: LatLng(centerData.latitude, centerData.longitude),
      radiusMeters: (data['radiusMeters'] as num).toDouble(),
      polygon: polygonData?.map((p) {
        final point = p as GeoPoint;
        return LatLng(point.latitude, point.longitude);
      }).toList(),
      trigger: GeofenceTrigger.values.firstWhere(
        (e) => e.name == data['trigger'],
        orElse: () => GeofenceTrigger.enter,
      ),
      dwellTimeSeconds: data['dwellTimeSeconds'] as int? ?? 300,
      isActive: data['isActive'] as bool? ?? true,
      userId: data['userId'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'type': type.name,
      'center': GeoPoint(center.latitude, center.longitude),
      'radiusMeters': radiusMeters,
      'polygon': polygon
          ?.map((p) => GeoPoint(p.latitude, p.longitude))
          .toList(),
      'trigger': trigger.name,
      'dwellTimeSeconds': dwellTimeSeconds,
      'isActive': isActive,
      'userId': userId,
      'createdAt': Timestamp.fromDate(createdAt),
      'metadata': metadata,
    };
  }

  bool containsPoint(LatLng point) {
    if (polygon != null && polygon!.isNotEmpty) {
      return _isPointInPolygon(point, polygon!);
    } else {
      return _calculateDistance(point, center) <= radiusMeters;
    }
  }

  bool _isPointInPolygon(LatLng point, List<LatLng> polygon) {
    bool inside = false;
    final x = point.latitude;
    final y = point.longitude;

    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final xi = polygon[i].latitude;
      final yi = polygon[i].longitude;
      final xj = polygon[j].latitude;
      final yj = polygon[j].longitude;

      final intersect =
          ((yi > y) != (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi) + xi);

      if (intersect) inside = !inside;
    }

    return inside;
  }

  double _calculateDistance(LatLng point1, LatLng point2) {
    return Geolocator.distanceBetween(
      point1.latitude,
      point1.longitude,
      point2.latitude,
      point2.longitude,
    );
  }
}

/// Geofence event
class GeofenceEvent {
  final String id;
  final String geofenceId;
  final String geofenceName;
  final GeofenceTrigger trigger;
  final LatLng location;
  final DateTime timestamp;
  final String? userId;
  final Map<String, dynamic>? metadata;

  const GeofenceEvent({
    required this.id,
    required this.geofenceId,
    required this.geofenceName,
    required this.trigger,
    required this.location,
    required this.timestamp,
    this.userId,
    this.metadata,
  });

  factory GeofenceEvent.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final locationData = data['location'] as GeoPoint;

    return GeofenceEvent(
      id: doc.id,
      geofenceId: data['geofenceId'] as String,
      geofenceName: data['geofenceName'] as String,
      trigger: GeofenceTrigger.values.firstWhere(
        (e) => e.name == data['trigger'],
        orElse: () => GeofenceTrigger.enter,
      ),
      location: LatLng(locationData.latitude, locationData.longitude),
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      userId: data['userId'] as String?,
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'geofenceId': geofenceId,
      'geofenceName': geofenceName,
      'trigger': trigger.name,
      'location': GeoPoint(location.latitude, location.longitude),
      'timestamp': Timestamp.fromDate(timestamp),
      'userId': userId,
      'metadata': metadata,
    };
  }
}

/// Geofencing service with real-time monitoring
class GeofencingService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  GeofencingService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference get _geofencesCollection =>
      _firestore.collection('geofences');
  CollectionReference get _eventsCollection =>
      _firestore.collection('geofence_events');

  String? get _currentUserId => _auth.currentUser?.uid;

  // Track current state for dwell detection
  final Map<String, DateTime> _entryTimes = {};
  final Map<String, bool> _currentlyInside = {};

  /// Create a geofence
  Future<String> createGeofence(Geofence geofence) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not authenticated');

    final data = geofence.toFirestore();
    data['userId'] = userId;

    final doc = await _geofencesCollection.add(data);
    return doc.id;
  }

  /// Update a geofence
  Future<void> updateGeofence(String id, Geofence geofence) async {
    await _geofencesCollection.doc(id).update(geofence.toFirestore());
  }

  /// Delete a geofence
  Future<void> deleteGeofence(String id) async {
    await _geofencesCollection.doc(id).delete();
  }

  /// Get user's geofences
  Stream<List<Geofence>> getGeofences() {
    final userId = _currentUserId;
    if (userId == null) return Stream.value([]);

    return _geofencesCollection
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Geofence.fromFirestore(doc))
              .toList();
        });
  }

  /// Get geofence events (history)
  Stream<List<GeofenceEvent>> getGeofenceEvents({
    String? geofenceId,
    int limit = 50,
  }) {
    final userId = _currentUserId;
    if (userId == null) return Stream.value([]);

    Query query = _eventsCollection
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(limit);

    if (geofenceId != null) {
      query = query.where('geofenceId', isEqualTo: geofenceId);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => GeofenceEvent.fromFirestore(doc))
          .toList();
    });
  }

  /// Start monitoring geofences
  StreamSubscription<Position> startMonitoring({
    required List<Geofence> geofences,
    required Function(GeofenceEvent) onEvent,
    int locationUpdateIntervalSeconds = 10,
  }) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
        timeLimit: Duration(seconds: locationUpdateIntervalSeconds),
      ),
    ).listen((position) {
      final currentLocation = LatLng(position.latitude, position.longitude);
      _checkGeofences(currentLocation, geofences, onEvent);
    });
  }

  void _checkGeofences(
    LatLng location,
    List<Geofence> geofences,
    Function(GeofenceEvent) onEvent,
  ) {
    for (final geofence in geofences) {
      if (!geofence.isActive) continue;

      final isInside = geofence.containsPoint(location);
      final wasInside = _currentlyInside[geofence.id] ?? false;

      // Entry trigger
      if (isInside && !wasInside && geofence.trigger == GeofenceTrigger.enter) {
        _triggerEvent(geofence, location, GeofenceTrigger.enter, onEvent);
        _entryTimes[geofence.id] = DateTime.now();
      }

      // Exit trigger
      if (!isInside && wasInside && geofence.trigger == GeofenceTrigger.exit) {
        _triggerEvent(geofence, location, GeofenceTrigger.exit, onEvent);
        _entryTimes.remove(geofence.id);
      }

      // Dwell trigger
      if (isInside && geofence.trigger == GeofenceTrigger.dwell) {
        final entryTime = _entryTimes[geofence.id];
        if (entryTime != null) {
          final dwellDuration = DateTime.now().difference(entryTime);
          if (dwellDuration.inSeconds >= geofence.dwellTimeSeconds) {
            _triggerEvent(geofence, location, GeofenceTrigger.dwell, onEvent);
            // Reset to avoid repeated triggers
            _entryTimes[geofence.id] = DateTime.now();
          }
        } else if (isInside && !wasInside) {
          _entryTimes[geofence.id] = DateTime.now();
        }
      }

      _currentlyInside[geofence.id] = isInside;
    }
  }

  void _triggerEvent(
    Geofence geofence,
    LatLng location,
    GeofenceTrigger trigger,
    Function(GeofenceEvent) onEvent,
  ) {
    final event = GeofenceEvent(
      id: '',
      geofenceId: geofence.id,
      geofenceName: geofence.name,
      trigger: trigger,
      location: location,
      timestamp: DateTime.now(),
      userId: _currentUserId,
      metadata: geofence.metadata,
    );

    // Save to Firestore
    _saveEvent(event);

    // Trigger callback
    onEvent(event);

    developer.log('Geofence event: ${geofence.name} - ${trigger.name}');
  }

  Future<void> _saveEvent(GeofenceEvent event) async {
    try {
      await _eventsCollection.add(event.toFirestore());
    } catch (e) {
      developer.log('Error saving geofence event: $e');
    }
  }

  /// Create geofence from field boundary
  Future<String> createFieldGeofence({
    required String fieldId,
    required String fieldName,
    required List<LatLng> boundary,
    required GeofenceTrigger trigger,
  }) async {
    // Calculate center and radius
    final center = _calculateCenter(boundary);
    final radius = _calculateMaxRadius(center, boundary);

    final geofence = Geofence(
      id: '',
      name: 'Field: $fieldName',
      type: GeofenceType.field,
      center: center,
      radiusMeters: radius,
      polygon: boundary,
      trigger: trigger,
      createdAt: DateTime.now(),
      metadata: {'fieldId': fieldId, 'fieldName': fieldName},
    );

    return await createGeofence(geofence);
  }

  /// Create geofence from store location
  Future<String> createStoreGeofence({
    required String storeId,
    required String storeName,
    required LatLng location,
    double radiusMeters = 100,
    GeofenceTrigger trigger = GeofenceTrigger.enter,
  }) async {
    final geofence = Geofence(
      id: '',
      name: 'Store: $storeName',
      type: GeofenceType.store,
      center: location,
      radiusMeters: radiusMeters,
      trigger: trigger,
      createdAt: DateTime.now(),
      metadata: {'storeId': storeId, 'storeName': storeName},
    );

    return await createGeofence(geofence);
  }

  LatLng _calculateCenter(List<LatLng> points) {
    double totalLat = 0;
    double totalLng = 0;

    for (final point in points) {
      totalLat += point.latitude;
      totalLng += point.longitude;
    }

    return LatLng(totalLat / points.length, totalLng / points.length);
  }

  double _calculateMaxRadius(LatLng center, List<LatLng> boundary) {
    double maxDistance = 0;

    for (final point in boundary) {
      final distance = Geolocator.distanceBetween(
        center.latitude,
        center.longitude,
        point.latitude,
        point.longitude,
      );

      if (distance > maxDistance) {
        maxDistance = distance;
      }
    }

    return maxDistance * 1.1; // Add 10% buffer
  }

  /// Check if currently inside any geofence
  Future<List<Geofence>> getCurrentGeofences(LatLng location) async {
    final userId = _currentUserId;
    if (userId == null) return [];

    final snapshot = await _geofencesCollection
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .get();

    final geofences = snapshot.docs
        .map((doc) => Geofence.fromFirestore(doc))
        .toList();

    return geofences.where((g) => g.containsPoint(location)).toList();
  }
}

/// Arrival notification service
class ArrivalNotificationService {
  final GeofencingService _geofencingService;

  ArrivalNotificationService({GeofencingService? geofencingService})
    : _geofencingService = geofencingService ?? GeofencingService();

  /// Set up arrival notification for a location
  Future<String> setupArrivalNotification({
    required String locationName,
    required LatLng location,
    double radiusMeters = 200,
    String? description,
  }) async {
    return await _geofencingService.createGeofence(
      Geofence(
        id: '',
        name: locationName,
        type: GeofenceType.custom,
        center: location,
        radiusMeters: radiusMeters,
        trigger: GeofenceTrigger.enter,
        createdAt: DateTime.now(),
        metadata: {'description': description, 'notificationType': 'arrival'},
      ),
    );
  }

  /// Set up worker entry/exit notifications for a field
  Future<String> setupWorkerTracking({
    required String fieldId,
    required String fieldName,
    required List<LatLng> boundary,
  }) async {
    return await _geofencingService.createFieldGeofence(
      fieldId: fieldId,
      fieldName: fieldName,
      boundary: boundary,
      trigger:
          GeofenceTrigger.enter, // Can create two - one for entry, one for exit
    );
  }
}
