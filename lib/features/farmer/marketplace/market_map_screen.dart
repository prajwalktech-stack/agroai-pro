// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
//
// ✨ Enhanced Market Map Screen
//
// Features:
// - 🎨 Colorful gradient category cards with unique colors
// - 💎 Professional store list items with shadows and borders
// - ⭐ Rating badges with colored backgrounds
// - 🟢 Open/Closed status indicators
// - ❤️ Favorite toggle functionality
// - 📍 Distance and time estimates
// - 📞 Direct call and directions buttons
// - 🎯 Enhanced filter chips with icons and gradients
// - 🏪 17 agricultural store categories with custom styling
// - 🔍 Real-time Google Places search integration
// - 🗺️ Interactive map with custom markers

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmap;
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:agroai_pro/features/farmer/fields/field_models.dart';
import 'package:agroai_pro/features/farmer/fields/field_repository.dart';
import 'package:agroai_pro/features/farmer/marketplace/data/store_category.dart';
import 'package:agroai_pro/features/farmer/marketplace/data/store_inventory_repository.dart';
import 'package:agroai_pro/features/farmer/marketplace/data/store_preferences.dart';
import 'package:agroai_pro/features/farmer/maps/services/google_places_service.dart';
import 'package:agroai_pro/services/config.dart';
import '/services/translation/translation_mixin.dart';

class GooglePlace {
  final String placeId;
  final String name;
  final double lat;
  final double lon;
  final String address;
  final double? rating;
  final int? userRatingsTotal;
  final String? phoneNumber;
  final String? website;
  final List<String> types;
  final bool? openNow;
  final String? openingHours;
  final int? priceLevel;
  final String? businessStatus;
  final String? photoReference;

  String tr(String text) => text;

  GooglePlace({
    required this.placeId,
    required this.name,
    required this.lat,
    required this.lon,
    required this.address,
    this.rating,
    this.userRatingsTotal,
    this.phoneNumber,
    this.website,
    required this.types,
    this.openNow,
    this.openingHours,
    this.priceLevel,
    this.businessStatus,
    this.photoReference,
  });

  factory GooglePlace.fromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'] ?? {};
    final location = geometry['location'] ?? {};

    return GooglePlace(
      placeId: json['place_id'] ?? '',
      name: json['name'] ?? 'Unknown',
      lat: location['lat']?.toDouble() ?? 0.0,
      lon: location['lng']?.toDouble() ?? 0.0,
      address: json['vicinity'] ?? json['formatted_address'] ?? '',
      rating: json['rating']?.toDouble(),
      userRatingsTotal: json['user_ratings_total'],
      phoneNumber: json['formatted_phone_number'],
      website: json['website'],
      types: List<String>.from(json['types'] ?? []),
      openNow: json['opening_hours']?['open_now'],
      openingHours: json['opening_hours']?['weekday_text']?.join(', '),
      priceLevel: json['price_level'],
      businessStatus: json['business_status'],
      photoReference: json['photos']?[0]?['photo_reference'],
    );
  }
}

class PlaceSuggestion {
  final String placeId;
  final String description;
  final String mainText;
  final String secondaryText;
  final List<(int offset, int length)> matches;

  String tr(String text) => text;

  PlaceSuggestion({
    required this.placeId,
    required this.description,
    required this.mainText,
    required this.secondaryText,
    required this.matches,
  });

  factory PlaceSuggestion.fromJson(Map<String, dynamic> json) {
    final formatting = json['structured_formatting'] as Map<String, dynamic>?;
    final matchSource =
        (formatting?['main_text_matched_substrings'] as List?) ?? const [];
    return PlaceSuggestion(
      placeId: json['place_id'] as String? ?? '',
      description: json['description'] as String? ?? '',
      mainText:
          formatting?['main_text'] as String? ??
          json['description'] as String? ??
          '',
      secondaryText: formatting?['secondary_text'] as String? ?? '',
      matches: matchSource
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => (
              (e['offset'] as num? ?? 0).toInt(),
              (e['length'] as num? ?? 0).toInt(),
            ),
          )
          .toList(),
    );
  }
}

class _StoreSheetData {
  final Map<String, dynamic>? details;
  final List<StoreInventoryEntry> inventory;

  const _StoreSheetData({required this.details, required this.inventory});

  String tr(String text) => text;
}

enum VehicleProfile { twoWheeler, tractor, truck }

extension VehicleProfileX on VehicleProfile {
  String tr(String text) => text;

  String get label {
    switch (this) {
      case VehicleProfile.twoWheeler:
        return tr('Bike');
      case VehicleProfile.tractor:
        return tr('Tractor');
      case VehicleProfile.truck:
        return tr('Truck');
    }
  }

  IconData get icon {
    switch (this) {
      case VehicleProfile.twoWheeler:
        return Icons.two_wheeler;
      case VehicleProfile.tractor:
        return Icons.agriculture;
      case VehicleProfile.truck:
        return Icons.local_shipping;
    }
  }

  String get googleMode {
    switch (this) {
      case VehicleProfile.twoWheeler:
        return 'bicycling';
      case VehicleProfile.tractor:
      case VehicleProfile.truck:
        return 'driving';
    }
  }

  String? get googleAvoid {
    switch (this) {
      case VehicleProfile.twoWheeler:
        return null;
      case VehicleProfile.tractor:
        return 'highways';
      case VehicleProfile.truck:
        return 'ferries|tolls';
    }
  }
}

class RouteOption {
  final String id;
  final List<gmap.LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
  final String summary;
  final VehicleProfile vehicle;

  const RouteOption({
    required this.id,
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.summary,
    required this.vehicle,
  });

  String tr(String text) => text;

  String get distanceLabel {
    if (distanceMeters >= 1000) {
      return '${(distanceMeters / 1000).toStringAsFixed(1)} ${tr('km')}';
    }
    return '${distanceMeters.toStringAsFixed(0)} ${tr('m')}';
  }

  String get durationLabel {
    final minutes = durationSeconds / 60;
    if (minutes < 60) {
      return '${minutes.toStringAsFixed(0)} ${tr('min')}';
    }
    final hours = minutes ~/ 60;
    final remaining = (minutes - hours * 60).round();
    if (remaining == 0) {
      return '${hours}h';
    }
    return '${hours}h ${remaining}m';
  }
}

class MarketMapScreen extends StatefulWidget {
  const MarketMapScreen({super.key});

  @override
  State<MarketMapScreen> createState() => _MarketMapScreenState();
}

