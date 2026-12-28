// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'dart:async';
import 'dart:ui' as ui;
import 'field_models.dart';
import 'field_repository.dart';
import '../../../app/app_routes.dart';
import '/services/translation/translation_mixin.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter/services.dart'; // For haptic feedback
import '../../../services/maps/maps_loader_stub.dart'
    if (dart.library.html) '../../../services/maps/maps_loader_web.dart';

class AddFieldScreen extends StatefulWidget {
  const AddFieldScreen({super.key});
  @override
  State<AddFieldScreen> createState() => _AddFieldScreenState();
}

enum AreaUnit { gunta, acre, hectare }

class _AddFieldScreenState extends State<AddFieldScreen> with TranslationMixin {
  final List<FieldPoint> _points = [];
  double? _areaGunta;
  String? _locationLabel;
  bool _saving = false;
  LatLng? _center;
  LatLng? _currentLocation;
  StreamSubscription<Position>? _posSub;
  bool _mapReady = !kIsWeb; // native assumed ready
  String? _mapError;
  GoogleMapController? _mapController;

  BitmapDescriptor? _pinkMarkerIcon;
  BitmapDescriptor? _blueMarkerIcon;

  AreaUnit _selectedUnit = AreaUnit.gunta;

  @override
  void initState() {
    super.initState();
    _preloadAddFieldTranslations();
    _createCustomMarkers();
    _initLocation();
    _initMapIfWeb();
  }

  void _preloadAddFieldTranslations() {
    // Screen title and headers
    tr('Draw your field');
    tr('Add Field');
    tr('New Field');
    tr('Create Field');

    // Units
    tr('Gunta');
    tr('Acre');
    tr('Hectare');
    tr('gunta');
    tr('acres');
    tr('hectares');
    tr('sq meters');
    tr('sq feet');

    // Point management
    tr('Point');
    tr('added');
    tr('Point inserted between points');
    tr('and');
    tr('Point removed.');
    tr('points remaining.');
    tr('points added');
    tr('points');
    tr('point');

    // Actions
    tr('Undo');
    tr('Clear');
    tr('Clear All');
    tr('Clear All Points');
    tr('Create field');
    tr('Save');
    tr('Cancel');
    tr('Retry');
    tr('Done');

    // Confirmation dialogs
    tr('Are you sure you want to remove all');
    tr('points?');
    tr('All points cleared');

    // Success messages
    tr('Congratulations 🎉');
    tr('You created another field');
    tr(
      'Now you can start managing your field and get a tailored fertilization scheme',
    );
    tr('Go to your field');
    tr('Field created successfully');

    // Instructions
    tr('Tap on the corners of your field to draw the shape');
    tr('Tap blue edges to insert points • Drag points to adjust • Area:');
    tr('Drag to move • Tap to adjust');
    tr('Tap to add points');
    tr('Long press to insert point');

    // Validation and errors
    tr('Field too large. Please draw a smaller area.');
    tr('Polygon self-intersects. Undo last points.');
    tr('Minimum 3 points required');
    tr('Invalid field shape');
    tr('Please draw a valid field');

    // Map errors
    tr('Map failed to load');
    tr('Unknown error. Open browser console for details.');
    tr('Map not available');
    tr('Loading map...');

    // Troubleshooting
    tr('Troubleshooting steps:');
    tr('Ensure a valid Google Maps JavaScript API key with billing enabled.');
    tr(
      'Enable required APIs: Maps JavaScript API, Geocoding API (if reverse geocode), Geolocation API.',
    );
    tr('Check network console for quota or referrer errors.');
    tr(
      'If using key via --dart-define=GOOGLE_MAPS_API_KEY, confirm build command included it.',
    );
    tr('Clear browser cache / hard reload if key recently added.');

    // Location and GPS
    tr('Getting your location...');
    tr('📍 Moved to your current location');
    tr('Location Error:');
    tr('Your Location');
    tr('📍 Your Location');
    tr('GPS tracked position');
    tr('Current location');
    tr('My location');
    tr('Location not available');
    tr('Enable location services');
    tr('Location permission denied');
    tr('Location services disabled');

    // Map markers and overlays
    tr('Field boundary');
    tr('Marker');
    tr('Boundary point');
    tr('Corner');

    // Area display
    tr('Area');
    tr('Total area');
    tr('Field size');
    tr('Approximate area');

    // Field info
    tr('My field');
    tr('Field name');
    tr('Location');
    tr('Address');
    tr('Coordinates');

    // Distance info
    tr('from your location');
    tr('nearby');
    tr('far');
    tr('m');
    tr('km');

    // Status messages
    tr('Drawing...');
    tr('Calculating area...');
    tr('Saving field...');
    tr('Processing...');
    tr('Please wait...');

    // Help text
    tr('Tap to add corner points');
    tr('Draw around your field');
    tr('Mark field boundaries');
    tr('Select field area');

    // Button labels
    tr('Add Point');
    tr('Remove Point');
    tr('Insert Point');
    tr('Move Point');
    tr('Edit Field');
    tr('View Field');

    // GPS status
    tr('GPS Active');
    tr('GPS Inactive');
    tr('Searching for GPS...');
    tr('GPS signal weak');
    tr('GPS accuracy');

    // Map controls
    tr('Zoom in');
    tr('Zoom out');
    tr('Center map');
    tr('Map type');
    tr('Satellite view');
    tr('Hybrid view');
    tr('Terrain view');

    // Additional phrases
    tr('Close');
    tr('Back');
    tr('Next');
    tr('Continue');
    tr('Finish');

    debugPrint('✅ Add Field Screen: All translations preloaded');
  }

