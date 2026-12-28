// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'services/google_places_service.dart';
import 'models/place_model.dart';
import '../../../services/translation/translation_mixin.dart';

/// Complete Google Maps integration screen
/// Search any place just like Google Maps (hospitals, stores, ATMs, etc.)
class GoogleMapsSearchScreen extends StatefulWidget {
  const GoogleMapsSearchScreen({super.key});

  @override
  State<GoogleMapsSearchScreen> createState() => _GoogleMapsSearchScreenState();
}

class _GoogleMapsSearchScreenState extends State<GoogleMapsSearchScreen>
    with TranslationMixin {
  final GooglePlacesService _placesService = GooglePlacesService();
  final TextEditingController _searchController = TextEditingController();

  GoogleMapController? _mapController;
  LatLng? _currentLocation;
  Set<Marker> _markers = {};
  List<Place> _searchResults = [];
  List<AutocompletePrediction> _predictions = [];
  bool _isLoading = false;
  bool _showPredictions = false;
  Place? _selectedPlace;
  PlaceDetails? _selectedPlaceDetails;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _preloadMapsSearchTranslations();
    _getCurrentLocation();
  }

  void _preloadMapsSearchTranslations() {
    preloadTranslations([
      // Screen title & search
      'Search Places',
      'Search',
      'Search nearby',
      'Search nearby (e.g., "cow hospital", "ATM", "stores")',
      'Search results',
      'Searching...',
      'Search for places',
      'Find places',

      // Location messages
      'Your Location',
      'Current Location',
      'My Location',
      'Getting your location...',
      'Location found',
      'Location updated',

      // Location errors
      'Location services are disabled',
      'Location permissions are denied',
      'Location permissions are permanently denied',
      'Error getting location',
      'Failed to get location',
      'Location not available',
      'Enable location services',
      'Grant location permission',

      // Search errors
      'Error searching',
      'Search failed',
      'No results found',
      'No places found',
      'Try different search terms',
      'No matches',
      'Please try again',

      // Map controls
      'Zoom In',
      'Zoom Out',
      'Center Map',
      'Satellite View',
      'Map View',
      'Terrain View',
      'Hybrid View',

      // Quick Search categories
      'Quick Search',
      'Quick Access',
      'Categories',
      'Popular Searches',

      // Agriculture-related places
      'Cow Hospital',
      'Veterinary',
      'Veterinary Clinic',
      'Animal Hospital',
      'Agricultural Store',
      'Agri Store',
      'Farm Supply',
      'Fertilizer Shop',
      'Fertilizer Store',
      'Seed Store',
      'Pesticide Shop',
      'Tractor Repair',
      'Tractor Service',
      'Farm Equipment',
      'Irrigation Equipment',
      'Farm Machinery',

      // Common places
      'ATM',
      'Bank',
      'Hospital',
      'Clinic',
      'Pharmacy',
      'Medical Store',
      'Restaurant',
      'Hotel',
      'Gas Station',
      'Petrol Pump',
      'Fuel Station',
      'Market',
      'Shopping Mall',
      'Grocery Store',
      'Supermarket',
      'School',
      'College',
      'Police Station',
      'Post Office',
      'Temple',
      'Church',
      'Mosque',

      // Place details
      'Details',
      'Place Details',
      'Information',
      'About',
      'Overview',

      // Actions
      'Directions',
      'Get Directions',
      'Navigate',
      'Route',
      'Call',
      'Phone',
      'Contact',
      'Visit Website',
      'Website',
      'Share',
      'Save',
      'Bookmark',
      'Favorite',

      // Place information
      'Opening Hours',
      'Hours',
      'Timings',
      'Open Now',
      'Closed Now',
      'Opens Soon',
      'Closes Soon',
      'Open 24 Hours',
      'Closed',
      'Open',

      // Photos
      'Photos',
      'Images',
      'Gallery',
      'View Photos',
      'See All Photos',
      'No photos available',

      // Ratings & reviews
      'Rating',
      'Ratings',
      'Reviews',
      'Stars',
      'No rating',
      'Not rated',

      // Address & location
      'Address',
      'Location',
      'Get Location',
      'View on Map',
      'Show on Map',
      'Copy Address',

      // Distance & time
      'Distance',
      'Away',
      'Nearby',
      'km',
      'meters',
      'm',
      'minutes',
      'min',
      'hours',
      'hr',

      // Days of week
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',

      // Status messages
      'Loading...',
      'Please wait...',
      'Fetching details...',
      'Loading map...',
      'Loading places...',
      'Updating location...',

      // Buttons & controls
      'Clear',
      'Clear Search',
      'Cancel',
      'Done',
      'Close',
      'Back',
      'Next',
      'Refresh',
      'Retry',
      'OK',

      // Filters
      'Filter',
      'Filters',
      'Sort By',
      'Distance',
      'Rating',
      'Name',
      'Relevance',
      'Price',

      // Additional place types
      'Cafe',
      'Bar',
      'Park',
      'Garden',
      'Museum',
      'Library',
      'Government Office',
      'Bus Stop',
      'Train Station',
      'Airport',
      'Taxi Stand',
      'Parking',
      'Car Wash',
      'Gym',
      'Salon',
      'Laundry',
      'Electronics Store',
      'Clothing Store',
      'Jewelry Store',
      'Hardware Store',
      'Bookstore',

      // Agriculture specific
      'Krishi Vigyan Kendra',
      'KVK',
      'Agricultural University',
      'Seed Bank',
      'Soil Testing Lab',
      'Mandi',
      'Grain Market',
      'Wholesale Market',
      'Cold Storage',
      'Warehouse',

      // Services
      'Service',
      'Services',
      'Emergency',
      'Customer Service',
      'Support',
      'Help',
      'Assistance',

      // Price indicators
      'Free',
      'Affordable',
      'Moderate',
      'Expensive',
      'Price Range',

      // Accessibility
      'Wheelchair Accessible',
      'Parking Available',
      'Wi-Fi Available',
      'AC Available',
      'Home Delivery',
      'Takeaway',

      // Search suggestions
      'Recent Searches',
      'Suggestions',
      'Popular',
      'Trending',
      'Recommended',

      // Empty states
      'No results',
      'No places nearby',
      'Try searching for something',
      'Start typing to search',
      'Enter search term',

      // Permissions
      'Permission Required',
      'Allow Location Access',
      'Enable GPS',
      'Settings',
      'Go to Settings',

      // Network
      'No Internet',
      'Connection Error',
      'Network Error',
      'Check Internet Connection',
      'Offline',
      'Online',

      // Success messages
      'Found',
      'places found',
      'Loaded successfully',
      'Updated',

      // Additional info
      'More Info',
      'Less Info',
      'Show More',
      'Show Less',
      'Expand',
      'Collapse',
      'View All',

      // Map layers
      'Traffic',
      'Transit',
      'Bicycling',
      'Street View',

      // Directions
      'Start',
      'Destination',
      'Via',
      'Route Options',
      'Fastest Route',
      'Shortest Route',
      'Avoid Tolls',
      'Avoid Highways',
    ]);
    debugPrint('✅ Google Maps Search Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    try {
      setState(() => _isLoading = true);

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showError(tr('Location services are disabled'));
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showError(tr('Location permissions are denied'));
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showError(tr('Location permissions are permanently denied'));
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _isLoading = false;
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_currentLocation!, 15),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('${tr('Error getting location')}: $e');
    }
  }

  void _onSearchChanged(String query) {
    if (query.isEmpty) {
      setState(() {
        _predictions = [];
        _showPredictions = false;
      });
      return;
    }

    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 500), () {
      _getAutocompleteSuggestions(query);
    });
  }

  Future<void> _getAutocompleteSuggestions(String query) async {
    if (_currentLocation == null) return;

    try {
      final predictions = await _placesService.getAutocompleteSuggestions(
        input: query,
        location: _currentLocation!,
      );

      setState(() {
        _predictions = predictions;
        _showPredictions = true;
      });
    } catch (e) {
      debugPrint('Error getting autocomplete: $e');
    }
  }

  Future<void> _searchPlaces(String query) async {
    if (_currentLocation == null) {
      _showError(tr('Getting your location...'));
      return;
    }

    setState(() {
      _isLoading = true;
      _showPredictions = false;
    });

    try {
      final places = await _placesService.searchPlaces(
        query: query,
        location: _currentLocation!,
        radius: 10000, // 10km
      );

      setState(() {
        _searchResults = places;
        _isLoading = false;
      });

      _updateMarkers();

      // Move camera to show all results
      if (places.isNotEmpty) {
        _fitBoundsToShowAllResults(places);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('${tr('Error searching')}: $e');
    }
  }

  void _updateMarkers() {
    setState(() {
      _markers = _searchResults.map((place) {
        return Marker(
          markerId: MarkerId(place.placeId),
          position: place.location,
          infoWindow: InfoWindow(
            title: place.name,
            snippet: place.displayAddress,
          ),
          onTap: () => _onMarkerTapped(place),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            _selectedPlace?.placeId == place.placeId
                ? BitmapDescriptor.hueBlue
                : BitmapDescriptor.hueRed,
          ),
        );
      }).toSet();

      // Add current location marker
      if (_currentLocation != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('current_location'),
            position: _currentLocation!,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen,
            ),
            infoWindow: InfoWindow(title: tr('Your Location')),
          ),
        );
      }
    });
  }

  void _fitBoundsToShowAllResults(List<Place> places) {
    if (places.isEmpty || _currentLocation == null) return;

    double minLat = _currentLocation!.latitude;
    double maxLat = _currentLocation!.latitude;
    double minLng = _currentLocation!.longitude;
    double maxLng = _currentLocation!.longitude;

    for (final place in places) {
      if (place.location.latitude < minLat) minLat = place.location.latitude;
      if (place.location.latitude > maxLat) maxLat = place.location.latitude;
      if (place.location.longitude < minLng) minLng = place.location.longitude;
      if (place.location.longitude > maxLng) maxLng = place.location.longitude;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
  }

  Future<void> _onMarkerTapped(Place place) async {
    setState(() {
      _selectedPlace = place;
      _selectedPlaceDetails = null;
    });

    // Fetch detailed information
    try {
      final details = await _placesService.getPlaceDetails(place.placeId);
      setState(() {
        _selectedPlaceDetails = details;
      });
    } catch (e) {
      debugPrint('Error fetching place details: $e');
    }
  }

  Future<void> _onPredictionTapped(AutocompletePrediction prediction) async {
    setState(() {
      _searchController.text = prediction.mainText;
      _showPredictions = false;
    });

    await _searchPlaces(prediction.description);
  }

  void _openInGoogleMaps(Place place) async {
    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${place.location.latitude},${place.location.longitude}&query_place_id=${place.placeId}',
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _callPlace(String? phoneNumber) async {
    if (phoneNumber == null) return;

    final url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _openWebsite(String? website) async {
    if (website == null) return;

    final url = Uri.parse(website);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Search Places')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: _buildSearchBar(),
          ),
        ),
      ),
      body: Stack(
        children: [
          _buildMap(),
          if (_showPredictions) _buildPredictionsList(),
          if (_selectedPlace != null) _buildPlaceDetails(),
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'location',
            mini: true,
            onPressed: _getCurrentLocation,
            child: const Icon(Icons.my_location),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'quick_search',
            onPressed: _showQuickSearchMenu,
            child: const Icon(Icons.search),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      onSubmitted: _searchPlaces,
      decoration: InputDecoration(
        hintText: tr('Search nearby (e.g., "cow hospital", "ATM", "stores")'),
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchResults = [];
                    _predictions = [];
                    _showPredictions = false;
                    _selectedPlace = null;
                    _markers = {};
                  });
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildMap() {
    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target:
            _currentLocation ?? const LatLng(20.5937, 78.9629), // India center
        zoom: _currentLocation != null ? 15 : 5,
      ),
      onMapCreated: (controller) {
        _mapController = controller;
        if (_currentLocation != null) {
          controller.animateCamera(
            CameraUpdate.newLatLngZoom(_currentLocation!, 15),
          );
        }
      },
      markers: _markers,
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      mapType: MapType.normal,
      zoomControlsEnabled: false,
    );
  }

  Widget _buildPredictionsList() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: _predictions.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final prediction = _predictions[index];
            return ListTile(
              leading: const Icon(Icons.location_on),
              title: Text(prediction.mainText),
              subtitle: Text(prediction.secondaryText),
              onTap: () => _onPredictionTapped(prediction),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPlaceDetails() {
    final place = _selectedPlace!;
    final details = _selectedPlaceDetails;

    return DraggableScrollableSheet(
      initialChildSize: 0.3,
      minChildSize: 0.1,
      maxChildSize: 0.7,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 10,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Place name
              Text(
                place.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),

              // Rating
              if (place.rating != null)
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      place.displayRating,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              const SizedBox(height: 8),

              // Status
              if (details?.openingHours != null)
                Row(
                  children: [
                    Icon(
                      details!.openingHours!.openNow
                          ? Icons.access_time
                          : Icons.access_time_filled,
                      color: details.openingHours!.openNow
                          ? Colors.green
                          : Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      details.openingHours!.statusText,
                      style: TextStyle(
                        color: details.openingHours!.openNow
                            ? Colors.green
                            : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              // Address
              _buildInfoRow(Icons.location_on, place.displayAddress),

              // Phone
              if (details?.phoneNumber != null)
                _buildInfoRow(
                  Icons.phone,
                  details!.phoneNumber!,
                  onTap: () => _callPlace(details.phoneNumber),
                ),

              // Website
              if (details?.website != null)
                _buildInfoRow(
                  Icons.language,
                  tr('Visit Website'),
                  onTap: () => _openWebsite(details?.website),
                ),

              const SizedBox(height: 16),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openInGoogleMaps(place),
                      icon: const Icon(Icons.directions),
                      label: Text(tr('Directions')),
                    ),
                  ),
                  if (details?.phoneNumber != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _callPlace(details?.phoneNumber),
                        icon: const Icon(Icons.phone),
                        label: Text(tr('Call')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // Opening hours
              if (details?.openingHours?.weekdayText.isNotEmpty ?? false) ...[
                const SizedBox(height: 16),
                Text(
                  tr('Opening Hours'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...details!.openingHours!.weekdayText.map((text) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(text),
                  );
                }),
              ],

              // Photos
              if (details?.photos.isNotEmpty ?? false) ...[
                const SizedBox(height: 16),
                Text(
                  tr('Photos'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: details!.photos.length,
                    itemBuilder: (context, index) {
                      final photo = details.photos[index];
                      final photoUrl = _placesService.getPhotoUrl(
                        photo.photoReference,
                        maxWidth: 300,
                      );

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            photoUrl,
                            width: 200,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) {
                              return Container(
                                width: 200,
                                color: Colors.grey[300],
                                child: const Icon(Icons.image_not_supported),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String text, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: Colors.blue, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 16,
                  color: onTap != null ? Colors.blue : Colors.black87,
                  decoration: onTap != null ? TextDecoration.underline : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black26,
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  void _showQuickSearchMenu() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Quick Search'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildQuickSearchChip(tr('Cow Hospital'), '🐄'),
                  _buildQuickSearchChip(tr('Veterinary'), '🏥'),
                  _buildQuickSearchChip(tr('ATM'), '💰'),
                  _buildQuickSearchChip(tr('Bank'), '🏦'),
                  _buildQuickSearchChip(tr('Agricultural Store'), '🌾'),
                  _buildQuickSearchChip(tr('Fertilizer Shop'), '🧪'),
                  _buildQuickSearchChip(tr('Tractor Repair'), '🚜'),
                  _buildQuickSearchChip(tr('Restaurant'), '🍽️'),
                  _buildQuickSearchChip(tr('Gas Station'), '⛽'),
                  _buildQuickSearchChip(tr('Pharmacy'), '💊'),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickSearchChip(String label, String emoji) {
    return ActionChip(
      label: Text('$emoji $label'),
      onPressed: () {
        Navigator.pop(context);
        _searchController.text = label;
        _searchPlaces(label);
      },
    );
  }
}