class _MarketMapScreenState extends State<MarketMapScreen>
    with TranslationMixin {
  Position? _currentPosition;
  final Set<gmap.Marker> _gmMarkers = {};
  bool _isLoading = true;
  bool _showMap = false;
  StoreCategory _selectedCategory = StoreCategory.agricultural;
  gmap.Polyline? _routeLine;
  List<GooglePlace> _currentStores = [];
  final TextEditingController _storeSearchController = TextEditingController();
  final TextEditingController _categorySearchController =
      TextEditingController();
  final Map<String, List<StoreInventoryEntry>> _inventoryCache = {};
  final Set<String> _favoritePlaceIds = {};
  List<RecentSearchEntry> _recentSearches = [];
  List<PlaceSuggestion> _autocompleteSuggestions = [];
  bool _isFetchingSuggestions = false;
  Timer? _autocompleteDebounce;
  List<GooglePlace> _categorySearchResults = [];
  bool _isSearching = false;
  bool _isCategorySearching = false;
  gmap.GoogleMapController? _mapController;
  final List<FieldProfile> _fields = [];
  FieldProfile? _selectedField;
  bool _useFieldAsOrigin = false;
  VehicleProfile _selectedVehicle = VehicleProfile.twoWheeler;
  List<RouteOption> _routeOptions = [];
  RouteOption? _activeRoute;
  GooglePlace? _activeStore;

  // Enhanced Google Places integration
  late final GooglePlacesService _placesService;

  void _initializeState() {
    _placesService = GooglePlacesService();
    _loadFavoritesAndRecents();
    _loadFields();
    _getCurrentLocation();
    _preloadMarketMapTranslations();
  }

  void _preloadMarketMapTranslations() {
    preloadTranslations([
      // Screen title & main UI
      'Market Map', 'Nearby Stores', 'Store Locator', 'Find Stores',
      'Agricultural Marketplace', 'Store Finder', 'Map View', 'List View',

      // Location & permissions
      'Welcome to Google Maps', 'Location required', 'Location services',
      'Turn on location services', 'Location permission denied',
      'Location permission denied. Please grant permission to find nearby stores.',
      'Grant permission', 'Permission Required',
      'Location permission is permanently denied. Please enable it in app settings to find nearby stores.',
      'Location found', 'Failed to get location', 'Getting your location',
      'Centered on your location', 'Error centering on location',
      'Center on my location', 'Current location', 'Your location',

      // Actions & buttons
      'Cancel', 'CANCEL', 'OK', 'RETRY', 'Retry', 'OPEN SETTINGS',
      'Confirm', 'Save', 'Done', 'Close', 'Back', 'Next',

      // Loading & status messages
      'Loading stores', 'Searching for stores', 'Loading', 'Please wait',
      'Searching', 'Fetching data', 'Loading map', 'Updating',

      // Empty states & errors
      'No stores found', 'Try adjusting your search or location',
      'No results found', 'No stores available', 'No data available',
      'Failed to load stores', 'Error loading data', 'Search failed',
      'Failed to load place', 'Error', 'Something went wrong',

      // Search functionality
      'Search stores', 'Search for places', 'Search', 'Search here',
      'Search within category', 'Type to search', 'Search results',
      'Search history cleared', 'Failed to clear search history',
      'Clear search', 'Recent Searches', 'Clear History',
      'No recent searches', 'Search suggestions', 'Did you mean',

      // Favorites
      'Favorites', 'No favorites yet', 'Add to favorites', 'Favorite',
      'Remove from favorites', 'Saved stores', 'My favorites',
      'Bookmark', 'Bookmarked', 'Remove bookmark',

      // Store categories (17 categories)
      'Categories', 'Select a category', 'All Categories',
      'Agricultural Stores', 'General agricultural supplies and equipment',
      'Fertilizer Shops', 'Chemical and organic fertilizers',
      'Farm Machinery', 'Tractors, harvesters, and equipment',
      'Seed Suppliers', 'Quality seeds and planting materials',
      'Mandis & Markets', 'Agricultural wholesale markets',
      'Pesticide Dealers', 'Crop protection products',
      'Veterinary Clinics', 'Animal health and care services',
      'Organic Farming', 'Organic inputs and certification',
      'Irrigation Equipment', 'Pumps, pipes, and irrigation systems',
      'Dairy Products', 'Milk and dairy processing supplies',
      'Poultry Supplies', 'Feed, equipment, and medicines',
      'Greenhouse Supplies', 'Protected cultivation materials',
      'Farm Tools', 'Hand tools and small equipment',
      'Storage Solutions', 'Warehousing and storage facilities',
      'Soil Testing Labs', 'Soil analysis and testing services',
      'Crop Insurance', 'Agricultural insurance providers',
      'Equipment Repair', 'Machinery repair and maintenance',

      // Store details
      'Store Details', 'Details', 'Information', 'About',
      'Store name', 'Store address', 'Contact information',
      'Business hours', 'Services offered', 'Products available',

      // Distance & location
      'Distance', 'Away', 'from field', 'km', 'm', 'meters', 'kilometers',
      'Near you', 'Nearby', 'Close by', 'In your area',
      'miles away', 'minutes away', 'walking distance',

      // Opening hours & status
      'Open', 'Closed', 'Open now', 'Closed now', 'Opening Hours',
      'Opens at', 'Closes at', 'Open 24 hours', 'Opening soon',
      'Closing soon', 'Hours', 'Schedule', 'Timings',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',

      // Ratings & reviews
      'Rating', 'Reviews', 'ratings', 'reviews', 'No reviews',
      'Top-rated', 'Highly rated', 'Customer reviews', 'User ratings',
      'Average rating', 'Stars', 'Rate this store', 'Write a review',

      // Contact actions
      'Call', 'Phone', 'Call now', 'Contact', 'Call store',
      'Phone number', 'Mobile', 'Telephone', 'Hotline',
      'Website', 'Visit website', 'View website', 'Web',
      'Could not open website',
      'Error opening website',
      'Website not available',

      // Navigation & directions
      'Directions', 'Get Directions', 'Navigate', 'Route', 'Routes',
      'Route Options', 'Select Route', 'Start Navigation',
      'View on map', 'Open in Google Maps', 'Navigate to store',
      'Estimated time', 'Travel time', 'ETA', 'Duration',

      // Vehicle profiles
      'Bike', 'Two Wheeler', 'Motorcycle', 'Scooter',
      'Tractor', 'Farm tractor', 'Agricultural vehicle',
      'Truck', 'Heavy vehicle', 'Transport', 'Lorry',
      'Vehicle type', 'Choose vehicle', 'Select mode',

      // Address components
      'Address', 'Full address', 'Location', 'Place',
      'Street', 'City', 'State', 'Pincode', 'Postal code',
      'Landmark', 'Area', 'Locality', 'Region',

      // Share functionality
      'Share', 'Share store', 'Share location', 'Share details',
      'Send', 'Forward', 'Share via', 'Copy link',

      // Filters & sorting
      'Filter', 'Filters', 'Sort', 'Sort by', 'More filters',
      'Apply filters', 'Clear filters', 'Reset filters',
      'Relevance', 'Distance', 'Rating', 'Popularity',
      'Newest first', 'Oldest first', 'Price', 'Name',
      'Stores sorted by rating - best rated first',
      'Showing', 'stores that are open now', 'Results',

      // Inventory management
      'Inventory', 'Stock', 'Availability', 'Products',
      'In Stock', 'Available', 'Low Stock', 'Limited stock',
      'Out of Stock', 'Not available', 'Unavailable', 'Sold out',
      'No inventory data available', 'Stock status', 'Quantity',
      'Updated', 'Last updated', 'Update time', 'Refresh',
      'Edit inventory', 'Manage stock', 'Update stock',
      'Add product', 'Remove product', 'Product list',

      // Product details
      'Product', 'Products', 'Item', 'Items', 'SKU',
      'Product name', 'Brand', 'Category', 'Type',
      'Price', 'Unit', 'Pack size', 'Quantity available',
      'Description', 'Specifications', 'Features',

      // Store types & attributes
      'Store', 'Shop', 'Outlet', 'Dealer', 'Supplier',
      'Retailer', 'Wholesaler', 'Distributor', 'Authorized dealer',
      'Official store', 'Certified', 'Verified', 'Trusted',
      'Premium', 'Featured', 'Popular', 'Recommended',

      // Map controls
      'Zoom in', 'Zoom out', 'Satellite view', 'Map view',
      'Terrain view', 'Hybrid view', 'Traffic', 'Layers',
      'Show markers', 'Hide markers', 'Cluster', 'Expand',

      // Field integration
      'My Fields', 'Select field', 'Field location', 'Field as origin',
      'Use field location', 'From field', 'Distance from field',
      'Nearest to field', 'Field name', 'Field boundary',

      // Quick actions
      'Quick search', 'Popular searches', 'Suggestions',
      'Browse', 'Explore', 'Discover', 'Find nearby',
      'View all', 'See more', 'Show less', 'Expand', 'Collapse',

      // Store attributes
      'Parking available', 'Home delivery', 'Online ordering',
      'Credit facility', 'Accepts cards', 'Cash only',
      'Warranty available', 'After sales service', 'Expert advice',

      // Time & date
      'Today', 'Tomorrow', 'Yesterday', 'Now', 'Soon',
      'just now', 'min ago', 'hr ago', 'day ago', 'days ago',
      'minutes', 'hours', 'days', 'weeks', 'months',

      // Actions & interactions
      'Tap to view', 'Click here', 'Select', 'Choose',
      'View details', 'View Details', 'More info', 'Learn more',
      'Read more', 'Show details', 'Hide details',

      // Messages & notifications
      'Success', 'Failed', 'Error', 'Warning', 'Info',
      'Please try again', 'Operation completed', 'Update successful',
      'Changes saved', 'Action cancelled', 'Network error',

      // Units & measurements
      'kg', 'gram', 'liter', 'ml', 'ton', 'quintal',
      'bag', 'pack', 'piece', 'unit', 'box', 'carton',

      // Currency & pricing
      '₹', 'Rs', 'Rupees', 'INR', 'Price', 'Cost',
      'Total', 'Amount', 'Free', 'Paid', 'Charges',

      // Map search autocomplete
      'Type to search places', 'Search places', 'Place search',
      'Autocomplete', 'Suggestions loading', 'No suggestions',
      'Search anywhere', 'Find on map', 'Locate',

      // Error messages
      'No internet connection', 'Network error', 'Connection failed',
      'Request timeout', 'Server error', 'Try again later',
      'Something went wrong', 'Unable to load', 'Failed to fetch',

      // Help & guidance
      'Help', 'How to use', 'Guide', 'Instructions',
      'Tips', 'FAQ', 'Support', 'Contact us',
      'Report issue', 'Feedback', 'Suggestions',

      // Accessibility
      'Tap to select', 'Double tap to open', 'Swipe to refresh',
      'Pull down to refresh', 'Scroll to view more',

      // Store list
      'Stores', 'Store list', 'All stores', 'Available stores',
      'stores found', 'store found', 'results', 'result',

      // Map markers
      'Marker', 'Pin', 'Location pin', 'Store marker',
      'Your marker', 'Selected location', 'Dropped pin',
    ]);
    debugPrint('✅ Market Map Screen: All translations preloaded');
  }

  // Removed fallback/sample data - using only real-time Google Maps data

  Future<void> _loadFields() async {
    try {
      final fields = await FieldRepository.loadFields();
      if (!mounted) return;
      setState(() {
        _fields
          ..clear()
          ..addAll(fields);
        if (_fields.isNotEmpty && _selectedField == null) {
          _selectedField = _fields.first;
        }
      });
    } catch (e) {
      developer.log('Failed to load fields: $e');
    }
  }

  Future<void> _loadFavoritesAndRecents() async {
    try {
      final favorites = await StorePreferences.loadFavorites();
      final recents = await StorePreferences.loadRecentSearches();
      if (!mounted) return;
      setState(() {
        _favoritePlaceIds
          ..clear()
          ..addAll(favorites);
        _recentSearches = recents;
      });
    } catch (e) {
      developer.log('Failed to load store preferences: $e');
    }
  }

  String get _mapsApiKey => AppConfig.googleMapsApiKey;

  Future<List<StoreInventoryEntry>> _ensureInventoryForStore(
    GooglePlace store,
  ) async {
    final cached = _inventoryCache[store.placeId];
    if (cached != null) {
      return cached;
    }
    try {
      final entries = await StoreInventoryRepository.loadInventory(
        store.placeId,
        category: _selectedCategory,
      );
      _inventoryCache[store.placeId] = entries;
      return entries;
    } catch (e) {
      developer.log('Inventory load failed: $e');
      return const [];
    }
  }

  Future<_StoreSheetData> _loadStoreSheetData(GooglePlace store) async {
    // Always fetch real-time data from Google Maps API
    final results = await Future.wait<dynamic>([
      _fetchPlaceDetails(store.placeId),
      _ensureInventoryForStore(store),
    ]);
    return _StoreSheetData(
      details: results[0] as Map<String, dynamic>?,
      inventory: (results[1] as List<StoreInventoryEntry>?) ?? const [],
    );
  }

  (Color background, Color foreground) _stockStatusPalette(StockStatus status) {
    switch (status) {
      case StockStatus.inStock:
        return (Colors.green.shade50, Colors.green.shade700);
      case StockStatus.low:
        return (Colors.orange.shade50, Colors.orange.shade700);
      case StockStatus.unavailable:
        return (Colors.red.shade50, Colors.red.shade700);
    }
  }

  Future<void> _showInventoryEditor(
    GooglePlace store,
    List<StoreInventoryEntry> entries,
  ) async {
    final updated = await showModalBottomSheet<List<StoreInventoryEntry>>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final editable = entries.map((e) => e).toList();
        StockStatus nextStatus(StockStatus status) {
          switch (status) {
            case StockStatus.inStock:
              return StockStatus.low;
            case StockStatus.low:
              return StockStatus.unavailable;
            case StockStatus.unavailable:
              return StockStatus.inStock;
          }
        }

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          builder: (context, controller) {
            return StatefulBuilder(
              builder: (context, setModalState) => Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Update availability',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.builder(
                        controller: controller,
                        itemCount: editable.length,
                        itemBuilder: (context, index) {
                          final entry = editable[index];
                          final palette = _stockStatusPalette(entry.status);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              title: Text(entry.productName),
                              subtitle: Text(entry.category),
                              trailing: ElevatedButton(
                                onPressed: () {
                                  setModalState(() {
                                    editable[index] = entry.copyWith(
                                      status: nextStatus(entry.status),
                                      updatedAt: DateTime.now(),
                                    );
                                  });
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: palette.$1,
                                  foregroundColor: palette.$2,
                                ),
                                child: Text(tr(entry.status.label)),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.of(context).pop(editable),
                        icon: const Icon(Icons.save),
                        label: const Text('Save updates'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (updated != null) {
      await _updateInventory(store, updated);
    }
  }

  String _relativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    if (diff.inDays < 1) return '${diff.inHours} hr ago';
    if (diff.inDays < 7) {
      final days = diff.inDays;
      return '$days day${days > 1 ? 's' : ''} ago';
    }
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _updateInventory(
    GooglePlace store,
    List<StoreInventoryEntry> entries,
  ) async {
    try {
      await StoreInventoryRepository.saveInventory(store.placeId, entries);
      setState(() {
        _inventoryCache[store.placeId] = entries;
      });
    } catch (e) {
      developer.log('Failed to save inventory: $e');
    }
  }

  Future<void> _toggleFavorite(String placeId) async {
    final updated = Set<String>.of(_favoritePlaceIds);
    if (updated.contains(placeId)) {
      updated.remove(placeId);
    } else {
      updated.add(placeId);
    }
    setState(() {
      _favoritePlaceIds
        ..clear()
        ..addAll(updated);
    });
    await StorePreferences.saveFavorites(updated);
  }

  Future<void> _recordRecentSearch({
    required String query,
    GooglePlace? place,
  }) async {
    try {
      final entry = RecentSearchEntry(
        query: query,
        placeId: place?.placeId,
        label: place?.name,
        lat: place?.lat,
        lon: place?.lon,
      );
      await StorePreferences.addRecentSearch(entry);
      final recents = await StorePreferences.loadRecentSearches();
      if (!mounted) return;
      setState(() => _recentSearches = recents);
    } catch (e) {
      developer.log('Failed to record recent search: $e');
    }
  }

  Future<void> _clearSearchHistory() async {
    try {
      await StorePreferences.clearRecentSearches();
      if (!mounted) return;
      setState(() => _recentSearches = []);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Search history cleared')),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      developer.log('Failed to clear search history: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Failed to clear search history')),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  gmap.LatLng? _fieldOrigin() {
    if (!_useFieldAsOrigin || _selectedField == null) return null;
    final boundary = _selectedField!.boundary;
    if (boundary.isEmpty) return null;
    final lat =
        boundary.map((p) => p.lat).reduce((a, b) => a + b) / boundary.length;
    final lon =
        boundary.map((p) => p.lng).reduce((a, b) => a + b) / boundary.length;
    return gmap.LatLng(lat, lon);
  }

  double? _distanceFromField(GooglePlace store) {
    final origin = _fieldOrigin();
    if (origin == null) return null;
    return Geolocator.distanceBetween(
          origin.latitude,
          origin.longitude,
          store.lat,
          store.lon,
        ) /
        1000;
  }

  String? _fieldDistanceLabel(GooglePlace store) {
    final distance = _distanceFromField(store);
    if (distance == null) return null;
    return '${distance.toStringAsFixed(1)} km from field';
  }

  Set<gmap.Marker> _buildMarkers(List<GooglePlace> stores) {
    final markers = <gmap.Marker>{};
    for (final store in stores) {
      final isFavorite = _favoritePlaceIds.contains(store.placeId);
      final distanceKm = _calculateDistance(store);
      final fieldLabel = _fieldDistanceLabel(store);
      final snippetParts = <String>[
        if (store.rating != null) '${store.rating!.toStringAsFixed(1)} ⭐',
        '${distanceKm.toStringAsFixed(1)} km',
        if (fieldLabel != null) fieldLabel,
      ];
      markers.add(
        gmap.Marker(
          markerId: gmap.MarkerId(store.placeId),
          position: gmap.LatLng(store.lat, store.lon),
          infoWindow: gmap.InfoWindow(
            title: store.name,
            snippet: snippetParts.join(' • '),
            onTap: () => _onStoreSelected(store),
          ),
          icon: gmap.BitmapDescriptor.defaultMarkerWithHue(
            isFavorite
                ? gmap.BitmapDescriptor.hueAzure
                : _getCategoryColor(_selectedCategory),
          ),
          onTap: () => _onStoreSelected(store),
        ),
      );
    }
    return markers;
  }

  Color _routeColor(VehicleProfile vehicle) {
    switch (vehicle) {
      case VehicleProfile.twoWheeler:
        return Colors.blueAccent;
      case VehicleProfile.tractor:
        return Colors.green;
      case VehicleProfile.truck:
        return Colors.deepOrange;
    }
  }

  List<gmap.LatLng> _decodePolyline(String encoded) {
    final List<gmap.LatLng> points = [];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      final deltaLat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += deltaLat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      final deltaLng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += deltaLng;

      points.add(gmap.LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }

  Future<void> _applySelectedStore(
    GooglePlace store, {
    required String query,
  }) async {
    setState(() {
      _currentStores = [store];
      _showMap = true;
      _storeSearchController.text = store.name;
      _autocompleteSuggestions = [];
    });
    _activeStore = store;

    _gmMarkers
      ..clear()
      ..add(
        gmap.Marker(
          markerId: gmap.MarkerId(store.placeId),
          position: gmap.LatLng(store.lat, store.lon),
          infoWindow: gmap.InfoWindow(
            title: store.name,
            snippet: store.address,
            onTap: () => _onStoreSelected(store),
          ),
          icon: gmap.BitmapDescriptor.defaultMarkerWithHue(
            gmap.BitmapDescriptor.hueRed,
          ),
          onTap: () => _onStoreSelected(store),
        ),
      );

    if (_mapController != null) {
      await _mapController!.animateCamera(
        gmap.CameraUpdate.newLatLngZoom(gmap.LatLng(store.lat, store.lon), 16),
      );
    }

    await _recordRecentSearch(query: query, place: store);
    _loadRouteOptions(store);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _showStoreDetails(store);
    });
  }

  @override
  void initState() {
    super.initState();
    _initializeState();
  }

  @override
  void dispose() {
    _storeSearchController.dispose();
    _categorySearchController.dispose();
    _autocompleteDebounce?.cancel();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoading = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _isLoading = false);
        if (mounted) {
          final result = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Location Services Disabled'),
              content: const Text(
                'Location services are disabled. Please enable them in your device settings to find nearby stores.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('CANCEL'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context, true);
                    await Geolocator.openLocationSettings();
                  },
                  child: const Text('OPEN SETTINGS'),
                ),
              ],
            ),
          );
          if (result == true) {
            // Wait a bit for user to enable location
            await Future.delayed(const Duration(seconds: 1));
            _getCurrentLocation(); // Retry
          }
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _isLoading = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  tr(
                    'Location permission denied. Please grant permission to find nearby stores.',
                  ),
                ),
                duration: const Duration(seconds: 3),
                action: SnackBarAction(
                  label: tr('RETRY'),
                  onPressed: _getCurrentLocation,
                ),
              ),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() => _isLoading = false);
        if (mounted) {
          await showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(tr('Permission Required')),
              content: Text(
                tr(
                  'Location permission is permanently denied. Please enable it in app settings to find nearby stores.',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(tr('CANCEL')),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await Geolocator.openAppSettings();
                  },
                  child: Text(tr('OPEN SETTINGS')),
                ),
              ],
            ),
          );
        }
        return;
      }

      Position position;

      // Try high accuracy first
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } catch (e) {
        developer.log('High accuracy failed, trying medium: $e');
        // Fallback to medium accuracy
        try {
          position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 10),
            ),
          );
        } catch (e2) {
          developer.log('Medium accuracy failed, trying last known: $e2');
          // Try to get last known position
          final lastKnown = await Geolocator.getLastKnownPosition();
          if (lastKnown != null) {
            position = lastKnown;
            developer.log('Using last known position');
          } else {
            // Final fallback - try low accuracy
            developer.log('Trying low accuracy as final attempt');
            position = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.low,
                timeLimit: Duration(seconds: 10),
              ),
            );
          }
        }
      }

      developer.log(
        '📍 Got user location: ${position.latitude}, ${position.longitude}',
      );

      setState(() {
        _currentPosition = position;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('Location found successfully!')),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      developer.log('Error getting location: $e');
      setState(() => _isLoading = false);
      if (mounted) {
        // Show more helpful error message
        String errorMessage = 'Failed to get your location.';
        if (e.toString().contains('timeout')) {
          errorMessage =
              'Location request timed out. Make sure GPS is enabled and you\'re not indoors.';
        } else if (e.toString().contains('network')) {
          errorMessage =
              'Network error. Please check your internet connection.';
        }

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Location Error'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(errorMessage),
                const SizedBox(height: 16),
                const Text(
                  'Tips:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text('• Make sure GPS is enabled'),
                const Text('• Try going outside or near a window'),
                const Text('• Check if location is enabled for this app'),
                const Text('• Restart your device if the issue persists'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('CANCEL'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _getCurrentLocation();
                },
                child: const Text('RETRY'),
              ),
            ],
          ),
        );
      }
    }
  }

  // Center map on user's current location
  Future<void> _centerOnUserLocation() async {
    if (_mapController == null || _currentPosition == null) {
      // If no position, try to get location again
      if (_currentPosition == null) {
        await _getCurrentLocation();
      }
      return;
    }

    try {
      // Animate camera to user's current location
      await _mapController!.animateCamera(
        gmap.CameraUpdate.newLatLngZoom(
          gmap.LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          16, // Zoom level
        ),
      );

      // Optional: Show a brief message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Centered on your location'),
            duration: Duration(seconds: 1),
          ),
        );
      }

      // Optional: Refresh location to get most recent position
      Position newPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );

      if (mounted) {
        setState(() {
          _currentPosition = newPosition;
        });

        // Update camera to new position if it changed significantly
        await _mapController!.animateCamera(
          gmap.CameraUpdate.newLatLng(
            gmap.LatLng(newPosition.latitude, newPosition.longitude),
          ),
        );
      }
    } catch (e) {
      developer.log('Error centering on user location: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to get your current location'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _loadStoresForCategory() async {
    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enable location services'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Check API key first
    if (_mapsApiKey.isEmpty) {
      developer.log('❌ ERROR: Google Maps API key is not configured!');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Google Maps API key is not configured. Please check config.dart',
            ),
            duration: Duration(seconds: 4),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isLoading = false);
      return;
    }

    // Use actual user location
    final lat = _currentPosition!.latitude;
    final lon = _currentPosition!.longitude;

    developer.log(
      '🔍 Loading ${_selectedCategory.displayName} near: $lat, $lon',
    );

    List<GooglePlace> stores = [];
    String? loadError;
    setState(() {
      _isLoading = true;
      _routeLine = null;
    });

    try {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Searching for ${_selectedCategory.displayName.toLowerCase()}...',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }

      developer.log('🔍 Starting search at: $lat, $lon');
      developer.log(
        '🔑 API Key configured: ${_mapsApiKey.substring(0, 10)}...',
      );

      final List<String> keywords = _getCategoryKeywords(_selectedCategory);
      stores = await _fetchNearbyPlacesMultiKeyword(lat, lon, keywords);

      developer.log('📊 Total stores found: ${stores.length}');
    } catch (e) {
      developer.log('❌ Error loading stores: $e');
      loadError = e.toString();
    } finally {
      // Use only real-time Google Maps data - no fallback/sample data
      _currentStores = stores;
      _gmMarkers
        ..clear()
        ..addAll(_buildMarkers(_currentStores));

      if (mounted) {
        if (_currentStores.isEmpty) {
          final networkHint =
              loadError != null &&
                  (loadError.contains('ClientException') ||
                      loadError.contains('timeout'))
              ? 'Please check your connection and try again.'
              : 'Try a broader search or adjust your category.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'No ${_selectedCategory.displayName.toLowerCase()} found nearby. $networkHint',
              ),
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'RETRY',
                onPressed: _loadStoresForCategory,
              ),
            ),
          );
        } else {
          // Show success message with real-time data count
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${tr('Found')} ${_currentStores.length} ${tr(_selectedCategory.displayName).toLowerCase()} ${tr('nearby.')}',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }

      setState(() {
        _isLoading = false;
      });
    }
  }

  List<String> _getCategoryKeywords(StoreCategory category) {
    switch (category) {
      case StoreCategory.agricultural:
        return [
          'agricultural store',
          'agro center',
          'krishi kendra',
          'farm supply store',
          'agricultural supplies',
          'agri shop',
          'fertilizer dealer',
          'seed store',
        ];
      case StoreCategory.fertilizer:
        return [
          'fertilizer shop',
          'fertilizer dealer',
          'agro chemicals',
          'urea dealer',
          'DAP fertilizer',
          'crop nutrition',
          'plant nutrients',
        ];
      case StoreCategory.machinery:
        return [
          'tractor dealer',
          'farm machinery',
          'agricultural equipment',
          'farming tools',
          'agricultural implements',
          'tractor showroom',
        ];
      case StoreCategory.seeds:
        return [
          'seed store',
          'seeds dealer',
          'hybrid seeds',
          'vegetable seeds',
          'crop seeds',
          'bija bhandar',
        ];
      case StoreCategory.mandis:
        return [
          'mandi',
          'APMC market',
          'agricultural market',
          'wholesale market',
          'grain market',
          'market yard',
        ];
      case StoreCategory.pesticides:
        return [
          'pesticide',
          'insecticide',
          'herbicide',
          'crop protection',
          'plant protection',
        ];
      case StoreCategory.veterinary:
        return [
          'veterinary',
          'animal doctor',
          'vet clinic',
          'animal hospital',
          'livestock doctor',
        ];
      case StoreCategory.organic:
        return [
          'organic store',
          'organic farming',
          'bio fertilizer',
          'organic agriculture',
          'natural farming',
        ];
      case StoreCategory.irrigation:
        return [
          'irrigation',
          'drip irrigation',
          'water pump',
          'irrigation equipment',
          'sprinkler system',
        ];
      case StoreCategory.dairy:
        return [
          'dairy farm',
          'milk collection',
          'dairy equipment',
          'cattle feed',
          'dairy supplies',
        ];
      case StoreCategory.poultry:
        return [
          'poultry farm',
          'chicken farm',
          'poultry feed',
          'poultry equipment',
          'bird farm',
        ];
      case StoreCategory.greenhouse:
        return [
          'greenhouse',
          'polyhouse',
          'nursery',
          'plant nursery',
          'seedling nursery',
        ];
      case StoreCategory.tools:
        return [
          'farm tools',
          'agricultural tools',
          'farming equipment',
          'hand tools',
          'garden tools',
        ];
      case StoreCategory.storage:
        return [
          'grain storage',
          'warehouse',
          'cold storage',
          'agricultural storage',
          'crop storage',
        ];
      case StoreCategory.testing:
        return [
          'soil testing',
          'agricultural lab',
          'crop testing',
          'soil analysis',
          'agriculture laboratory',
        ];
      case StoreCategory.insurance:
        return [
          'crop insurance',
          'agricultural insurance',
          'farm insurance',
          'livestock insurance',
        ];
      case StoreCategory.repair:
        return [
          'tractor repair',
          'farm equipment service',
          'agro machinery repair',
          'pump repair center',
          'implements service station',
        ];
    }
  }

  Future<List<GooglePlace>> _fetchNearbyPlacesMultiKeyword(
    double lat,
    double lon,
    List<String> keywords,
  ) async {
    final apiKey = _mapsApiKey;
    if (apiKey.isEmpty) {
      developer.log('Google Maps API key missing');
      return const [];
    }
    final Set<GooglePlace> allResults = {};

    developer.log(
      '🔍 Starting search for agricultural stores at location: $lat, $lon',
    );
    developer.log('🔑 Using keywords: ${keywords.take(4).join(", ")}');

    // Create HTTP client with timeout
    final client = http.Client();

    try {
      // Strategy 1: Direct Text Search (more reliable for finding specific businesses)
      for (String keyword in keywords.take(3)) {
        try {
          final textSearchUrl =
              'https://maps.googleapis.com/maps/api/place/textsearch/json'
              '?query=${Uri.encodeComponent(keyword)}'
              '&location=$lat,$lon'
              '&radius=50000' // Larger radius for better coverage
              '&key=$apiKey';

          developer.log('🔍 Text search for: $keyword');

          final textResponse = await client
              .get(Uri.parse(textSearchUrl))
              .timeout(const Duration(seconds: 15));

          if (textResponse.statusCode == 200) {
            final textData = json.decode(textResponse.body);

            if (textData['status'] == 'OK') {
              final List<dynamic> textResults = textData['results'] ?? [];
              developer.log(
                '✅ Found ${textResults.length} results for "$keyword"',
              );

              for (var place in textResults) {
                try {
                  final googlePlace = GooglePlace.fromJson(place);
                  allResults.add(googlePlace);
                  developer.log('➕ Added: ${googlePlace.name}');
                } catch (e) {
                  developer.log('❌ Error parsing place: $e');
                }
              }
            } else if (textData['status'] == 'ZERO_RESULTS') {
              developer.log('❌ No results for keyword: $keyword');
            } else {
              developer.log(
                '❌ API Error for "$keyword": ${textData['status']} - ${textData['error_message'] ?? 'Unknown error'}',
              );
            }
          } else {
            developer.log('❌ HTTP Error: ${textResponse.statusCode}');
          }

          // Small delay to avoid rate limiting
          await Future.delayed(const Duration(milliseconds: 1000));
        } catch (e) {
          developer.log('❌ Error searching for "$keyword": $e');
          continue;
        }
      }

      // Strategy 2: Nearby Search with broader types
      if (allResults.length < 10) {
        developer.log('🔍 Limited results, trying nearby search...');

        final List<String> placeTypes = [
          'store',
          'establishment',
          'point_of_interest',
        ];

        for (String placeType in placeTypes) {
          try {
            final nearbyUrl =
                'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
                '?location=$lat,$lon'
                '&radius=30000'
                '&type=$placeType'
                '&key=$apiKey';

            final nearbyResponse = await client
                .get(Uri.parse(nearbyUrl))
                .timeout(const Duration(seconds: 15));

            if (nearbyResponse.statusCode == 200) {
              final nearbyData = json.decode(nearbyResponse.body);

              if (nearbyData['status'] == 'OK') {
                final List<dynamic> nearbyResults = nearbyData['results'] ?? [];
                developer.log(
                  '🏪 Found ${nearbyResults.length} $placeType places nearby',
                );

                for (var place in nearbyResults) {
                  try {
                    final name = place['name']?.toString().toLowerCase() ?? '';
                    final types = List<String>.from(place['types'] ?? []);

                    // More lenient filtering - accept any store that might be agricultural
                    if (_isLikelyAgriculturalBusiness(name, types)) {
                      final googlePlace = GooglePlace.fromJson(place);
                      allResults.add(googlePlace);
                      developer.log('➕ Added nearby: ${googlePlace.name}');
                    }
                  } catch (e) {
                    developer.log('❌ Error parsing nearby place: $e');
                  }
                }
              }
            }

            await Future.delayed(const Duration(milliseconds: 500));
          } catch (e) {
            developer.log('❌ Error in nearby search for $placeType: $e');
          }
        }
      }

      // Strategy 3: Fallback general search
      if (allResults.length < 5) {
        developer.log('🔍 Still limited results, trying general search...');
        final basicResults = await _fetchBasicNearbyPlaces(lat, lon);
        for (var place in basicResults) {
          allResults.add(place);
          developer.log('➕ Added from basic search: ${place.name}');
        }
      }

      // Strategy 4: Emergency fallback - get any stores or businesses nearby
      if (allResults.isEmpty) {
        developer.log('🚨 No results found, trying emergency fallback...');

        // Try different search types as emergency fallback
        final emergencyTypes = ['store', 'establishment', 'point_of_interest'];

        for (String type in emergencyTypes) {
          try {
            final emergencyUrl =
                'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
                '?location=$lat,$lon'
                '&radius=50000'
                '&type=$type'
                '&key=$apiKey';

            final emergencyResponse = await client
                .get(Uri.parse(emergencyUrl))
                .timeout(const Duration(seconds: 15));

            if (emergencyResponse.statusCode == 200) {
              final emergencyData = json.decode(emergencyResponse.body);

              if (emergencyData['status'] == 'OK') {
                final emergencyResults = emergencyData['results'] as List;
                developer.log(
                  '🏪 Emergency $type search found ${emergencyResults.length} places',
                );

                // Add places that might be relevant
                for (var place in emergencyResults.take(15)) {
                  try {
                    final googlePlace = GooglePlace.fromJson(place);
                    allResults.add(googlePlace);
                    developer.log(
                      '🆘 Emergency added: ${googlePlace.name} (type: $type)',
                    );
                  } catch (e) {
                    developer.log('❌ Error parsing emergency place: $e');
                  }
                }

                // If we found some results, break out of the loop
                if (allResults.isNotEmpty) break;
              } else if (emergencyData['status'] == 'REQUEST_DENIED') {
                developer.log(
                  '🚫 API KEY ERROR: ${emergencyData['error_message'] ?? 'API key invalid or quota exceeded'}',
                );
                break; // No point trying other types if API key is invalid
              } else {
                developer.log(
                  '❌ Emergency API error for $type: ${emergencyData['status']} - ${emergencyData['error_message'] ?? 'Unknown'}',
                );
              }
            } else {
              developer.log(
                '❌ Emergency HTTP error for $type: ${emergencyResponse.statusCode}',
              );
            }

            await Future.delayed(const Duration(milliseconds: 500));
          } catch (e) {
            developer.log('❌ Emergency search failed for $type: $e');
          }
        }
      }
    } finally {
      client.close();
    }

    // Convert set to list and sort by distance and rating
    final resultList = allResults.toList();
    resultList.sort((a, b) {
      // First prioritize by distance (closer stores first)
      final distanceA =
          Geolocator.distanceBetween(lat, lon, a.lat, a.lon) / 1000; // km
      final distanceB =
          Geolocator.distanceBetween(lat, lon, b.lat, b.lon) / 1000; // km

      // If distances are similar (within 2km), sort by rating
      if ((distanceA - distanceB).abs() < 2.0) {
        final ratingA = a.rating ?? 0.0;
        final ratingB = b.rating ?? 0.0;
        return ratingB.compareTo(ratingA); // Higher rating first
      }

      return distanceA.compareTo(distanceB); // Closer distance first
    });

    developer.log(
      'Found ${resultList.length} authentic agricultural stores for category ${_selectedCategory.displayName}',
    );
    return resultList.take(30).toList(); // Return top 30 results
  }

  /// Fallback method for basic nearby search without specific keywords
  Future<List<GooglePlace>> _fetchBasicNearbyPlaces(
    double lat,
    double lon,
  ) async {
    final apiKey = _mapsApiKey;
    if (apiKey.isEmpty) {
      developer.log('Google Maps API key missing');
      return const [];
    }
    final List<GooglePlace> results = [];

    try {
      // Basic search for stores without specific keywords
      final url =
          'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
          '?location=$lat,$lon'
          '&radius=15000'
          '&type=store'
          '&key=$apiKey';

      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final places = data['results'] as List;
          developer.log('🏪 Basic search found ${places.length} places');

          for (var place in places) {
            try {
              // Use more lenient filtering for basic search
              final name = place['name']?.toString().toLowerCase() ?? '';
              final types = List<String>.from(place['types'] ?? []);

              if (_isLikelyAgriculturalBusiness(name, types)) {
                results.add(GooglePlace.fromJson(place));
                developer.log('➕ Basic search added: $name');
              }
            } catch (e) {
              developer.log('❌ Error parsing basic search place: $e');
            }
          }
        } else {
          developer.log('❌ Basic search API error: ${data['status']}');
        }
      } else {
        developer.log('❌ Basic search HTTP error: ${response.statusCode}');
      }
    } catch (e) {
      developer.log('Basic search failed: $e');
    }

    return results;
  }

  /// More lenient check for potentially agricultural businesses
  bool _isLikelyAgriculturalBusiness(String name, List<String> types) {
    final lowerName = name.toLowerCase();

    // Agricultural keywords (more comprehensive list)
    final agriculturalKeywords = [
      'agri',
      'agricultural',
      'farm',
      'seed',
      'fertilizer',
      'tractor',
      'krishi',
      'kisan',
      'crop',
      'grain',
      'feed',
      'mandi',
      'nursery',
      'pesticide',
      'organic',
      'dairy',
      'poultry',
      'irrigation',
      'greenhouse',
      'equipment',
      'machinery',
      'veterinary',
      'vet',
      'animal',
      'livestock',
      'hardware',
      'supply',
      'supplier',
      'trader',
      'trading',
      'store',
      'shop',
      'center',
      'centre',
      'depot',
      'warehouse',
      'market',
      'chemical',
      'chemicals',
      'tools',
      'implements',
    ];

    // Check if name contains any agricultural keywords
    for (String keyword in agriculturalKeywords) {
      if (lowerName.contains(keyword)) {
        developer.log('✅ Agricultural match: "$name" contains "$keyword"');
        return true;
      }
    }

    // Check business types (be more inclusive)
    final acceptableTypes = [
      'store',
      'establishment',
      'point_of_interest',
      'food',
      'hardware_store',
      'home_goods_store',
      'shopping_mall',
      'general_contractor',
      'car_repair',
      'gas_station',
    ];

    for (String type in types) {
      if (acceptableTypes.contains(type)) {
        // Additional name check for stores
        if (lowerName.contains('store') ||
            lowerName.contains('shop') ||
            lowerName.contains('center') ||
            lowerName.contains('supply')) {
          developer.log('✅ Store type match: "$name" (type: $type)');
          return true;
        }
      }
    }

    return false;
  }

  /// ✅ Fetch detailed info via Place Details API (enhanced from your suggestion)
  Future<Map<String, dynamic>?> _fetchPlaceDetails(String placeId) async {
    final apiKey = _mapsApiKey;
    if (apiKey.isEmpty) {
      developer.log('Google Maps API key missing');
      return null;
    }
    final fields = [
      'name',
      'rating',
      'formatted_phone_number',
      'opening_hours',
      'photos',
      'geometry',
      'formatted_address',
      'website',
      'reviews',
      'user_ratings_total',
      'place_id',
      'types',
      'url',
    ].join(',');

    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/details/json'
      '?place_id=$placeId&fields=$fields&key=$apiKey',
    );

    try {
      final response = await http.get(url);
      final data = json.decode(response.body);

      if (data['status'] == 'OK') {
        return data['result'];
      } else {
        developer.log('Place Details Error: ${data['status']}');
        return null;
      }
    } catch (e) {
      developer.log('Error fetching place details: $e');
      return null;
    }
  }

  /// ✅ Helper: build photo URL
  String _getPhotoUrl(String photoReference, {int maxWidth = 800}) {
    final apiKey = _mapsApiKey;
    return 'https://maps.googleapis.com/maps/api/place/photo'
        '?maxwidth=$maxWidth'
        '&photoreference=$photoReference'
        '&key=$apiKey';
  }

  // Store search methods
  void _onStoreSearchChanged(String query) {
    _autocompleteDebounce?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _autocompleteSuggestions = [];
        _isSearching = false;
      });
      return;
    }

    _autocompleteDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _fetchAutocompleteSuggestions(query.trim()),
    );
  }

  Future<void> _fetchAutocompleteSuggestions(String query) async {
    if (_currentPosition == null) return;

    setState(() {
      _isSearching = true;
      _isFetchingSuggestions = true;
    });

    try {
      final lat = _currentPosition!.latitude;
      final lon = _currentPosition!.longitude;

      // Use GooglePlacesService for enhanced universal search
      final predictions = await _placesService.getAutocompleteSuggestions(
        input: query,
        location: gmap.LatLng(lat, lon),
      );

      if (!mounted) return;

      setState(() {
        _autocompleteSuggestions = predictions
            .map(
              (pred) => PlaceSuggestion(
                placeId: pred.placeId,
                description: pred.description,
                mainText: pred.mainText,
                secondaryText: pred.secondaryText,
                matches: [],
              ),
            )
            .toList();
      });
    } catch (e) {
      developer.log('Autocomplete failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
          _isFetchingSuggestions = false;
        });
      }
    }
  }

  Future<void> _selectSuggestion(PlaceSuggestion suggestion) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isSearching = true;
      _autocompleteSuggestions = [];
    });

    try {
      // Use GooglePlacesService to get place details
      final placeDetails = await _placesService.getPlaceDetails(
        suggestion.placeId,
      );

      if (placeDetails == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No details found for this place.')),
        );
        return;
      }

      // Convert to GooglePlace for existing logic
      final store = GooglePlace(
        placeId: placeDetails.placeId,
        name: placeDetails.name,
        lat: placeDetails.location.latitude,
        lon: placeDetails.location.longitude,
        address: placeDetails.formattedAddress ?? '',
        rating: placeDetails.rating,
        userRatingsTotal: placeDetails.userRatingsTotal,
        phoneNumber: placeDetails.phoneNumber,
        website: placeDetails.website,
        types: placeDetails.types,
        openNow: placeDetails.openingHours?.openNow,
        openingHours: placeDetails.openingHours?.weekdayText.join('\n'),
        priceLevel: placeDetails.priceLevel,
        businessStatus: 'OPERATIONAL',
        photoReference: placeDetails.photos.isNotEmpty
            ? placeDetails.photos.first.photoReference
            : null,
      );

      _applySelectedStore(store, query: suggestion.description);
    } catch (e) {
      developer.log('Failed to load place from suggestion: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load place: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _performFreeTextSearch(String query) async {
    final trimmed = query.trim();
    if (_currentPosition == null || trimmed.isEmpty) return;

    setState(() {
      _isSearching = true;
      _autocompleteSuggestions = [];
    });

    try {
      // Use user's ACTUAL current location - not fixed location
      final lat = _currentPosition!.latitude;
      final lon = _currentPosition!.longitude;

      developer.log('🔍 Searching for: "$trimmed" at location: $lat, $lon');

      // Don't add agricultural keywords - use ONLY what user searched for
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/textsearch/json'
        '?query=${Uri.encodeComponent(trimmed)}'
        '&location=$lat,$lon'
        '&radius=25000'
        '&key=$_mapsApiKey',
      );

      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final results = (data['results'] as List<dynamic>?) ?? const [];

        developer.log('✅ Found ${results.length} results for "$trimmed"');

        final stores = results
            .map((place) => GooglePlace.fromJson(place as Map<String, dynamic>))
            .take(20)
            .toList();

        if (stores.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('No results found for "$trimmed"')),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Found ${stores.length} results for "$trimmed"'),
              ),
            );
          }
        }

        if (mounted) {
          setState(() {
            _currentStores = stores;
            _showMap = true;
            _gmMarkers
              ..clear()
              ..addAll(_buildMarkers(stores));
          });
        }

        if (stores.isNotEmpty) {
          await _recordRecentSearch(query: trimmed, place: stores.first);
        }

        if (_mapController != null && stores.isNotEmpty) {
          await _mapController!.animateCamera(
            gmap.CameraUpdate.newLatLngZoom(
              gmap.LatLng(stores.first.lat, stores.first.lon),
              14,
            ),
          );
        }

        if (stores.isNotEmpty) {
          _activeStore = stores.first;
          _loadRouteOptions(stores.first);
        } else {
          if (mounted) {
            setState(() {
              _routeOptions = const [];
              _activeRoute = null;
              _routeLine = null;
            });
          }
        }
      } else {
        developer.log('❌ Search API error: ${response.statusCode}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Search failed. Please try again.')),
          );
        }
      }
    } catch (e) {
      developer.log('❌ Free text search failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _loadRouteOptions(GooglePlace store) async {
    final apiKey = _mapsApiKey;
    final origin =
        _fieldOrigin() ??
        (_currentPosition != null
            ? gmap.LatLng(
                _currentPosition!.latitude,
                _currentPosition!.longitude,
              )
            : null);

    if (apiKey.isEmpty || origin == null) {
      return;
    }

    try {
      final avoid = _selectedVehicle.googleAvoid;
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json'
        '?origin=${origin.latitude},${origin.longitude}'
        '&destination=${store.lat},${store.lon}'
        '&mode=${_selectedVehicle.googleMode}'
        '&alternatives=true'
        '${avoid != null ? '&avoid=$avoid' : ''}'
        '&key=$apiKey',
      );

      final response = await http.get(uri);
      if (response.statusCode != 200) {
        return;
      }

      final data = json.decode(response.body) as Map<String, dynamic>;
      final routes = (data['routes'] as List<dynamic>?) ?? const [];
      final options = <RouteOption>[];
      for (int i = 0; i < routes.length && i < 3; i++) {
        final route = routes[i] as Map<String, dynamic>;
        final polyline =
            (route['overview_polyline'] as Map<String, dynamic>?)?['points']
                as String?;
        final legs = (route['legs'] as List<dynamic>?) ?? const [];
        if (polyline == null || legs.isEmpty) continue;
        final leg = legs.first as Map<String, dynamic>;
        final distance = (leg['distance']?['value'] as num?)?.toDouble() ?? 0.0;
        final duration = (leg['duration']?['value'] as num?)?.toDouble() ?? 0.0;
        final summary =
            route['summary'] as String? ??
            leg['start_address'] as String? ??
            'Route ${i + 1}';
        options.add(
          RouteOption(
            id: 'route_${store.placeId}_$i',
            points: _decodePolyline(polyline),
            distanceMeters: distance,
            durationSeconds: duration,
            summary: summary,
            vehicle: _selectedVehicle,
          ),
        );
      }

      if (!mounted) return;
      if (options.isEmpty) {
        setState(() {
          _routeOptions = const [];
          _activeRoute = null;
          _routeLine = null;
        });
        return;
      }

      setState(() {
        _routeOptions = options;
        _activeRoute = options.first;
        _activeStore = store;
        _routeLine = gmap.Polyline(
          polylineId: gmap.PolylineId(
            'route_${store.placeId}_${options.first.id}',
          ),
          color: _routeColor(_selectedVehicle),
          width: 6,
          points: options.first.points,
        );
      });
    } catch (e) {
      developer.log('Failed to load routes: $e');
    }
  }

  void _selectRoute(RouteOption option, GooglePlace store) {
    setState(() {
      _activeRoute = option;
      _routeLine = gmap.Polyline(
        polylineId: gmap.PolylineId('route_${store.placeId}_${option.id}'),
        color: _routeColor(option.vehicle),
        width: 6,
        points: option.points,
      );
    });
  }

  Future<void> _onVehicleSelected(
    VehicleProfile vehicle,
    GooglePlace store,
  ) async {
    if (_selectedVehicle == vehicle) return;
    setState(() => _selectedVehicle = vehicle);
    await _loadRouteOptions(store);
  }

  // Category-specific search methods
  void _onCategorySearchChanged(String query) {
    if (query.length > 2) {
      _performCategorySearch(query);
    } else {
      setState(() {
        _categorySearchResults.clear();
        _isCategorySearching = false;
      });
    }
  }

  Future<void> _performCategorySearch(String query) async {
    if (_currentPosition == null || query.trim().isEmpty) return;

    setState(() {
      _isCategorySearching = true;
    });

    try {
      final lat = _currentPosition!.latitude;
      final lon = _currentPosition!.longitude;
      final categoryKeywords = _getCategoryKeywords(_selectedCategory);
      final primaryKeyword = categoryKeywords.first;

      final apiKey = _mapsApiKey;
      if (apiKey.isEmpty) {
        developer.log('Google Maps API key missing');
        return;
      }
      final String url =
          'https://maps.googleapis.com/maps/api/place/textsearch/json'
          '?query=$query $primaryKeyword'
          '&location=$lat,$lon'
          '&radius=25000'
          '&type=store'
          '&key=$apiKey';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> results = data['results'] ?? [];

        final searchResults = results
            .take(5) // Limit to 5 results for the dropdown
            .map((place) => GooglePlace.fromJson(place))
            .toList();

        setState(() {
          _categorySearchResults = searchResults;
          _isCategorySearching = false;
        });
      } else {
        setState(() {
          _categorySearchResults.clear();
          _isCategorySearching = false;
        });
      }
    } catch (e) {
      developer.log('Error searching category stores: $e');
      setState(() {
        _categorySearchResults.clear();
        _isCategorySearching = false;
      });
    }
  }

  void _selectCategorySearchResult(GooglePlace store) {
    setState(() {
      _categorySearchResults.clear();
      _categorySearchController.clear();
    });

    // Add the selected store to current stores if not already there
    if (!_currentStores.any((s) => s.placeId == store.placeId)) {
      setState(() {
        _currentStores.add(store);
      });

      // Add marker for the selected store
      _gmMarkers.add(
        gmap.Marker(
          markerId: gmap.MarkerId(store.placeId),
          position: gmap.LatLng(store.lat, store.lon),
          infoWindow: gmap.InfoWindow(
            title: store.name,
            snippet: store.address,
            onTap: () => _onStoreSelected(store),
          ),
          icon: gmap.BitmapDescriptor.defaultMarkerWithHue(
            _getCategoryColor(_selectedCategory),
          ),
          onTap: () => _onStoreSelected(store),
        ),
      );
    }

    // Focus on the selected store
    if (_mapController != null) {
      _mapController!.animateCamera(
        gmap.CameraUpdate.newLatLngZoom(gmap.LatLng(store.lat, store.lon), 16),
      );
    }

    // Show store details immediately
    Future.delayed(const Duration(milliseconds: 500), () {
      _showStoreDetails(store);
    });
  }

  double _getCategoryColor(StoreCategory category) {
    switch (category) {
      case StoreCategory.agricultural:
        return gmap.BitmapDescriptor.hueBlue;
      case StoreCategory.fertilizer:
        return gmap.BitmapDescriptor.hueGreen;
      case StoreCategory.machinery:
        return gmap.BitmapDescriptor.hueOrange;
      case StoreCategory.seeds:
        return gmap.BitmapDescriptor.hueYellow;
      case StoreCategory.mandis:
        return gmap.BitmapDescriptor.hueRed;
      case StoreCategory.veterinary:
        return gmap.BitmapDescriptor.hueViolet;
      case StoreCategory.pesticides:
        return gmap.BitmapDescriptor.hueRose;
      case StoreCategory.irrigation:
        return gmap.BitmapDescriptor.hueAzure;
      case StoreCategory.organic:
        return gmap.BitmapDescriptor.hueGreen;
      case StoreCategory.dairy:
        return gmap.BitmapDescriptor.hueCyan;
      case StoreCategory.poultry:
        return gmap.BitmapDescriptor.hueYellow;
      case StoreCategory.greenhouse:
        return gmap.BitmapDescriptor.hueGreen;
      case StoreCategory.tools:
        return gmap.BitmapDescriptor.hueOrange;
      case StoreCategory.storage:
        return gmap.BitmapDescriptor.hueBlue;
      case StoreCategory.testing:
        return gmap.BitmapDescriptor.hueViolet;
      case StoreCategory.insurance:
        return gmap.BitmapDescriptor.hueMagenta;
      case StoreCategory.repair:
        return gmap.BitmapDescriptor.hueAzure;
    }
  }

  void _onStoreSelected(GooglePlace store) {
    _activeStore = store;
    _loadRouteOptions(store);
    _showStoreDetails(store);
  }

  void _showStoreDetails(GooglePlace store) async {
    // First show basic details, then fetch enhanced details
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildEnhancedStoreBottomSheet(store),
    );
  }

  /// ✅ Enhanced Bottom Sheet UI (inspired by your suggestion)
  Widget _buildEnhancedStoreBottomSheet(GooglePlace store) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (context, controller) => FutureBuilder<_StoreSheetData>(
        future: _loadStoreSheetData(store),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return SingleChildScrollView(
              controller: controller,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 48),
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    const Text('Loading store details...'),
                    const SizedBox(height: 120),
                  ],
                ),
              ),
            );
          }

          if (snapshot.hasError) {
            developer.log('Store sheet error: ${snapshot.error}');
          }

          final data =
              snapshot.data ??
              _StoreSheetData(
                details: null,
                inventory: _inventoryCache[store.placeId] ?? const [],
              );
          final details = data.details;
          final rawPhotos =
              (details?['photos'] as List?)?.cast<Map<String, dynamic>>() ??
              const [];
          final photos = rawPhotos.take(6).toList();
          final ratingValue =
              (details?['rating'] as num?)?.toDouble() ?? store.rating;
          final ratingLabel = ratingValue != null
              ? ratingValue.toStringAsFixed(1)
              : 'N/A';
          final userRatingsTotal =
              details?['user_ratings_total'] as int? ??
              store.userRatingsTotal ??
              0;
          final address =
              details?['formatted_address'] as String? ?? store.address;
          final phone =
              details?['formatted_phone_number'] as String? ??
              store.phoneNumber ??
              '';
          final openNow =
              details?['opening_hours']?['open_now'] as bool? ?? store.openNow;
          final website =
              details?['website'] as String? ??
              details?['url'] as String? ??
              '';
          final openingHours =
              (details?['opening_hours']?['weekday_text'] as List?)
                  ?.cast<String>() ??
              const [];
          final types =
              (details?['types'] as List?)?.cast<String>() ?? store.types;
          final isFavorite = _favoritePlaceIds.contains(store.placeId);
          final distanceKm = _calculateDistance(store);
          final fieldDistance = _fieldDistanceLabel(store);
          final isActiveStore = _activeStore?.placeId == store.placeId;
          final routeOptions = isActiveStore
              ? _routeOptions
              : const <RouteOption>[];
          final activeRoute = isActiveStore ? _activeRoute : null;
          final inventory = data.inventory;
          final latestInventoryUpdate = inventory.isEmpty
              ? null
              : inventory
                    .map((e) => e.updatedAt)
                    .reduce((a, b) => a.isAfter(b) ? a : b);

          return SingleChildScrollView(
            controller: controller,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          details?['name'] as String? ?? store.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite ? Colors.redAccent : Colors.grey,
                        ),
                        onPressed: () => _toggleFavorite(store.placeId),
                      ),
                      IconButton(
                        icon: const Icon(Icons.share_outlined),
                        onPressed: () => _shareStore(store),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.orange.shade400, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '$ratingLabel ($userRatingsTotal reviews)',
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(width: 12),
                      if (openNow != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: openNow
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            openNow ? 'Open now' : 'Closed',
                            style: TextStyle(
                              color: openNow
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        avatar: const Icon(Icons.place, size: 18),
                        label: Text('${distanceKm.toStringAsFixed(1)} km away'),
                      ),
                      if (fieldDistance != null)
                        Chip(
                          avatar: const Icon(Icons.agriculture, size: 18),
                          label: Text(fieldDistance),
                        ),
                      if (types.isNotEmpty)
                        Chip(
                          avatar: const Icon(Icons.category, size: 18),
                          label: Text(types.first.replaceAll('_', ' ')),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (photos.isNotEmpty) ...[
                    const Text(
                      'Photos',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 160,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: photos.length,
                        separatorBuilder: (context, _) =>
                            const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final photoRef =
                              photos[index]['photo_reference'] as String?;
                          if (photoRef == null) {
                            return const SizedBox.shrink();
                          }
                          final imageUrl = _getPhotoUrl(photoRef);
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              imageUrl,
                              width: 240,
                              height: 160,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return Container(
                                  width: 240,
                                  height: 160,
                                  color: Colors.grey.shade300,
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              },
                              errorBuilder: (context, error, stack) =>
                                  Container(
                                    width: 240,
                                    height: 160,
                                    color: Colors.grey.shade300,
                                    child: const Icon(
                                      Icons.broken_image,
                                      size: 48,
                                    ),
                                  ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (routeOptions.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Route options',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (activeRoute != null)
                          Text(
                            '${activeRoute.durationLabel} • ${activeRoute.distanceLabel}',
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: routeOptions.map((option) {
                        final selected = activeRoute?.id == option.id;
                        return ChoiceChip(
                          label: Text(
                            '${option.durationLabel} • ${option.distanceLabel}',
                          ),
                          selected: selected,
                          onSelected: (_) => _selectRoute(option, store),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    const SizedBox(height: 4),
                    Text(
                      'Routing preview unavailable yet — tap “Directions” to open full navigation.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Wrap(
                    spacing: 8,
                    children: VehicleProfile.values.map((vehicle) {
                      final selected = _selectedVehicle == vehicle;
                      return ChoiceChip(
                        label: Text(vehicle.label),
                        avatar: Icon(vehicle.icon, size: 18),
                        selected: selected,
                        onSelected: (_) => _onVehicleSelected(vehicle, store),
                      );
                    }).toList(),
                  ),
                  if (_fields.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: _useFieldAsOrigin,
                      title: const Text('Route from a field'),
                      subtitle: Text(
                        _useFieldAsOrigin && _selectedField != null
                            ? 'Using ${_selectedField!.name}'
                            : 'Using current location',
                      ),
                      onChanged: (value) {
                        setState(() {
                          _useFieldAsOrigin = value;
                        });
                        if (_activeStore != null) {
                          _loadRouteOptions(_activeStore!);
                        }
                      },
                    ),
                    if (_useFieldAsOrigin && _fields.length > 1)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: DropdownButton<FieldProfile>(
                          value: _selectedField,
                          isExpanded: true,
                          onChanged: (field) {
                            if (field == null) return;
                            setState(() {
                              _selectedField = field;
                            });
                            if (_activeStore != null) {
                              _loadRouteOptions(_activeStore!);
                            }
                          },
                          items: _fields
                              .map(
                                (field) => DropdownMenuItem<FieldProfile>(
                                  value: field,
                                  child: Text(
                                    field.name ?? 'Field ${field.id}',
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),
                  // Action buttons row
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade600,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => _openInGoogleMaps(store),
                          icon: const Icon(Icons.map_outlined),
                          label: const Text('Directions'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: phone.isNotEmpty
                              ? () => _callStore(phone)
                              : null,
                          icon: const Icon(Icons.call),
                          label: const Text('Call'),
                        ),
                      ),
                    ],
                  ),
                  if (website.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => _openWebsite(website),
                        icon: const Icon(Icons.language),
                        label: const Text('Visit Website'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.location_on, color: Colors.red),
                      title: Text(address),
                      subtitle: Text(
                        fieldDistance == null
                            ? '${distanceKm.toStringAsFixed(1)} km away'
                            : '${distanceKm.toStringAsFixed(1)} km away • $fieldDistance',
                      ),
                    ),
                  ),
                  if (openingHours.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: ExpansionTile(
                        leading: const Icon(
                          Icons.access_time,
                          color: Colors.indigo,
                        ),
                        title: const Text('Opening hours'),
                        children: openingHours
                            .map(
                              (line) =>
                                  ListTile(dense: true, title: Text(line)),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.phone, color: Colors.green),
                        title: Text(phone),
                        trailing: IconButton(
                          icon: const Icon(Icons.call),
                          onPressed: () => _callStore(phone),
                        ),
                      ),
                    ),
                  ],
                  if (website.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.web, color: Colors.blue),
                        title: const Text('Visit website'),
                        subtitle: Text(website),
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () => _launchWebsite(website),
                      ),
                    ),
                  ],
                  if (inventory.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Key products & stock',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (latestInventoryUpdate != null)
                          Text(
                            _relativeTime(latestInventoryUpdate),
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: inventory.map((entry) {
                        final palette = _stockStatusPalette(entry.status);
                        return Chip(
                          backgroundColor: palette.$1,
                          label: Text(
                            '${entry.productName} • ${entry.status.label}',
                            style: TextStyle(color: palette.$2),
                          ),
                        );
                      }).toList(),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _showInventoryEditor(store, inventory),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Update availability'),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    Text(
                      'No inventory data yet. Add quick availability updates to help other farmers.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    TextButton.icon(
                      onPressed: () => _showInventoryEditor(store, inventory),
                      icon: const Icon(Icons.add_chart),
                      label: const Text('Add stock info'),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openInGoogleMaps(GooglePlace store) async {
    final url =
        'https://www.google.com/maps/dir/?api=1&destination=${store.lat},${store.lon}';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Welcome to Google Maps'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_currentPosition == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Welcome to Google Maps'))),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_off, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('Location access required'),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _getCurrentLocation,
                child: const Text('Enable Location'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Welcome to Google Maps')),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_showMap) {
              setState(() => _showMap = false);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: _showMap ? _buildMapView() : _buildCategorySelection(),
    );
  }

  Widget _buildCategorySelection() {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Enhanced header with gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).primaryColor.withValues(alpha: 0.15),
                  Theme.of(context).primaryColor.withValues(alpha: 0.05),
                ],
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title with icon
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.store_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Store Finder',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Find agricultural services near you',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Google-style store search bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _storeSearchController,
                    decoration: InputDecoration(
                      hintText: 'Search for stores, markets, or services...',
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                      suffixIcon: _storeSearchController.text.isNotEmpty
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isFetchingSuggestions)
                                  const Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _storeSearchController.clear();
                                    setState(() {
                                      _autocompleteSuggestions = [];
                                      _isSearching = false;
                                    });
                                  },
                                ),
                              ],
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                    ),
                    onChanged: _onStoreSearchChanged,
                    onSubmitted: _performFreeTextSearch,
                  ),
                ),
                if (_isSearching)
                  const Padding(
                    padding: EdgeInsets.only(top: 8.0),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                // Search results
                if (_autocompleteSuggestions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _autocompleteSuggestions.length,
                      itemBuilder: (context, index) {
                        final suggestion = _autocompleteSuggestions[index];
                        return ListTile(
                          leading: Icon(
                            Icons.location_searching,
                            color: Theme.of(context).primaryColor,
                          ),
                          title: Text(
                            suggestion.mainText,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(suggestion.secondaryText),
                          onTap: () => _selectSuggestion(suggestion),
                        );
                      },
                    ),
                  ),
                ] else if (_storeSearchController.text.isEmpty &&
                    _recentSearches.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent searches',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _clearSearchHistory,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Clear'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _recentSearches.take(6).map((entry) {
                      return ActionChip(
                        avatar: const Icon(Icons.history, size: 16),
                        label: Text(entry.label ?? entry.query),
                        onPressed: () {
                          _storeSearchController.text = entry.query;
                          _performFreeTextSearch(entry.query);
                        },
                      );
                    }).toList(),
                  ),
                ],
                // Quick search for farmer-specific places
                if (_storeSearchController.text.isEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Quick search',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildQuickSearchChip(
                        '🐄 Cow Hospital',
                        'veterinary hospital',
                      ),
                      _buildQuickSearchChip('🏥 Hospital', 'hospital'),
                      _buildQuickSearchChip('🏧 ATM', 'atm'),
                      _buildQuickSearchChip('🏦 Bank', 'bank'),
                      _buildQuickSearchChip(
                        '🌾 Agri Store',
                        'agricultural store',
                      ),
                      _buildQuickSearchChip('🍽️ Restaurant', 'restaurant'),
                      _buildQuickSearchChip('⛽ Gas Station', 'gas station'),
                      _buildQuickSearchChip('💊 Pharmacy', 'pharmacy'),
                      _buildQuickSearchChip('🌱 Seed Shop', 'seed store'),
                      _buildQuickSearchChip('💧 Fertilizer', 'fertilizer shop'),
                      _buildQuickSearchChip(
                        '🚜 Tractor Dealer',
                        'tractor dealer',
                      ),
                      _buildQuickSearchChip('🏪 Mandi', 'agricultural mandi'),
                      _buildQuickSearchChip('🔧 Farm Tools', 'farming tools'),
                      _buildQuickSearchChip('🌿 Pesticides', 'pesticide shop'),
                      _buildQuickSearchChip('🐔 Poultry', 'poultry farm'),
                      _buildQuickSearchChip('🥛 Dairy', 'dairy farm'),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Select a category to find stores near your location',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          ),

          // Category grid - Changed from Expanded to fixed height
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1,
            ),
            itemCount: StoreCategory.values.length,
            itemBuilder: (context, index) {
              final category = StoreCategory.values[index];
              return _buildCategoryCard(category);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(StoreCategory category) {
    final categoryColors = {
      StoreCategory.agricultural: (
        Colors.green.shade50,
        Colors.green.shade700,
        Colors.green.shade100,
      ),
      StoreCategory.fertilizer: (
        Colors.lime.shade50,
        Colors.lime.shade700,
        Colors.lime.shade100,
      ),
      StoreCategory.machinery: (
        Colors.orange.shade50,
        Colors.orange.shade700,
        Colors.orange.shade100,
      ),
      StoreCategory.seeds: (
        Colors.amber.shade50,
        Colors.amber.shade700,
        Colors.amber.shade100,
      ),
      StoreCategory.mandis: (
        Colors.red.shade50,
        Colors.red.shade700,
        Colors.red.shade100,
      ),
      StoreCategory.pesticides: (
        Colors.pink.shade50,
        Colors.pink.shade700,
        Colors.pink.shade100,
      ),
      StoreCategory.veterinary: (
        Colors.purple.shade50,
        Colors.purple.shade700,
        Colors.purple.shade100,
      ),
      StoreCategory.organic: (
        Colors.teal.shade50,
        Colors.teal.shade700,
        Colors.teal.shade100,
      ),
      StoreCategory.irrigation: (
        Colors.blue.shade50,
        Colors.blue.shade700,
        Colors.blue.shade100,
      ),
      StoreCategory.dairy: (
        Colors.cyan.shade50,
        Colors.cyan.shade700,
        Colors.cyan.shade100,
      ),
      StoreCategory.poultry: (
        Colors.yellow.shade50,
        Colors.yellow.shade700,
        Colors.yellow.shade100,
      ),
      StoreCategory.greenhouse: (
        Colors.lightGreen.shade50,
        Colors.lightGreen.shade700,
        Colors.lightGreen.shade100,
      ),
      StoreCategory.tools: (
        Colors.deepOrange.shade50,
        Colors.deepOrange.shade700,
        Colors.deepOrange.shade100,
      ),
      StoreCategory.storage: (
        Colors.indigo.shade50,
        Colors.indigo.shade700,
        Colors.indigo.shade100,
      ),
      StoreCategory.testing: (
        Colors.deepPurple.shade50,
        Colors.deepPurple.shade700,
        Colors.deepPurple.shade100,
      ),
      StoreCategory.insurance: (
        Colors.blueGrey.shade50,
        Colors.blueGrey.shade700,
        Colors.blueGrey.shade100,
      ),
      StoreCategory.repair: (
        Colors.brown.shade50,
        Colors.brown.shade700,
        Colors.brown.shade100,
      ),
    };

    final colors =
        categoryColors[category] ??
        (Colors.grey.shade50, Colors.grey.shade700, Colors.grey.shade100);
    final isSelected = _selectedCategory == category;

    return Card(
      elevation: isSelected ? 8 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? BorderSide(color: colors.$2, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => _selectCategory(category),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.$1, colors.$3],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: colors.$2.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(category.icon, size: 32, color: colors.$2),
                ),
                const SizedBox(height: 12),
                Text(
                  category.displayName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colors.$2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (isSelected) ...[
                  const SizedBox(height: 4),
                  Container(
                    width: 24,
                    height: 3,
                    decoration: BoxDecoration(
                      color: colors.$2,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMapView() {
    return Stack(
      children: [
        gmap.GoogleMap(
          initialCameraPosition: gmap.CameraPosition(
            target: gmap.LatLng(
              _currentPosition!.latitude,
              _currentPosition!.longitude,
            ),
            zoom: 14,
          ),
          markers: _gmMarkers,
          polylines: _routeLine != null ? {_routeLine!} : {},
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          mapToolbarEnabled: false,
          onMapCreated: (gmap.GoogleMapController controller) {
            _mapController = controller;
            // Center on selected store if we have one from search
            if (_currentStores.length == 1) {
              final store = _currentStores.first;
              controller.animateCamera(
                gmap.CameraUpdate.newLatLngZoom(
                  gmap.LatLng(store.lat, store.lon),
                  16,
                ),
              );
            }
          },
        ),
        // Category-specific search bar
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _categorySearchController,
                  decoration: InputDecoration(
                    hintText:
                        'Search ${_selectedCategory.displayName.toLowerCase()}...',
                    hintStyle: TextStyle(color: Colors.grey[500]),
                    prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                    suffixIcon: _categorySearchController.text.isNotEmpty
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_isCategorySearching)
                                const Padding(
                                  padding: EdgeInsets.all(12.0),
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _categorySearchController.clear();
                                  setState(() {
                                    _categorySearchResults.clear();
                                    _isCategorySearching = false;
                                  });
                                },
                              ),
                            ],
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                  onChanged: _onCategorySearchChanged,
                  onSubmitted: _performCategorySearch,
                ),
                // Category search results
                if (_categorySearchResults.isNotEmpty)
                  Container(
                    constraints: const BoxConstraints(maxHeight: 150),
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _categorySearchResults.length,
                      itemBuilder: (context, index) {
                        final store = _categorySearchResults[index];
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            _selectedCategory.icon,
                            color: Theme.of(context).primaryColor,
                            size: 20,
                          ),
                          title: Text(
                            store.name,
                            style: const TextStyle(fontSize: 14),
                          ),
                          subtitle: Text(
                            store.address,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          trailing: store.rating != null
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.star,
                                      color: Colors.orange,
                                      size: 14,
                                    ),
                                    Text(
                                      store.rating!.toStringAsFixed(1),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                )
                              : null,
                          onTap: () => _selectCategorySearchResult(store),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        // Loading indicator when searching
        if (_isLoading)
          Positioned(
            top: 100,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(
                      'Searching for ${_selectedCategory.displayName.toLowerCase()}...',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Current location button (Google Maps style)
        Positioned(
          bottom: 200,
          right: 16,
          child: FloatingActionButton(
            mini: true,
            backgroundColor: Colors.white,
            elevation: 4,
            onPressed: _centerOnUserLocation,
            child: Icon(Icons.my_location, color: Colors.blue[700], size: 24),
          ),
        ),
        // No results message
        if (!_isLoading && _currentStores.isEmpty && _showMap)
          Positioned(
            top: 100,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No ${_selectedCategory.displayName.toLowerCase()} found nearby',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Try searching in a different area or adjust your search',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _loadStoresForCategory,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Retry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _showMap = false;
                          });
                        },
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Back'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        // Bottom sheet with results
        if (_currentStores.isNotEmpty)
          DraggableScrollableSheet(
            initialChildSize: 0.3,
            minChildSize: 0.1,
            maxChildSize: 0.7,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    // Header with close button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _storeSearchController.text.isNotEmpty
                                  ? 'Results for "${_storeSearchController.text}"'
                                  : 'Nearby ${_selectedCategory.displayName}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () =>
                                setState(() => _currentStores.clear()),
                          ),
                        ],
                      ),
                    ),

                    // Filter chips (Google Maps style)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildGoogleStyleFilter('Relevance', true),
                            const SizedBox(width: 8),
                            _buildGoogleStyleFilter('Open now', false),
                            const SizedBox(width: 8),
                            _buildGoogleStyleFilter('Top-rated', false),
                            const SizedBox(width: 8),
                            _buildGoogleStyleFilter('More filters', false),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Store list
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: _currentStores.length,
                        padding: EdgeInsets.zero,
                        itemBuilder: (context, index) {
                          return _buildEnhancedStoreListItem(
                            _currentStores[index],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildEnhancedStoreListItem(GooglePlace store) {
    final distance = _calculateDistance(store);
    final rating = store.rating?.toStringAsFixed(1) ?? '4.0';
    final reviews = store.userRatingsTotal?.toString() ?? '10';
    final phone = store.phoneNumber ?? '';
    final isOpen = store.openNow ?? true;
    final isFavorite = _favoritePlaceIds.contains(store.placeId);

    return InkWell(
      onTap: () => _showStoreDetails(store),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Store icon with gradient background
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      Theme.of(context).primaryColor.withValues(alpha: 0.2),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _selectedCategory.icon,
                  color: Theme.of(context).primaryColor,
                  size: 32,
                ),
              ),
              const SizedBox(width: 12),

              // Store details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            store.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? Colors.red : Colors.grey,
                            size: 20,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => _toggleFavorite(store.placeId),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Rating and status
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.orange,
                                size: 14,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                rating,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '($reviews)',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isOpen
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isOpen ? 'Open' : 'Closed',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isOpen
                                  ? Colors.green.shade700
                                  : Colors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Distance and time
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${distance.toStringAsFixed(1)} km',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${(distance * 60 / 40).round()} min',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),

                    // Action buttons
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openInGoogleMaps(store),
                            icon: const Icon(Icons.directions, size: 16),
                            label: const Text(
                              'Directions',
                              style: TextStyle(fontSize: 11),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                            ),
                          ),
                        ),
                        if (phone.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _callStore(phone),
                              icon: const Icon(Icons.phone, size: 16),
                              label: const Text(
                                'Call',
                                style: TextStyle(fontSize: 11),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectCategory(StoreCategory category) {
    setState(() {
      _selectedCategory = category;
      _showMap = true;
      // Clear category search when switching categories
      _categorySearchController.clear();
      _categorySearchResults.clear();
      _isCategorySearching = false;
    });
    _loadStoresForCategory();
  }

  double _calculateDistance(GooglePlace store) {
    if (_currentPosition == null) return 0.0;
    return Geolocator.distanceBetween(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
          store.lat,
          store.lon,
        ) /
        1000; // Convert to kilometers
  }

  void _callStore(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWebsite(String website) async {
    try {
      String url = website;
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'https://$url';
      }
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not open website')));
      }
    } catch (e) {
      developer.log('Failed to open website: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error opening website: $e')));
    }
  }

  /// ✅ Launch website helper
  Future<void> _launchWebsite(String website) async {
    final uri = Uri.parse(website);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _shareStore(GooglePlace store) {
    final text = StringBuffer()
      ..writeln(store.name)
      ..writeln(store.address)
      ..writeln('Location: ${store.lat}, ${store.lon}')
      ..writeln(
        'View in Google Maps: https://www.google.com/maps/search/?api=1&query=${store.lat},${store.lon}&query_place_id=${store.placeId}',
      );
    SharePlus.instance.share(
      ShareParams(text: text.toString(), subject: 'Visit ${store.name}'),
    );
  }

  void _sortStoresByRating() {
    setState(() {
      _currentStores.sort((a, b) {
        final ratingA = a.rating ?? 0.0;
        final ratingB = b.rating ?? 0.0;
        return ratingB.compareTo(ratingA); // Higher rating first
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Stores sorted by rating - best rated first'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _filterOpenStores() {
    final openStores = _currentStores
        .where((store) => store.openNow != false)
        .toList();

    setState(() {
      _currentStores = openStores;
    });

    // Update markers
    _gmMarkers.clear();
    for (final store in _currentStores) {
      _gmMarkers.add(
        gmap.Marker(
          markerId: gmap.MarkerId(store.placeId),
          position: gmap.LatLng(store.lat, store.lon),
          infoWindow: gmap.InfoWindow(
            title: store.name,
            snippet: store.address,
            onTap: () => _onStoreSelected(store),
          ),
          icon: gmap.BitmapDescriptor.defaultMarkerWithHue(
            _getCategoryColor(_selectedCategory),
          ),
          onTap: () => _onStoreSelected(store),
        ),
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Showing ${_currentStores.length} stores that are open now',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildGoogleStyleFilter(String label, bool isSelected) {
    IconData? icon;
    Color? color;

    switch (label) {
      case 'Open now':
        icon = Icons.access_time;
        color = Colors.green;
        break;
      case 'Top-rated':
        icon = Icons.star;
        color = Colors.orange;
        break;
      case 'Relevance':
        icon = Icons.sort;
        color = Colors.blue;
        break;
      case 'More filters':
        icon = Icons.tune;
        color = Colors.purple;
        break;
    }

    return InkWell(
      onTap: () {
        // Handle filter actions
        switch (label) {
          case 'Open now':
            _filterOpenStores();
            break;
          case 'Top-rated':
            _sortStoresByRating();
            break;
          case 'Relevance':
            _loadStoresForCategory();
            break;
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    (color ?? Colors.blue).withValues(alpha: 0.1),
                    (color ?? Colors.blue).withValues(alpha: 0.2),
                  ],
                )
              : null,
          color: isSelected ? null : Colors.white,
          border: Border.all(
            color: isSelected ? (color ?? Colors.blue) : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: (color ?? Colors.blue).withValues(alpha: 0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: isSelected ? (color ?? Colors.blue) : Colors.grey[600],
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? (color ?? Colors.blue) : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
            if (label == 'Relevance' && isSelected) ...[
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down,
                size: 16,
                color: isSelected ? (color ?? Colors.blue) : Colors.grey[600],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuickSearchChip(String label, String query) {
    return ActionChip(
      label: Text(label),
      backgroundColor: Colors.blue.shade50,
      labelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      onPressed: () async {
        // Set the search text
        _storeSearchController.text = query;

        // Show loading state
        setState(() {
          _isSearching = true;
          _showMap = true; // Switch to map view
        });

        // Perform the search to get real Google Maps results
        await _performFreeTextSearch(query);

        // Ensure map view is shown with results
        if (mounted && _currentStores.isNotEmpty) {
          setState(() {
            _isSearching = false;
          });

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Found ${_currentStores.length} ${label.toLowerCase()} nearby',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
    );
  }
}