  // Unit conversion helpers
  double _convertFromGunta(double gunta, AreaUnit toUnit) {
    switch (toUnit) {
      case AreaUnit.gunta:
        return gunta;
      case AreaUnit.acre:
        return gunta / 40; // 1 acre = 40 gunta
      case AreaUnit.hectare:
        return gunta * 0.010117; // 1 gunta ≈ 0.010117 hectares
    }
  }

  String _getUnitDisplayText(double area, AreaUnit unit) {
    final convertedArea = _convertFromGunta(area, unit);
    switch (unit) {
      case AreaUnit.gunta:
        return '${convertedArea.toStringAsFixed(2)} ${tr('gunta')}';
      case AreaUnit.acre:
        return '${convertedArea.toStringAsFixed(3)} ${tr('acres')}';
      case AreaUnit.hectare:
        return '${convertedArea.toStringAsFixed(4)} ${tr('hectares')}';
    }
  }

  String _getUnitShortName(AreaUnit unit) {
    switch (unit) {
      case AreaUnit.gunta:
        return 'Gunta';
      case AreaUnit.acre:
        return 'Acre';
      case AreaUnit.hectare:
        return 'Hectare';
    }
  }

  Future<void> _createCustomMarkers() async {
    // Create pink marker (for drawing mode) - very light pink as shown in screenshot
    _pinkMarkerIcon = await _createCustomMarker(
      Colors.pink.shade50.withAlpha((0.8 * 255).round()),
      Colors.white,
      Colors.black87,
    );

    // Create blue marker (for completed field) - blue as shown in screenshot
    _blueMarkerIcon = await _createCustomMarker(
      Colors.blue.shade300,
      Colors.white,
      Colors.black87,
    );
  }

  Future<BitmapDescriptor> _createCustomMarker(
    Color fillColor,
    Color borderColor,
    Color dotColor,
  ) async {
    const size = 24.0; // Reduced from 32.0 to 24.0
    const borderWidth = 1.5; // Reduced border width proportionally
    const dotSize = 3.0; // Reduced dot size proportionally

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Draw shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withAlpha((0.15 * 255).round())
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      const Offset(size / 2 + 1, size / 2 + 1),
      size / 2,
      shadowPaint,
    );

