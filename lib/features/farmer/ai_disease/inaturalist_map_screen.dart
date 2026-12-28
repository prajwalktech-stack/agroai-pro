// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../services/identification/inaturalist_models.dart';
import '/services/translation/translation_mixin.dart';

class INatMapScreen extends StatefulWidget {
  final double latitude;
  final double longitude;
  final List<INatObservation> observations;
  const INatMapScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.observations,
  });

  @override
  State<INatMapScreen> createState() => _INatMapScreenState();
}

class _INatMapScreenState extends State<INatMapScreen> with TranslationMixin {
  Set<Marker> _markers = <Marker>{};
  CameraPosition? _lastCamera;

  @override
  void initState() {
    super.initState();
    _preloadINatMapTranslations();
  }

  /// Preload all translations for iNaturalist map screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadINatMapTranslations() {
    // Screen title
    tr('Map: iNaturalist Observations');
    tr('iNaturalist Map');
    tr('Observation Map');
    tr('Species Map');
    tr('Location Map');
    tr('Nearby Observations');

    // Instructions
    tr(
      'Markers are clustered by proximity. Zoom in to see individual observations.',
    );
    tr('Zoom in to see more details');
    tr('Tap markers for more information');
    tr('Clustered view of observations');

    // Observations
    tr('observations');
    tr('Observation');
    tr('Species');
    tr('Sighting');
    tr('Record');
    tr('Entry');

    // Map controls
    tr('Zoom in');
    tr('Zoom out');
    tr('Center map');
    tr('My location');
    tr('Refresh');
    tr('Reload');

    // Marker info
    tr('observation');
    tr('observations nearby');
    tr('multiple observations');
    tr('cluster');
    tr('group');

    // Location terms
    tr('Latitude');
    tr('Longitude');
    tr('Coordinates');
    tr('Location');
    tr('Position');
    tr('Area');
    tr('Region');
    tr('Nearby');
    tr('Around');

    // Distance measurements
    tr('meters');
    tr('km');
    tr('kilometers');
    tr('distance');
    tr('radius');
    tr('approximately');
    tr('about');

    // Map view states
    tr('Loading map...');
    tr('Map ready');
    tr('Updating markers...');
    tr('Clustering observations...');
    tr('Processing data...');

    // Error messages
    tr('Failed to load map');
    tr('Map unavailable');
    tr('No observations to display');
    tr('Location not available');
    tr('GPS error');
    tr('Cannot access location');

    // Info window content
    tr('Common name');
    tr('Scientific name');
    tr('Species name');
    tr('Taxon');
    tr('Unknown species');
    tr('Unidentified');

    // Actions
    tr('View details');
    tr('See more');
    tr('Open');
    tr('Close');
    tr('Back');
    tr('Done');

    // Zoom levels
    tr('City level');
    tr('District level');
    tr('Street level');
    tr('Building level');
    tr('Detailed view');
    tr('Overview');

    // Map types
    tr('Normal');
    tr('Satellite');
    tr('Terrain');
    tr('Hybrid');

    // Additional terms
    tr('iNaturalist');
    tr('Community science');
    tr('Biodiversity');
    tr('Wildlife');
    tr('Nature');
    tr('Plants');
    tr('Animals');

    debugPrint('✅ iNaturalist Map Screen: All translations preloaded');
  }

  @override
  Widget build(BuildContext context) {
    final center = LatLng(widget.latitude, widget.longitude);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Map: iNaturalist Observations')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              tr(
                'Markers are clustered by proximity. Zoom in to see individual observations.',
              ),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
        ),
      ),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(target: center, zoom: 10),
        markers: _markers,
        myLocationEnabled: false,
        myLocationButtonEnabled: false,
        onMapCreated: (c) {
          _lastCamera = const CameraPosition(target: LatLng(0, 0));
        },
        onCameraMove: (pos) => _lastCamera = pos,
        onCameraIdle: () {
          if (_lastCamera != null) {
            _rebuildClusters(_lastCamera!);
          }
        },
      ),
    );
  }

  void _rebuildClusters(CameraPosition camera) {
    final zoom = camera.zoom;
    final bucket = _bucketForZoom(zoom);
    final groups = <String, List<INatObservation>>{};
    for (final ob in widget.observations) {
      final lat = ob.latitude;
      final lng = ob.longitude;
      if (lat == null || lng == null) continue;
      final key = '${(lat / bucket).floor()}_${(lng / bucket).floor()}';
      groups.putIfAbsent(key, () => <INatObservation>[]).add(ob);
    }
    final markers = <Marker>{};
    groups.forEach((_, list) {
      if (list.length == 1) {
        final o = list.first;
        final pos = LatLng(o.latitude!, o.longitude!);
        final tx = o.taxon;
        markers.add(
          Marker(
            markerId: MarkerId('inat_${o.id}'),
            position: pos,
            infoWindow: InfoWindow(
              title: tx?.commonName ?? tx?.name ?? tr('Observation'),
              snippet: tx?.name,
            ),
          ),
        );
      } else {
        // centroid
        double latSum = 0, lngSum = 0;
        for (final o in list) {
          latSum += o.latitude!;
          lngSum += o.longitude!;
        }
        final pos = LatLng(latSum / list.length, lngSum / list.length);
        markers.add(
          Marker(
            markerId: MarkerId(
              'cluster_${pos.latitude}_${pos.longitude}_${list.length}',
            ),
            position: pos,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueAzure,
            ),
            infoWindow: InfoWindow(
              title: '${list.length} ${tr('observations')}',
            ),
          ),
        );
      }
    });
    setState(() => _markers = markers);
  }

  double _bucketForZoom(double z) {
    if (z >= 16) return 0.002; // ~200m
    if (z >= 14) return 0.005; // ~500m
    if (z >= 12) return 0.02; // ~2km
    if (z >= 10) return 0.05; // ~5km
    if (z >= 8) return 0.2; // ~20km
    return 0.5; // coarse
  }
}
