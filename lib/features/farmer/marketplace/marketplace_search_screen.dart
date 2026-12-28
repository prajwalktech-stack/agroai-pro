// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import '/services/translation/translation_mixin.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

import 'data/marketplace_store.dart';
import 'data/marketplace_repository.dart';
import 'services/navigation_service.dart';
import '../fields/field_models.dart';
import '../fields/field_repository.dart';
import '../../../services/config.dart';

class MarketplaceSearchScreen extends StatefulWidget {
  const MarketplaceSearchScreen({super.key});

  @override
  State<MarketplaceSearchScreen> createState() =>
      _MarketplaceSearchScreenState();
}

class _MarketplaceSearchScreenState extends State<MarketplaceSearchScreen>
    with TranslationMixin {
  // Repositories & Services
  late final MarketplaceRepository _repository;
  late final NavigationService _navigationService;

  // State
  Position? _currentPosition;
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  // Search
  final TextEditingController _searchController = TextEditingController();
  List<String> _searchSuggestions = [];
  bool _showSuggestions = false;
  Timer? _searchDebounce;

  // Data
  List<MarketplaceStore> _stores = [];
  MarketplaceStore? _selectedStore;
  bool _isLoading = true;

  // Favorites & Recents
  Set<String> _favoriteStoreIds = {};
  // ignore: unused_field
  List<RecentSearch> _recentSearches = [];

  // Navigation
  VehicleType _selectedVehicle = VehicleType.bike;
  List<NavigationRoute> _routeOptions = [];
  NavigationRoute? _activeRoute;
  bool _showRouteDetails = false;

  // Fields
  List<FieldProfile> _fields = [];
  FieldProfile? _selectedField;
  bool _useFieldAsOrigin = false;

  // Streams
  StreamSubscription? _storesSubscription;
  StreamSubscription? _favoritesSubscription;
  StreamSubscription? _recentsSubscription;

  @override
  void initState() {
    super.initState();
    _repository = MarketplaceRepository();
    _navigationService = NavigationService(apiKey: AppConfig.googleMapsApiKey);

    _initializeData();
    _preloadMarketplaceSearchTranslations();
  }

  void _preloadMarketplaceSearchTranslations() {
    preloadTranslations([
      // Screen title & main UI
      'Agricultural Stores', 'Marketplace', 'Store Finder', 'Find Stores',
      'Store Locator', 'Nearby Stores', 'Search Stores',

      // Map & location
      'Your Location', 'Current Location', 'My Location',
      'Field', 'Field Location', 'Farm Location', 'My Field',
      'Location not available', 'Enable location', 'Location services',
      'Location permission required', 'Turn on GPS',

      // Search functionality
      'Search stores, products, categories...', 'Search', 'Search here',
      'Type to search', 'Find products', 'Search by name',
      'Clear search', 'Search suggestions', 'Recent searches',
      'No suggestions', 'No results found', 'Try different keywords',

      // Distance & measurements
      'm away', 'km away', 'away', 'distance', 'nearby',
      'meters', 'kilometers', 'km', 'm', 'Near you',
      'Close by', 'In your area', 'Within range',

      // Vehicle types
      'Bike', 'Two Wheeler', 'Motorcycle', 'Scooter',
      'Tractor', 'Farm Vehicle', 'Agricultural Vehicle',
      'Truck', 'Heavy Vehicle', 'Transport', 'Lorry',
      'Vehicle type', 'Select vehicle', 'Choose mode',

      // Navigation & routing
      'Get Directions', 'Directions', 'Navigate', 'Route', 'Routes',
      'Navigation', 'Start Navigation', 'Begin Navigation',
      'Failed to get directions', 'No route found', 'Route error',
      'Calculating route', 'Loading directions', 'Finding route',
      'ETA', 'Estimated Time', 'Arrival Time', 'Expected Arrival',
      'Duration', 'Travel Time', 'Time to reach',
      'Route options', 'Alternative routes', 'Choose route',
      'Fastest route', 'Shortest route', 'Best route',

      // Field selector
      'Use Current Location', 'Current Location', 'GPS Location',
      'Unnamed Field', 'Field', 'My Fields', 'Select Field',
      'Choose origin', 'Starting point', 'From location',

      // Store list
      'stores found', 'results', 'stores nearby', 'locations',
      'No stores found', 'No stores available', 'Search another area',
      'Try adjusting search', 'Expand search radius',

      // Favorites & bookmarks
      'Removed from favorites', 'Removed bookmark', 'Unfavorited',
      'Added to favorites', 'Added bookmark', 'Saved to favorites',
      'Failed to update favorites', 'Error saving', 'Update failed',
      'Favorites', 'Bookmarks', 'Saved Stores', 'My Stores',

      // Store details
      'Store Details', 'Details', 'Information', 'About Store',
      'About', 'Description', 'Overview', 'Store Info',
      'Open now', 'Currently Open', 'Available',
      'Closed', 'Currently Closed', 'Not Available',
      'Opening soon', 'Closing soon', 'Hours',
      'Opening Hours', 'Business Hours', 'Timings', 'Schedule',

      // Contact & actions
      'Call', 'Phone', 'Call Store', 'Contact', 'Call now',
      'Share', 'Share Store', 'Share Location', 'Send',
      'Open in Google Maps', 'View in Maps', 'Google Maps',
      'External Maps', 'Navigate in Maps',

      // Store information
      'Address', 'Location', 'Store Address', 'Where',
      'Phone Number', 'Contact Number', 'Mobile', 'Telephone',
      'Rating', 'Reviews', 'Customer Reviews', 'Ratings',
      'Stars', 'Review Count', 'User Ratings',

      // Categories
      'Categories', 'Store Categories', 'Types', 'Classifications',
      'Product Categories', 'Store Type', 'Business Type',

      // Products & inventory
      'Available Products', 'Products', 'Inventory', 'Stock',
      'Product List', 'Items Available', 'In Store',
      'In Stock', 'Available', 'Currently Available',
      'Low Stock', 'Limited Stock', 'Few items left',
      'Out of Stock', 'Not Available', 'Unavailable', 'Sold Out',
      'Stock Status', 'Availability', 'Product Status',

      // Product details
      'Product', 'Item', 'Product Name', 'Item Name',
      'Price', 'Cost', 'Rate', 'Amount', 'Value',
      'Unit', 'Per unit', 'Each', 'Quantity',
      'Category', 'Type', 'Product Type', 'Classification',

      // Time & date units
      'sec', 'second', 'seconds', 'min', 'minute', 'minutes',
      'h', 'hour', 'hours', 'hr', 'hrs',
      'day', 'days', 'd', 'week', 'weeks', 'month', 'months',
      'now', 'today', 'yesterday', 'ago', 'recently',

      // Map controls
      'Zoom in', 'Zoom out', 'Center map', 'Reset view',
      'Satellite', 'Map view', 'Terrain', 'Hybrid',
      'Traffic', 'Markers', 'Layers', 'Settings',

      // Loading & status
      'Loading', 'Please wait', 'Loading stores', 'Searching',
      'Fetching data', 'Getting location', 'Updating',
      'Processing', 'Initializing', 'Loading map',

      // Error messages
      'Error', 'Failed', 'Something went wrong', 'Try again',
      'No internet connection', 'Network error', 'Connection failed',
      'Timeout', 'Request failed', 'Unable to load',
      'Permission denied', 'Access denied', 'Not allowed',

      // Success messages
      'Success', 'Done', 'Complete', 'Saved', 'Updated',
      'Location found', 'Store found', 'Route calculated',

      // Actions & buttons
      'OK', 'Cancel', 'Close', 'Back', 'Done', 'Save',
      'Apply', 'Confirm', 'Yes', 'No', 'Continue',
      'Retry', 'Refresh', 'Update', 'Clear', 'Reset',
      'Show', 'Hide', 'View', 'Select', 'Choose',
      'Add', 'Remove', 'Delete', 'Edit', 'Change',

      // List & view controls
      'List', 'List View', 'Show List', 'View List',
      'Map', 'Map View', 'Show Map', 'View Map',
      'Grid', 'Grid View', 'Card View', 'Detail View',
      'Expand', 'Collapse', 'More', 'Less', 'Show All',

      // Filters & sorting
      'Filter', 'Filters', 'Sort', 'Sort by', 'Order by',
      'Distance', 'Name', 'Rating', 'Popularity',
      'Nearest first', 'Farthest first', 'A to Z', 'Z to A',
      'Highest rated', 'Lowest rated', 'Most popular',
      'Apply filters', 'Clear filters', 'Reset filters',

      // Store attributes
      'Open 24 hours', 'Always open', '24/7',
      'Home delivery', 'Delivery available', 'Free delivery',
      'Credit facility', 'Credit available', 'Payment options',
      'Parking', 'Parking available', 'Free parking',
      'Certified', 'Verified', 'Trusted', 'Authorized',
      'Premium', 'Featured', 'Popular', 'Top rated',

      // Route information
      'Via', 'Through', 'Route via', 'Along',
      'Turn left', 'Turn right', 'Go straight', 'U-turn',
      'Keep left', 'Keep right', 'Merge', 'Exit',
      'Roundabout', 'Junction', 'Intersection', 'Cross',
      'Traffic', 'Heavy traffic', 'Light traffic', 'Congestion',
      'Tolls', 'Toll road', 'Highway', 'Expressway',
      'Avoid tolls', 'Avoid highways', 'Avoid ferries',

      // Distance descriptions
      'Very close', 'Close', 'Nearby', 'Near',
      'Moderate distance', 'Far', 'Very far', 'Out of range',
      'Walking distance', 'Short drive', 'Long drive',

      // Currency & pricing
      '₹', 'Rs', 'INR', 'Rupees', 'Price', 'Cost',
      'Free', 'Paid', 'Charges', 'Fee', 'Amount',
      'Total', 'Subtotal', 'Discount', 'Offer',

      // Common measurements
      'kg', 'kilogram', 'gram', 'g', 'quintal', 'ton', 'tonne',
      'liter', 'litre', 'ml', 'milliliter',
      'piece', 'pc', 'unit', 'pack', 'bag', 'box', 'carton',
      'acre', 'hectare', 'sq ft', 'sq m',

      // Directions
      'North', 'South', 'East', 'West',
      'Northeast', 'Northwest', 'Southeast', 'Southwest',
      'Left', 'Right', 'Straight', 'Ahead', 'Behind',

      // Time of day
      'Morning', 'Afternoon', 'Evening', 'Night',
      'AM', 'PM', 'Midnight', 'Noon',

      // Days of week
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday',
      'Weekday', 'Weekend', 'Today', 'Tomorrow', 'Yesterday',

      // Help & guidance
      'Help', 'Support', 'Guide', 'Instructions', 'Tips',
      'How to use', 'Tutorial', 'FAQ', 'Contact us',
      'Report issue', 'Feedback', 'Suggestions',

      // Permissions
      'Permission required', 'Grant permission', 'Allow access',
      'Enable', 'Disable', 'Settings', 'App Settings',
      'Location permission', 'GPS permission', 'Enable GPS',

      // Search history
      'History', 'Search History', 'Recent', 'Recent Searches',
      'Clear history', 'Delete history', 'View history',

      // Store comparison
      'Compare', 'Compare Stores', 'Comparison', 'Similar Stores',
      'Alternatives', 'Other Options', 'Nearby Options',

      // Notifications
      'Notification', 'Alert', 'Message', 'Update',
      'New store', 'Price update', 'Stock update',

      // Accessibility
      'Tap to select', 'Double tap', 'Swipe', 'Scroll',
      'Pull to refresh', 'Drag to move', 'Pinch to zoom',
    ]);
    debugPrint('✅ Marketplace Search Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    _storesSubscription?.cancel();
    _favoritesSubscription?.cancel();
    _recentsSubscription?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    await _getCurrentLocation();
    await _loadFields();
    _loadFavorites();
    _loadRecentSearches();
    _loadNearbyStores();
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _isLoading = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _isLoading = false);
          return;
        }
      }

      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentPosition = position;
        _isLoading = false;
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(position.latitude, position.longitude),
          13,
        ),
      );
    } catch (e) {
      developer.log('Error getting location: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadFields() async {
    try {
      final fields = await FieldRepository.loadFields();
      setState(() => _fields = fields);
    } catch (e) {
      developer.log('Error loading fields: $e');
    }
  }

  LatLng _getFieldCenter(FieldProfile field) {
    if (field.boundary.isEmpty) {
      return const LatLng(0, 0);
    }

    double totalLat = 0;
    double totalLng = 0;

    for (final point in field.boundary) {
      totalLat += point.lat;
      totalLng += point.lng;
    }

    return LatLng(
      totalLat / field.boundary.length,
      totalLng / field.boundary.length,
    );
  }

  void _loadFavorites() {
    _favoritesSubscription = _repository.getFavorites().listen((favorites) {
      setState(() {
        _favoriteStoreIds = favorites.map((f) => f.storeId).toSet();
      });
    });
  }

  void _loadRecentSearches() {
    _recentsSubscription = _repository.getRecentSearches(limit: 10).listen((
      searches,
    ) {
      setState(() => _recentSearches = searches);
    });
  }

  void _loadNearbyStores() {
    if (_currentPosition == null) return;

    _storesSubscription?.cancel();
    _storesSubscription = _repository
        .getNearbyStores(
          latitude: _currentPosition!.latitude,
          longitude: _currentPosition!.longitude,
          radiusKm: 50,
        )
        .listen((stores) {
          setState(() {
            _stores = stores;
            _updateMapMarkers();
          });
        });
  }

  void _performSearch(String query) {
    if (query.trim().isEmpty) {
      _loadNearbyStores();
      return;
    }

    // Add to recent searches
    _repository.addRecentSearch(query: query);

    GeoPoint? nearLocation;
    if (_useFieldAsOrigin && _selectedField != null) {
      final center = _getFieldCenter(_selectedField!);
      nearLocation = GeoPoint(center.latitude, center.longitude);
    } else if (_currentPosition != null) {
      nearLocation = GeoPoint(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );
    }

    _storesSubscription?.cancel();
    _storesSubscription = _repository
        .searchStores(query: query, nearLocation: nearLocation, radiusKm: 50)
        .listen((stores) {
          setState(() {
            _stores = stores;
            _updateMapMarkers();
          });
        });
  }

  Future<void> _getSuggestions(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchSuggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    try {
      final suggestions = await _repository.getSearchSuggestions(query);
      setState(() {
        _searchSuggestions = suggestions;
        _showSuggestions = true;
      });
    } catch (e) {
      developer.log('Error getting suggestions: $e');
    }
  }

  void _updateMapMarkers() {
    _markers.clear();

    // Add current location marker
    if (_currentPosition != null && !_useFieldAsOrigin) {
      _markers.add(
        Marker(
          markerId: const MarkerId('current_location'),
          position: LatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: InfoWindow(title: tr('Your Location')),
        ),
      );
    }

    // Add field marker if selected
    if (_useFieldAsOrigin && _selectedField != null) {
      final center = _getFieldCenter(_selectedField!);
      _markers.add(
        Marker(
          markerId: const MarkerId('field_location'),
          position: center,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: InfoWindow(title: _selectedField!.name ?? tr('Field')),
        ),
      );
    }

    // Add store markers
    for (final store in _stores) {
      _markers.add(
        Marker(
          markerId: MarkerId(store.id),
          position: LatLng(store.latitude, store.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            _selectedStore?.id == store.id
                ? BitmapDescriptor.hueRed
                : BitmapDescriptor.hueOrange,
          ),
          infoWindow: InfoWindow(
            title: store.name,
            snippet: _getDistanceToStore(store),
          ),
          onTap: () => _selectStore(store),
        ),
      );
    }

    setState(() {});
  }

  String _getDistanceToStore(MarketplaceStore store) {
    double? fromLat;
    double? fromLon;

    if (_useFieldAsOrigin && _selectedField != null) {
      final center = _getFieldCenter(_selectedField!);
      fromLat = center.latitude;
      fromLon = center.longitude;
    } else if (_currentPosition != null) {
      fromLat = _currentPosition!.latitude;
      fromLon = _currentPosition!.longitude;
    }

    if (fromLat == null || fromLon == null) return '';

    final distance = _repository.getDistanceToStore(
      fromLat: fromLat,
      fromLon: fromLon,
      store: store,
    );

    if (distance < 1) {
      return '${(distance * 1000).toStringAsFixed(0)} ${tr('m away')}';
    }
    return '${distance.toStringAsFixed(1)} ${tr('km away')}';
  }

  void _selectStore(MarketplaceStore store) {
    setState(() {
      _selectedStore = store;
      _routeOptions = [];
      _activeRoute = null;
      _showRouteDetails = false;
    });
    _updateMapMarkers();
    _showStoreDetailsSheet();
  }

  Future<void> _getDirections() async {
    if (_selectedStore == null) return;

    LatLng origin;
    if (_useFieldAsOrigin && _selectedField != null) {
      origin = _getFieldCenter(_selectedField!);
    } else if (_currentPosition != null) {
      origin = LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
    } else {
      _showSnackBar(tr('Location not available'));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final routes = await _navigationService.getRouteOptions(
        origin: origin,
        destination: LatLng(
          _selectedStore!.latitude,
          _selectedStore!.longitude,
        ),
        vehicleType: _selectedVehicle,
        alternatives: true,
      );

      setState(() {
        _routeOptions = routes;
        if (routes.isNotEmpty) {
          _selectRoute(routes[0]);
        }
        _isLoading = false;
      });
    } catch (e) {
      developer.log('Error getting directions: $e');
      _showSnackBar(tr('Failed to get directions'));
      setState(() => _isLoading = false);
    }
  }

  void _selectRoute(NavigationRoute route) {
    setState(() {
      _activeRoute = route;
      _showRouteDetails = true;
    });

    _polylines.clear();
    _polylines.add(
      Polyline(
        polylineId: PolylineId(route.routeId),
        points: route.polylinePoints,
        color: Colors.blue,
        width: 5,
      ),
    );

    // Fit bounds to show entire route
    if (route.polylinePoints.isNotEmpty) {
      final bounds = _getLatLngBounds(route.polylinePoints);
      _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
    }

    setState(() {});
  }

  LatLngBounds _getLatLngBounds(List<LatLng> points) {
    double minLat = points[0].latitude;
    double maxLat = points[0].latitude;
    double minLng = points[0].longitude;
    double maxLng = points[0].longitude;

    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  Future<void> _toggleFavorite(MarketplaceStore store) async {
    try {
      if (_favoriteStoreIds.contains(store.id)) {
        await _repository.removeFromFavorites(store.id);
        _showSnackBar(tr('Removed from favorites'));
      } else {
        await _repository.addToFavorites(
          storeId: store.id,
          storeName: store.name,
        );
        _showSnackBar(tr('Added to favorites'));
      }
    } catch (e) {
      developer.log('Error toggling favorite: $e');
      _showSnackBar(tr('Failed to update favorites'));
    }
  }

  void _showStoreDetailsSheet() {
    if (_selectedStore == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _StoreDetailsSheet(
        store: _selectedStore!,
        distance: _getDistanceToStore(_selectedStore!),
        isFavorite: _favoriteStoreIds.contains(_selectedStore!.id),
        onToggleFavorite: () => _toggleFavorite(_selectedStore!),
        onGetDirections: _getDirections,
        onCall: () => _makePhoneCall(_selectedStore!.phoneNumber),
        onShare: () => _shareStore(_selectedStore!),
        onOpenInMaps: () => _openInGoogleMaps(_selectedStore!),
      ),
    );
  }

  Future<void> _makePhoneCall(String? phoneNumber) async {
    if (phoneNumber == null) return;

    final uri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _shareStore(MarketplaceStore store) async {
    final text =
        '${store.name}\n'
        '${store.address}\n'
        '${store.phoneNumber ?? ""}\n'
        'https://www.google.com/maps/search/?api=1&query=${store.latitude},${store.longitude}';

    await SharePlus.instance.share(
      ShareParams(text: text, subject: store.name),
    );
  }

  Future<void> _openInGoogleMaps(MarketplaceStore store) async {
    LatLng? origin;
    if (_useFieldAsOrigin && _selectedField != null) {
      origin = _getFieldCenter(_selectedField!);
    } else if (_currentPosition != null) {
      origin = LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
    }

    final url = await _navigationService.getGoogleMapsUrl(
      destination: LatLng(store.latitude, store.longitude),
      origin: origin,
      vehicleType: _selectedVehicle,
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Agricultural Stores')),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _getCurrentLocation,
          ),
        ],
      ),
      body: Stack(
        children: [
          // Map
          _buildMap(),

          // Search bar
          _buildSearchBar(),

          // Store list
          if (_stores.isNotEmpty) _buildStoreList(),

          // Route details
          if (_showRouteDetails && _activeRoute != null) _buildRouteDetails(),

          // Loading indicator
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Widget _buildMap() {
    if (_currentPosition == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        zoom: 13,
      ),
      markers: _markers,
      polylines: _polylines,
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      onMapCreated: (controller) => _mapController = controller,
    );
  }

  Widget _buildSearchBar() {
    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: Column(
        children: [
          Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: tr('Search stores, products, categories...'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _showSuggestions = false);
                          _loadNearbyStores();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (value) {
                _searchDebounce?.cancel();
                _searchDebounce = Timer(const Duration(milliseconds: 500), () {
                  _getSuggestions(value);
                });
              },
              onSubmitted: (value) {
                setState(() => _showSuggestions = false);
                _performSearch(value);
              },
            ),
          ),

          // Suggestions
          if (_showSuggestions && _searchSuggestions.isNotEmpty)
            Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _searchSuggestions.length,
                  itemBuilder: (context, index) {
                    final suggestion = _searchSuggestions[index];
                    return ListTile(
                      leading: const Icon(Icons.search),
                      title: Text(suggestion),
                      onTap: () {
                        _searchController.text = suggestion;
                        setState(() => _showSuggestions = false);
                        _performSearch(suggestion);
                      },
                    );
                  },
                ),
              ),
            ),

          // Vehicle selector & origin toggle
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.agriculture, size: 16),
                        const SizedBox(width: 8),
                        DropdownButton<VehicleType>(
                          value: _selectedVehicle,
                          underline: const SizedBox(),
                          isDense: true,
                          items: VehicleType.values.map((vehicle) {
                            return DropdownMenuItem(
                              value: vehicle,
                              child: Row(
                                children: [
                                  Icon(vehicle.icon, size: 16),
                                  const SizedBox(width: 8),
                                  Text(tr(vehicle.label)),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedVehicle = value);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (_fields.isNotEmpty)
                Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: () => _showFieldSelector(),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _useFieldAsOrigin ? Colors.green : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.landscape,
                        color: _useFieldAsOrigin ? Colors.white : Colors.black,
                        size: 24,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStoreList() {
    return DraggableScrollableSheet(
      initialChildSize: 0.3,
      minChildSize: 0.1,
      maxChildSize: 0.7,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 10,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${_stores.length} ${tr('stores found')}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: _stores.length,
                  itemBuilder: (context, index) {
                    final store = _stores[index];
                    return _buildStoreListItem(store);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStoreListItem(MarketplaceStore store) {
    final isFavorite = _favoriteStoreIds.contains(store.id);
    final distance = _getDistanceToStore(store);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green,
          child: Text(
            store.name.substring(0, 1).toUpperCase(),
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Text(store.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(distance),
            if (store.inventory.isNotEmpty)
              Text(
                store.inventory
                    .take(3)
                    .map((inv) => inv.productName)
                    .join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            color: isFavorite ? Colors.red : null,
          ),
          onPressed: () => _toggleFavorite(store),
        ),
        onTap: () => _selectStore(store),
      ),
    );
  }

  Widget _buildRouteDetails() {
    if (_activeRoute == null) return const SizedBox();

    return Positioned(
      bottom: 16,
      left: 16,
      right: 16,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(_selectedVehicle.icon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _activeRoute!.totalDistanceLabel,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          '${_activeRoute!.totalDurationLabel} • ${tr('ETA')} ${_activeRoute!.etaLabel}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        _showRouteDetails = false;
                        _polylines.clear();
                      });
                    },
                  ),
                ],
              ),
              if (_routeOptions.length > 1) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _routeOptions.length,
                    itemBuilder: (context, index) {
                      final route = _routeOptions[index];
                      final isSelected = route.routeId == _activeRoute!.routeId;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            '${route.totalDistanceLabel} (${route.totalDurationLabel})',
                          ),
                          selected: isSelected,
                          onSelected: (_) => _selectRoute(route),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () => _openInGoogleMaps(_selectedStore!),
                icon: const Icon(Icons.navigation),
                label: Text(tr('Start Navigation')),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFieldSelector() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.my_location),
              title: Text(tr('Use Current Location')),
              selected: !_useFieldAsOrigin,
              onTap: () {
                setState(() {
                  _useFieldAsOrigin = false;
                  _selectedField = null;
                });
                Navigator.pop(context);
                _updateMapMarkers();
                if (_searchController.text.isNotEmpty) {
                  _performSearch(_searchController.text);
                } else {
                  _loadNearbyStores();
                }
              },
            ),
            ..._fields.map((field) {
              return ListTile(
                leading: const Icon(Icons.landscape),
                title: Text(field.name ?? tr('Unnamed Field')),
                selected: _useFieldAsOrigin && _selectedField?.id == field.id,
                onTap: () {
                  setState(() {
                    _useFieldAsOrigin = true;
                    _selectedField = field;
                  });
                  Navigator.pop(context);
                  _updateMapMarkers();
                  if (_searchController.text.isNotEmpty) {
                    _performSearch(_searchController.text);
                  } else {
                    _loadNearbyStores();
                  }
                },
              );
            }),
          ],
        );
      },
    );
  }
}