    // Draw outer circle (white border)
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2, borderPaint);

    // Draw inner circle (pink/blue fill)
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      (size / 2) - borderWidth,
      fillPaint,
    );

    // Draw center dot
    final dotPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(size / 2, size / 2), dotSize / 2, dotPaint);

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    final uint8List = byteData!.buffer.asUint8List();

    return BitmapDescriptor.bytes(uint8List);
  }

  Future<void> _initLocation() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Location services are not enabled, use fallback
        setState(() => _center = const LatLng(21.0, 78.0));
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          // Permissions are denied, use fallback
          setState(() => _center = const LatLng(21.0, 78.0));
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // Permissions are denied forever, use fallback
        setState(() => _center = const LatLng(21.0, 78.0));
        return;
      }

      // Get current position with proper settings
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      final currentPos = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _center = currentPos;
        _currentLocation = currentPos;
      });

      // Start listening to location updates
      _startLocationTracking();
    } catch (e) {
      // Any error occurred, use fallback location
      debugPrint('Location error: $e');
      setState(() => _center = const LatLng(21.0, 78.0));
    }
  }

  void _startLocationTracking() {
    _posSub =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 3, // Update every 3 meters for better accuracy
            timeLimit: Duration(seconds: 30),
          ),
        ).listen(
          (Position position) {
            if (mounted) {
              setState(() {
                _currentLocation = LatLng(
                  position.latitude,
                  position.longitude,
                );
              });
            }
          },
          onError: (error) {
            debugPrint('Location tracking error: $error');
            // Continue with last known location if tracking fails
          },
        );
  }

  Future<void> _initMapIfWeb() async {
    if (!kIsWeb) return;
    final ok = await ensureGoogleMapsLoaded();
    if (!mounted) return;
    setState(() {
      _mapReady = ok;
      if (!ok) {
        _mapError =
            googleMapsLoadErrorMessage() ??
            'Google Maps failed to load. Check API key / billing.';
      }
    });
  }

  Future<void> _goToCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception(
          'Location services are disabled. Please enable location services in your device settings.',
        );
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();

        if (permission == LocationPermission.denied) {
          throw Exception(
            'Location permissions are denied. Please grant location permission in app settings.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permissions are permanently denied. Please enable location permission in app settings.',
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                SizedBox(width: 12),
                Text(tr('Getting your location...')),
              ],
            ),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.blue,
          ),
        );
      }

      // Try to get location with multiple attempts
      Position? position;
      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          position = await Geolocator.getCurrentPosition(
            locationSettings: LocationSettings(
              accuracy: attempt == 0
                  ? LocationAccuracy.high
                  : LocationAccuracy.medium,
              timeLimit: Duration(seconds: attempt == 0 ? 15 : 10),
            ),
          );
          break; // Success, exit loop
        } catch (e) {
          if (attempt == 2) rethrow; // Last attempt, rethrow error
          await Future.delayed(Duration(seconds: 1)); // Wait before retry
        }
      }

      if (position == null) {
        throw Exception('Could not determine your location. Please try again.');
      }

      final newCenter = LatLng(position.latitude, position.longitude);
      setState(() {
        _center = newCenter;
        _currentLocation = newCenter;
      });

      if (_mapController != null) {
        await _mapController!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: newCenter, zoom: 18),
          ),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.location_on, color: Colors.white, size: 16),
                  SizedBox(width: 8),
                  Text('📍 Moved to your current location'),
                ],
              ),
              duration: Duration(seconds: 2),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception('Map is not ready yet. Please try again.');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text('${tr('Location Error:')} ${e.toString()}')),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: tr('Retry'),
            textColor: Colors.white,
            onPressed: _goToCurrentLocation,
          ),
        ),
      );
    }
  }

  void _addPoint(LatLng latLng) {
    // If we have at least 3 points, check if the tap is near an edge for insertion
    if (_points.length >= 3) {
      int edgeIndex = _findClosestEdge(latLng);
      if (edgeIndex != -1) {
        // Insert point on the edge
        _insertPointOnEdge(latLng);
        return;
      }
    }

    // Regular point addition (at the end of the list)
    // Add haptic feedback for point addition
    if (!kIsWeb) {
      HapticFeedback.lightImpact();
    }

    setState(() {
      _points.add(FieldPoint(latLng.latitude, latLng.longitude));
      if (_points.length >= 3) {
        final areaSqM = computeBestAreaSqMeters(_points);
        _areaGunta = areaSqM / kSqMetersPerGunta;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${tr('Point')} ${_points.length} ${tr('added')}'),
        duration: const Duration(milliseconds: 700),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _movePoint(int index, LatLng newPosition) {
    // Add haptic feedback for point movement
    if (!kIsWeb) {
      HapticFeedback.selectionClick();
    }

    setState(() {
      _points[index] = FieldPoint(newPosition.latitude, newPosition.longitude);
      if (_points.length >= 3) {
        final areaSqM = computeBestAreaSqMeters(_points);
        _areaGunta = areaSqM / kSqMetersPerGunta;
      }
    });
  }

  void _insertPointOnEdge(LatLng tappedPosition) {
    if (_points.length < 3) return;

    // Find the closest edge to the tapped position
    int insertIndex = _findClosestEdge(tappedPosition);

    if (insertIndex != -1) {
      // Add haptic feedback for point insertion
      if (!kIsWeb) {
        HapticFeedback.lightImpact();
      }

      setState(() {
        _points.insert(
          insertIndex + 1,
          FieldPoint(tappedPosition.latitude, tappedPosition.longitude),
        );

        if (_points.length >= 3) {
          final areaSqM = computeBestAreaSqMeters(_points);
          _areaGunta = areaSqM / kSqMetersPerGunta;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${tr('Point inserted between points')} ${insertIndex + 1} ${tr('and')} ${insertIndex + 2}',
          ),
          duration: const Duration(milliseconds: 800),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  int _findClosestEdge(LatLng tappedPosition) {
    if (_points.length < 3) return -1;

    double minDistance = double.infinity;
    int closestEdgeIndex = -1;
    const double maxDistanceThreshold =
        50.0; // Maximum distance in meters to consider a tap on an edge

    for (int i = 0; i < _points.length; i++) {
      final p1 = _points[i];
      final p2 = _points[(i + 1) % _points.length];

      // Calculate distance from tapped point to the edge between p1 and p2
      final distance = _distanceFromPointToLineSegment(
        tappedPosition,
        LatLng(p1.lat, p1.lng),
        LatLng(p2.lat, p2.lng),
      );

      if (distance < minDistance && distance < maxDistanceThreshold) {
        minDistance = distance;
        closestEdgeIndex = i;
      }
    }

    return closestEdgeIndex;
  }

  double _distanceFromPointToLineSegment(
    LatLng point,
    LatLng lineStart,
    LatLng lineEnd,
  ) {
    // Calculate distances in meters
    final pointToLineStart = Geolocator.distanceBetween(
      point.latitude,
      point.longitude,
      lineStart.latitude,
      lineStart.longitude,
    );

    final pointToLineEnd = Geolocator.distanceBetween(
      point.latitude,
      point.longitude,
      lineEnd.latitude,
      lineEnd.longitude,
    );

    final lineLength = Geolocator.distanceBetween(
      lineStart.latitude,
      lineStart.longitude,
      lineEnd.latitude,
      lineEnd.longitude,
    );

    // If the line segment is very short, return distance to start point
    if (lineLength < 1.0) {
      return pointToLineStart;
    }

    // Use vector projection to find the closest point on the line segment
    // Convert to relative coordinates for calculation
    final dx = lineEnd.longitude - lineStart.longitude;
    final dy = lineEnd.latitude - lineStart.latitude;
    final px = point.longitude - lineStart.longitude;
    final py = point.latitude - lineStart.latitude;

    // Calculate the parameter t for the projection
    final t = (px * dx + py * dy) / (dx * dx + dy * dy);

    if (t <= 0) {
      // Closest point is the line start
      return pointToLineStart;
    } else if (t >= 1) {
      // Closest point is the line end
      return pointToLineEnd;
    } else {
      // Closest point is on the line segment
      final closestLat = lineStart.latitude + t * dy;
      final closestLng = lineStart.longitude + t * dx;

      return Geolocator.distanceBetween(
        point.latitude,
        point.longitude,
        closestLat,
        closestLng,
      );
    }
  }

  void _undoPoint() {
    if (_points.isEmpty) return;

    // Add haptic feedback for point removal
    if (!kIsWeb) {
      HapticFeedback.mediumImpact();
    }

    setState(() {
      _points.removeLast();
      if (_points.length >= 3) {
        final areaSqM = computeBestAreaSqMeters(_points);
        _areaGunta = areaSqM / kSqMetersPerGunta;
      } else {
        _areaGunta = null;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${tr('Point removed.')} ${_points.length} ${tr('points remaining.')}',
        ),
        duration: const Duration(seconds: 1),
        backgroundColor: Colors.orange,
      ),
    );
  }

  void _clearAllPoints() {
    if (_points.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Clear All Points')),
        content: Text(
          '${tr('Are you sure you want to remove all')} ${_points.length} ${tr('points?')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            onPressed: () {
              // Add haptic feedback for clearing all points
              if (!kIsWeb) {
                HapticFeedback.heavyImpact();
              }

              setState(() {
                _points.clear();
                _areaGunta = null;
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(tr('All points cleared')),
                  backgroundColor: Colors.red,
                ),
              );
            },
            child: Text(
              tr('Clear All'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _reverseGeocode() async {
    if (_points.isEmpty) return;
    final p = _points.first;
    try {
      final placemarks = await geocoding.placemarkFromCoordinates(p.lat, p.lng);
      if (placemarks.isNotEmpty) {
        final pm = placemarks.first;
        setState(
          () => _locationLabel = [
            pm.locality,
            pm.subAdministrativeArea,
            pm.administrativeArea,
          ].where((e) => e != null && e.isNotEmpty).cast<String>().join(', '),
        );
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    if (_points.length < 3 || _areaGunta == null) return;

    final areaSqM = _areaGunta! * kSqMetersPerGunta;
    if (areaSqM > 500 * 10000) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Field too large. Please draw a smaller area.')),
        ),
      );
      return;
    }
    if (_hasSelfIntersection()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Polygon self-intersects. Undo last points.')),
        ),
      );
      return;
    }
    // Add haptic feedback for field save
    if (!kIsWeb) {
      HapticFeedback.heavyImpact();
    }

    setState(() => _saving = true);
    // Give a small delay to show the blue markers
    await Future.delayed(const Duration(milliseconds: 200));
    await _reverseGeocode();

    // Calculate distance from current location to field for additional context
    final distanceToField = _getDistanceToField();
    String distanceInfo = '';
    if (distanceToField != null) {
      if (distanceToField < 1000) {
        distanceInfo = ' (${distanceToField.round()}m from your location)';
      } else {
        distanceInfo =
            ' (${(distanceToField / 1000).toStringAsFixed(1)}km from your location)';
      }
    }

    final field = FieldProfile(
      id: FieldRepository.newId(),
      boundary: List<FieldPoint>.from(_points),
      areaGunta: _areaGunta!,
      createdAt: DateTime.now(),
      name: 'My field$distanceInfo',
      locationName: _locationLabel,
    );
    await FieldRepository.addField(field);
    if (!mounted) return;
    setState(() => _saving = false);

    // Show confirmation sheet (styled like screenshot)
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('Congratulations 🎉'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tr('You created another field'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'Now you can start managing your field and get a tailored fertilization scheme',
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(context); // sheet
                  Navigator.pop(context); // screen
                  Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.fieldDetail, arguments: field.id);
                },
                child: Text(tr('Go to your field')),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Set<Polygon> get _polygons {
    if (_points.length < 3) return {};
    return {
      Polygon(
        polygonId: const PolygonId('field'),
        points: _points.map((p) => LatLng(p.lat, p.lng)).toList(),
        strokeColor:
            Colors.blue.shade600, // Slightly darker blue for better visibility
        strokeWidth: 4, // Increased from 3 to 4 for easier edge detection
        fillColor: Colors.blue.withAlpha(
          (0.15 * 255).round(),
        ), // Slightly more transparent fill
      ),
    };
  }

  Set<Marker> get _markers {
    final Set<Marker> markers = {};

    // Add field boundary points with custom design
    markers.addAll(
      _points.asMap().entries.map((entry) {
        final index = entry.key;
        final point = entry.value;

        // Use custom markers if available, otherwise fall back to default
        BitmapDescriptor markerIcon;
        if (_saving && _blueMarkerIcon != null) {
          markerIcon = _blueMarkerIcon!;
        } else if (!_saving && _pinkMarkerIcon != null) {
          markerIcon = _pinkMarkerIcon!;
        } else {
          // Fallback to default markers
          markerIcon = BitmapDescriptor.defaultMarkerWithHue(
            _saving ? BitmapDescriptor.hueBlue : BitmapDescriptor.hueRose,
          );
        }

        return Marker(
          markerId: MarkerId('point_$index'),
          position: LatLng(point.lat, point.lng),
          icon: markerIcon,
          infoWindow: InfoWindow(
            title: '${tr('Point')} ${index + 1}',
            snippet: tr('Drag to move • Tap to adjust'),
          ),
          anchor: const Offset(0.5, 0.5), // Center the marker
          draggable: true, // Make markers draggable
          onDragEnd: (LatLng newPosition) {
            _movePoint(index, newPosition);
          },
        );
      }),
    );

    // Add a subtle marker for current location as backup (when GPS is available)
    // Note: Primary location display is handled by myLocationEnabled: true
    if (_currentLocation != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('user_location_backup'),
          position: _currentLocation!,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: InfoWindow(
            title: tr('📍 Your Location'),
            snippet: tr('GPS tracked position'),
          ),
          alpha: 0.0, // Make it invisible - we just track the position
        ),
      );
    }

    return markers;
  }

  /// Get distance from current location to the field center (useful for validation)
  double? _getDistanceToField() {
    if (_currentLocation == null || _points.isEmpty) return null;

    final fieldCenter = _getFieldCenter();
    if (fieldCenter == null) return null;

    return Geolocator.distanceBetween(
      _currentLocation!.latitude,
      _currentLocation!.longitude,
      fieldCenter.latitude,
      fieldCenter.longitude,
    );
  }

  /// Get the approximate center of the field
  LatLng? _getFieldCenter() {
    if (_points.isEmpty) return null;

    double latSum = 0;
    double lngSum = 0;

    for (final point in _points) {
      latSum += point.lat;
      lngSum += point.lng;
    }

    return LatLng(latSum / _points.length, lngSum / _points.length);
  }

  bool _hasSelfIntersection() {
    if (_points.length < 4) return false;

    double cross(double x1, double y1, double x2, double y2) =>
        x1 * y2 - x2 * y1;

    bool intersect(FieldPoint p1, FieldPoint p2, FieldPoint p3, FieldPoint p4) {
      final d1x = p2.lng - p1.lng;
      final d1y = p2.lat - p1.lat;
      final d2x = p4.lng - p3.lng;
      final d2y = p4.lat - p3.lat;
      final denom = cross(d1x, d1y, d2x, d2y);
      if (denom == 0) return false; // parallel
      final t = cross(p3.lng - p1.lng, p3.lat - p1.lat, d2x, d2y) / denom;
      final u = cross(p3.lng - p1.lng, p3.lat - p1.lat, d1x, d1y) / denom;
      return t > 0 && t < 1 && u > 0 && u < 1;
    }

    bool segmentsIntersect(
      FieldPoint a1,
      FieldPoint a2,
      FieldPoint b1,
      FieldPoint b2,
    ) {
      return intersect(a1, a2, b1, b2);
    }

    for (int i = 0; i < _points.length; i++) {
      final a1 = _points[i];
      final a2 = _points[(i + 1) % _points.length];
      for (int j = i + 2; j < _points.length; j++) {
        if (j == i || (j + 1) % _points.length == i) continue;
        final b1 = _points[j];
        final b2 = _points[(j + 1) % _points.length];
        if (segmentsIntersect(a1, a2, b1, b2)) return true;
      }
    }
    return false;
  }

  @override
  void dispose() {
    _posSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final center = _center;
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(tr('Draw your field')),
        elevation: 0.5,
        actions: [
          // Unit selector dropdown
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<AreaUnit>(
                value: _selectedUnit,
                isDense: true,
                icon: Icon(
                  Icons.keyboard_arrow_down,
                  color: Colors.blue.shade700,
                  size: 18,
                ),
                style: TextStyle(
                  color: Colors.blue.shade700,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                onChanged: (AreaUnit? newValue) {
                  if (newValue != null) {
                    setState(() => _selectedUnit = newValue);
                  }
                },
                items: AreaUnit.values.map<DropdownMenuItem<AreaUnit>>((
                  AreaUnit unit,
                ) {
                  return DropdownMenuItem<AreaUnit>(
                    value: unit,
                    child: Text(tr(_getUnitShortName(unit))),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // GPS status indicator
          if (_currentLocation != null)
            const Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: Icon(Icons.gps_fixed, color: Colors.green, size: 20),
            )
          else
            const Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: Icon(Icons.gps_not_fixed, color: Colors.orange, size: 20),
            ),
        ],
      ),
      body: center == null
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                if (_mapReady)
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: center,
                      zoom: 16,
                    ),
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    trafficEnabled: false,
                    buildingsEnabled: true,
                    indoorViewEnabled: false,
                    compassEnabled: true,
                    mapToolbarEnabled: false,
                    zoomControlsEnabled: false,
                    rotateGesturesEnabled: true,
                    scrollGesturesEnabled: true,
                    tiltGesturesEnabled: false,
                    zoomGesturesEnabled: true,
                    onMapCreated: (GoogleMapController controller) {
                      _mapController = controller;
                      Future.delayed(
                        const Duration(milliseconds: 750),
                        () async {
                          try {
                            if (!mounted || _center == null) return;
                            await _mapController?.animateCamera(
                              CameraUpdate.newLatLngZoom(_center!, 17),
                            );
                          } catch (_) {}
                        },
                      );
                    },
                    onTap: _addPoint,
                    polygons: _polygons,
                    markers: _markers,
                    mapType: MapType.hybrid,
                  )
                else
                  _MapErrorView(error: _mapError),

                // Left vertical actions (trash + undo) like screenshot
                Positioned(
                  left: 14,
                  bottom: 200,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Trash (clear all) - large rounded pill like screenshot
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(
                                (0.12 * 255).round(),
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 22,
                          ),
                          onPressed: _points.isNotEmpty
                              ? _clearAllPoints
                              : null,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Undo
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(
                                (0.12 * 255).round(),
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon: Icon(
                            Icons.undo,
                            color: _points.isNotEmpty
                                ? Colors.blue
                                : Colors.grey,
                            size: 22,
                          ),
                          onPressed: _points.isNotEmpty ? _undoPoint : null,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Custom location button (right) - matches screenshot placement
                Positioned(
                  right: 16,
                  bottom: 260,
                  child: _LocationButton(onPressed: _goToCurrentLocation),
                ),

                // Area text overlay centered (approx). This visually matches the screenshots where area shown inside polygon.
                if (_areaGunta != null)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha((0.85 * 255).round()),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha((0.12 * 255).round()),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        _getUnitDisplayText(_areaGunta!, _selectedUnit),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                // Bottom panel styled like screenshots
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: _BottomCard(
                    points: _points.length,
                    areaGunta: _areaGunta,
                    selectedUnit: _selectedUnit,
                    saving: _saving,
                    onUndo: _undoPoint,
                    onClearAll: _clearAllPoints,
                    onSave: _points.length >= 3 ? _save : null,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Bottom card that visually matches the screenshot (rounded top card, drag handle, big title and CTA)
class _BottomCard extends StatelessWidget {
  final int points;
  final double? areaGunta;
  final AreaUnit selectedUnit;
  final VoidCallback? onSave;
  final VoidCallback onUndo;
  final VoidCallback onClearAll;
  final bool saving;
  const _BottomCard({
    required this.points,
    required this.areaGunta,
    required this.selectedUnit,
    required this.onSave,
    required this.onUndo,
    required this.onClearAll,
    required this.saving,
  });

  String tr(String text) => text;

  // Unit conversion helpers
  double _convertFromGunta(double gunta, AreaUnit toUnit) {
    switch (toUnit) {
      case AreaUnit.gunta:
        return gunta;
      case AreaUnit.acre:
        return gunta / 40; // 1 acre = 40 gunta
      case AreaUnit.hectare:
        return gunta * 0.010117; // 1 gunta ≈ 0.010117 hectares
    }
  }

  String _getUnitDisplayText(double area, AreaUnit unit) {
    final convertedArea = _convertFromGunta(area, unit);
    switch (unit) {
      case AreaUnit.gunta:
        return '${convertedArea.toStringAsFixed(2)} gunta';
      case AreaUnit.acre:
        return '${convertedArea.toStringAsFixed(3)} acres';
      case AreaUnit.hectare:
        return '${convertedArea.toStringAsFixed(4)} hectares';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // small drag handle (screenshot)
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final state = context
                          .findAncestorStateOfType<_AddFieldScreenState>();
                      return Text(
                        state?.tr('Draw your field') ?? 'Draw your field',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      );
                    },
                  ),
                ),
                if (areaGunta != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Text(
                      _getUnitDisplayText(areaGunta!, selectedUnit),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Builder(
                builder: (context) {
                  final state = context
                      .findAncestorStateOfType<_AddFieldScreenState>();
                  return Text(
                    points < 3
                        ? '${state?.tr('Tap on the corners of your field to draw the shape') ?? 'Tap on the corners of your field to draw the shape'} (${points.toString()} ${state?.tr('points added') ?? 'points added'})'
                        : '${state?.tr('Tap blue edges to insert points • Drag points to adjust • Area:') ?? 'Tap blue edges to insert points • Drag points to adjust • Area:'} ${areaGunta != null ? _getUnitDisplayText(areaGunta!, selectedUnit) : "0"}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                // Undo pill
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: points > 0
                          ? Colors.blue
                          : Colors.grey.withAlpha((0.6 * 255).round()),
                      width: 1.2,
                    ),
                  ),
                  child: TextButton.icon(
                    onPressed: points > 0 ? onUndo : null,
                    icon: Icon(
                      Icons.undo,
                      size: 16,
                      color: points > 0 ? Colors.blue : Colors.grey,
                    ),
                    label: Builder(
                      builder: (context) {
                        final state = context
                            .findAncestorStateOfType<_AddFieldScreenState>();
                        return Text(
                          state?.tr('Undo') ?? 'Undo',
                          style: TextStyle(
                            color: points > 0 ? Colors.blue : Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        );
                      },
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Clear (only active if more than 1 point to match screenshot)
                if (points > 1)
                  Container(
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.red.withAlpha((0.8 * 255).round()),
                        width: 1.2,
                      ),
                    ),
                    child: TextButton.icon(
                      onPressed: onClearAll,
                      icon: const Icon(
                        Icons.clear_all,
                        size: 16,
                        color: Colors.red,
                      ),
                      label: Builder(
                        builder: (context) {
                          final state = context
                              .findAncestorStateOfType<_AddFieldScreenState>();
                          return Text(
                            state?.tr('Clear') ?? 'Clear',
                            style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.w500,
                            ),
                          );
                        },
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                // Create field CTA
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    color: (onSave != null && !saving)
                        ? Colors.blue
                        : Colors.grey.withAlpha((0.35 * 255).round()),
                  ),
                  child: TextButton(
                    onPressed: (onSave != null && !saving) ? onSave : null,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    child: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Builder(
                            builder: (context) {
                              final state = context
                                  .findAncestorStateOfType<
                                    _AddFieldScreenState
                                  >();
                              return Text(
                                state?.tr('Create field') ?? 'Create field',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MapErrorView extends StatelessWidget {
  final String? error;
  const _MapErrorView({this.error});

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final state = context.findAncestorStateOfType<_AddFieldScreenState>();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(
              state?.tr('Map failed to load') ?? 'Map failed to load',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              error ??
                  (state?.tr(
                        'Unknown error. Open browser console for details.',
                      ) ??
                      'Unknown error. Open browser console for details.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent),
            ),
            const SizedBox(height: 16),
            const _MapFixChecklist(),
          ],
        ),
      ),
    );
  }
}

class _MapFixChecklist extends StatelessWidget {
  const _MapFixChecklist();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final state = context.findAncestorStateOfType<_AddFieldScreenState>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          state?.tr('Troubleshooting steps:') ?? 'Troubleshooting steps:',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 8),
        _Bullet(
          state?.tr(
                'Ensure a valid Google Maps JavaScript API key with billing enabled.',
              ) ??
              'Ensure a valid Google Maps JavaScript API key with billing enabled.',
        ),
        _Bullet(
          state?.tr(
                'Enable required APIs: Maps JavaScript API, Geocoding API (if reverse geocode), Geolocation API.',
              ) ??
              'Enable required APIs: Maps JavaScript API, Geocoding API (if reverse geocode), Geolocation API.',
        ),
        _Bullet(
          state?.tr('Check network console for quota or referrer errors.') ??
              'Check network console for quota or referrer errors.',
        ),
        _Bullet(
          state?.tr(
                'If using key via --dart-define=GOOGLE_MAPS_API_KEY, confirm build command included it.',
              ) ??
              'If using key via --dart-define=GOOGLE_MAPS_API_KEY, confirm build command included it.',
        ),
        _Bullet(
          state?.tr(
                'Clear browser cache / hard reload if key recently added.',
              ) ??
              'Clear browser cache / hard reload if key recently added.',
        ),
      ],
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('• '),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _LocationButton extends StatefulWidget {
  final VoidCallback onPressed;

  const _LocationButton({required this.onPressed});

  @override
  State<_LocationButton> createState() => _LocationButtonState();
}

class _LocationButtonState extends State<_LocationButton> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.18 * 255).round()),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isLoading
              ? null
              : () async {
                  setState(() => _isLoading = true);
                  try {
                    await Future.delayed(const Duration(milliseconds: 100));
                    widget.onPressed();
                  } finally {
                    if (mounted) setState(() => _isLoading = false);
                  }
                },
          borderRadius: BorderRadius.circular(26),
          child: Center(
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                    ),
                  )
                : const Icon(Icons.my_location, color: Colors.blue, size: 26),
          ),
        ),
      ),
    );
  }
}