class _StoreDetailsSheet extends StatefulWidget {
  final MarketplaceStore store;
  final String distance;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onGetDirections;
  final VoidCallback onCall;
  final VoidCallback onShare;
  final VoidCallback onOpenInMaps;

  const _StoreDetailsSheet({
    required this.store,
    required this.distance,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onGetDirections,
    required this.onCall,
    required this.onShare,
    required this.onOpenInMaps,
  });

  @override
  State<_StoreDetailsSheet> createState() => _StoreDetailsSheetState();
}

class _StoreDetailsSheetState extends State<_StoreDetailsSheet>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              // Handle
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

              // Store name and favorite
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.store.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      widget.isFavorite
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: widget.isFavorite ? Colors.red : null,
                    ),
                    onPressed: widget.onToggleFavorite,
                  ),
                ],
              ),

              // Distance and rating
              Row(
                children: [
                  if (widget.store.rating != null) ...[
                    const Icon(Icons.star, color: Colors.amber, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.store.rating} (${widget.store.reviewCount ?? 0})',
                    ),
                    const SizedBox(width: 16),
                  ],
                  Text(
                    widget.distance,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Address
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(widget.store.address)),
                ],
              ),
              const SizedBox(height: 8),

              // Phone
              if (widget.store.phoneNumber != null)
                Row(
                  children: [
                    const Icon(Icons.phone, size: 20),
                    const SizedBox(width: 8),
                    Text(widget.store.phoneNumber!),
                  ],
                ),
              const SizedBox(height: 8),

              // Opening hours
              if (widget.store.openingHours != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      widget.store.openingHours!.isOpenNow()
                          ? Icons.access_time
                          : Icons.access_time_filled,
                      size: 20,
                      color: widget.store.openingHours!.isOpenNow()
                          ? Colors.green
                          : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.store.openingHours!.isOpenNow()
                          ? tr('Open now')
                          : tr('Closed'),
                      style: TextStyle(
                        color: widget.store.openingHours!.isOpenNow()
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              // Description
              if (widget.store.description.isNotEmpty) ...[
                Text(
                  tr('About'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(widget.store.description),
                const SizedBox(height: 16),
              ],

              // Categories
              if (widget.store.categories.isNotEmpty) ...[
                Text(
                  tr('Categories'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.store.categories.map((category) {
                    return Chip(
                      label: Text(category),
                      backgroundColor: Colors.green[100],
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],

              // Inventory
              if (widget.store.inventory.isNotEmpty) ...[
                Text(
                  tr('Available Products'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                ...widget.store.inventory.map((inv) {
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _getStockColor(inv.status),
                      child: Icon(
                        _getStockIcon(inv.status),
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    title: Text(inv.productName),
                    subtitle: Text(tr(inv.category)),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          tr(inv.status.label),
                          style: TextStyle(
                            color: _getStockColor(inv.status),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (inv.price != null)
                          Text('₹${inv.price}/${inv.unit ?? 'unit'}'),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),
              ],

              // Action buttons
              Row(
                children: [
                  if (widget.store.phoneNumber != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onCall,
                        icon: const Icon(Icons.phone),
                        label: Text(tr('Call')),
                      ),
                    ),
                  if (widget.store.phoneNumber != null)
                    const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onShare,
                      icon: const Icon(Icons.share),
                      label: Text(tr('Share')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: widget.onGetDirections,
                icon: const Icon(Icons.directions),
                label: Text(tr('Get Directions')),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: widget.onOpenInMaps,
                icon: const Icon(Icons.map),
                label: Text(tr('Open in Google Maps')),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getStockColor(StockStatus status) {
    switch (status) {
      case StockStatus.inStock:
        return Colors.green;
      case StockStatus.low:
        return Colors.orange;
      case StockStatus.unavailable:
        return Colors.red;
    }
  }

  IconData _getStockIcon(StockStatus status) {
    switch (status) {
      case StockStatus.inStock:
        return Icons.check_circle;
      case StockStatus.low:
        return Icons.warning;
      case StockStatus.unavailable:
        return Icons.cancel;
    }
  }
}
