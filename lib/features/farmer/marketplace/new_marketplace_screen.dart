// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';
import '/services/config.dart';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';
import 'dart:developer' as developer;

// Crop data model
class Crop {
  final String name;
  final String emoji;
  final String category;
  final List<String> seasons;

  const Crop({
    required this.name,
    required this.emoji,
    required this.category,
    required this.seasons,
  });
}

// Mandi data model
class MandiLocation {
  final String name;
  final String state;
  final String district;
  final double distance;
  final bool isOpen;
  final String timings;
  final double latitude;
  final double longitude;
  final String address;
  final String phone;
  final String? photoUrl;
  final String description;
  final List<String> facilities;

  const MandiLocation({
    required this.name,
    required this.state,
    required this.district,
    required this.distance,
    required this.isOpen,
    required this.timings,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.phone,
    this.photoUrl,
    required this.description,
    required this.facilities,
  });
}

// Price data model
class CropPrice {
  final String commodity;
  final double modalPrice;
  final double minPrice;
  final double maxPrice;
  final String market;
  final String state;
  final String arrivalDate;
  final String variety;

  const CropPrice({
    required this.commodity,
    required this.modalPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.market,
    required this.state,
    required this.arrivalDate,
    required this.variety,
  });
}

// Indian crops database
const List<Crop> indianCrops = [
  // Cereals
  Crop(
    name: 'Rice',
    emoji: '🌾',
    category: 'Cereals',
    seasons: ['Kharif', 'Rabi'],
  ),
  Crop(name: 'Wheat', emoji: '🌾', category: 'Cereals', seasons: ['Rabi']),
  Crop(
    name: 'Maize',
    emoji: '🌽',
    category: 'Cereals',
    seasons: ['Kharif', 'Rabi'],
  ),
  Crop(name: 'Bajra', emoji: '🌾', category: 'Cereals', seasons: ['Kharif']),
  Crop(
    name: 'Jowar',
    emoji: '🌾',
    category: 'Cereals',
    seasons: ['Kharif', 'Rabi'],
  ),

  // Pulses
  Crop(name: 'Tur Dal', emoji: '🥜', category: 'Pulses', seasons: ['Kharif']),
  Crop(name: 'Gram', emoji: '🥜', category: 'Pulses', seasons: ['Rabi']),
  Crop(
    name: 'Moong Dal',
    emoji: '🥜',
    category: 'Pulses',
    seasons: ['Kharif', 'Zaid'],
  ),
  Crop(
    name: 'Urad Dal',
    emoji: '🥜',
    category: 'Pulses',
    seasons: ['Kharif', 'Zaid'],
  ),
  Crop(name: 'Masoor', emoji: '🥜', category: 'Pulses', seasons: ['Rabi']),

  // Vegetables
  Crop(
    name: 'Tomato',
    emoji: '🍅',
    category: 'Vegetables',
    seasons: ['All Season'],
  ),
  Crop(
    name: 'Onion',
    emoji: '🧅',
    category: 'Vegetables',
    seasons: ['All Season'],
  ),
  Crop(name: 'Potato', emoji: '🥔', category: 'Vegetables', seasons: ['Rabi']),
  Crop(name: 'Cabbage', emoji: '🥬', category: 'Vegetables', seasons: ['Rabi']),
  Crop(
    name: 'Cauliflower',
    emoji: '🥦',
    category: 'Vegetables',
    seasons: ['Rabi'],
  ),
  Crop(
    name: 'Brinjal',
    emoji: '🍆',
    category: 'Vegetables',
    seasons: ['All Season'],
  ),
  Crop(
    name: 'Chilli',
    emoji: '🌶️',
    category: 'Vegetables',
    seasons: ['Kharif'],
  ),
  Crop(name: 'Carrot', emoji: '🥕', category: 'Vegetables', seasons: ['Rabi']),
  Crop(name: 'Peas', emoji: '🫘', category: 'Vegetables', seasons: ['Rabi']),
  Crop(name: 'Okra', emoji: '🫛', category: 'Vegetables', seasons: ['Kharif']),

  // Fruits
  Crop(name: 'Mango', emoji: '🥭', category: 'Fruits', seasons: ['Zaid']),
  Crop(
    name: 'Banana',
    emoji: '🍌',
    category: 'Fruits',
    seasons: ['All Season'],
  ),
  Crop(name: 'Grapes', emoji: '🍇', category: 'Fruits', seasons: ['Rabi']),
  Crop(name: 'Apple', emoji: '🍎', category: 'Fruits', seasons: ['Rabi']),
  Crop(name: 'Orange', emoji: '🍊', category: 'Fruits', seasons: ['Rabi']),
  Crop(
    name: 'Pomegranate',
    emoji: '🍑',
    category: 'Fruits',
    seasons: ['All Season'],
  ),
  Crop(
    name: 'Papaya',
    emoji: '🍈',
    category: 'Fruits',
    seasons: ['All Season'],
  ),

  // Cash Crops
  Crop(
    name: 'Cotton',
    emoji: '🌸',
    category: 'Cash Crops',
    seasons: ['Kharif'],
  ),
  Crop(
    name: 'Sugarcane',
    emoji: '🎋',
    category: 'Cash Crops',
    seasons: ['All Season'],
  ),
  Crop(
    name: 'Groundnut',
    emoji: '🥜',
    category: 'Oil Seeds',
    seasons: ['Kharif', 'Rabi'],
  ),
  Crop(
    name: 'Soybean',
    emoji: '🫘',
    category: 'Oil Seeds',
    seasons: ['Kharif'],
  ),
  Crop(name: 'Mustard', emoji: '🌻', category: 'Oil Seeds', seasons: ['Rabi']),
  Crop(
    name: 'Sunflower',
    emoji: '🌻',
    category: 'Oil Seeds',
    seasons: ['Kharif', 'Rabi'],
  ),
];

class NewMarketplaceScreen extends StatefulWidget {
  const NewMarketplaceScreen({super.key});

  @override
  State<NewMarketplaceScreen> createState() => _NewMarketplaceScreenState();
}

class _NewMarketplaceScreenState extends State<NewMarketplaceScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  Position? _currentPosition;
  bool _isLoadingLocation = true;
  String _selectedCategory = 'All';
  Crop? _selectedCrop;
  String _currentSeason = 'Kharif';
  List<CropPrice> _prices = [];
  bool _isLoadingPrices = false;
  String? _aiPrediction;
  bool _isLoadingPrediction = false;
  String? _userState; // Store user's state from profile
  String? _userDistrict; // Store user's district
  String? _userCity; // Store user's city
  String? _userVillage; // Store user's village
  bool _isPriceFromAI = false; // Track if prices are from AI or Government API

  // New features
  String? _futurePricePrediction;
  bool _isLoadingFuturePrediction = false;
  String? _nextSeasonRecommendation;
  bool _isLoadingNextSeason = false;
  String? _weatherImpactAnalysis;
  bool _isLoadingWeatherImpact = false;

  // Mandis real-time data
  List<MandiLocation> _mandis = [];
  bool _isLoadingMandis = false;

  // User language preference
  String _userLanguage = 'en';
  String _userLanguageName = 'English';

  final List<String> categories = [
    'All',
    'Cereals',
    'Pulses',
    'Vegetables',
    'Fruits',
    'Cash Crops',
    'Oil Seeds',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _detectCurrentSeason();
    _loadUserState();
    _getCurrentLocation();
    _preloadNewMarketplaceTranslations();
  }

  void _preloadNewMarketplaceTranslations() {
    // Load user language preference
    SharedPreferences.getInstance().then((prefs) {
      _userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi',
        'kn': 'Kannada',
        'te': 'Telugu',
        'ta': 'Tamil',
      };
      _userLanguageName = languageNames[_userLanguage] ?? 'English';
    });

    preloadTranslations([
      // Screen title & main tabs
      'Marketplace & Prices', 'Marketplace', 'Market', 'Prices',
      'Crops', 'Select Crops', 'Choose Crop', 'Crop Selection',
      'Mandis', 'Markets', 'Market Locations', 'Trading Centers',

      // Seasons (3 main seasons)
      'Kharif', 'Rabi', 'Zaid', 'All Season',
      'Kharif Season', 'Rabi Season', 'Zaid Season',
      'Monsoon crops (June-October)', 'Monsoon Season', 'Rainy Season',
      'Winter crops (November-March)', 'Winter Season',
      'Summer crops (April-May)', 'Summer Season',
      'Current Season', 'Season:', 'Season', 'Growing Season',
      'Select Season', 'Choose Season', 'Season Filter',

      // Categories (7 categories)
      'All', 'All Categories', 'View All',
      'Cereals', 'Grains', 'Foodgrains',
      'Pulses', 'Legumes', 'Dal',
      'Vegetables', 'Veggies', 'Sabzi',
      'Fruits', 'Fresh Fruits',
      'Cash Crops', 'Commercial Crops',
      'Oil Seeds', 'Oilseeds', 'Oil Crops',

      // Crop selection UI
      'Select a crop to view prices', 'Choose a crop', 'Pick a crop',
      'Tap to view prices', 'Click to see prices',
      'In Season', 'Currently Growing', 'Available',
      'Off Season', 'Not in Season', 'Out of Season',

      // Crop names (30+ crops)
      'Rice', 'Wheat', 'Maize', 'Bajra', 'Jowar',
      'Tur Dal', 'Gram', 'Moong Dal', 'Urad Dal', 'Masoor',
      'Tomato', 'Onion', 'Potato', 'Cabbage', 'Cauliflower',
      'Brinjal', 'Chilli', 'Carrot', 'Peas', 'Okra',
      'Mango', 'Banana', 'Grapes', 'Apple', 'Orange',
      'Pomegranate', 'Papaya', 'Cotton', 'Sugarcane',
      'Groundnut', 'Soybean', 'Mustard', 'Sunflower',

      // Price tab
      'Current Prices in', 'Current Prices', 'Today Prices',
      'Market Prices', 'Latest Prices', 'Live Prices',
      'No prices available', 'No data available', 'Prices not found',
      'Try selecting another crop or check back later',
      'Select different crop', 'Try again later', 'Check back soon',

      // Price details
      'Modal Price', 'Average Price', 'Market Price',
      'Min Price', 'Minimum Price', 'Lowest Price',
      'Max Price', 'Maximum Price', 'Highest Price',
      'Market', 'Mandi', 'Market Name', 'Trading Center',
      'State', 'Region', 'Location',
      'Variety', 'Grade', 'Quality', 'Type',
      'Arrival Date', 'Date', 'Last Updated', 'Reported On',

      // Price sources & data quality
      'Data Source', 'Source', 'Data From',
      'Government API Data', 'Official Data', 'Government Source',
      'AI-Generated Estimates', 'AI Prediction', 'AI Estimate',
      'Data from official agricultural markets',
      'Official agricultural market data',
      'Real-time AI predictions when government data unavailable',
      'AI-powered estimates',
      'Official', 'Verified', 'Government',
      'AI Estimate', 'Estimated', 'Predicted',

      // AI sections (4 major AI features)
      'AI Market Analysis', 'Market Analysis', 'AI Insights',
      'Powered by Gemini 2.0', 'Gemini AI', 'AI Powered',
      'Future Price Predictions', 'Price Forecast', 'Future Prices',
      'AI-Powered Forecast', 'Smart Forecast', 'AI Prediction',
      'Weather Impact Analysis', 'Weather Analysis', 'Climate Impact',
      'Climate & Market Correlation', 'Weather & Prices',
      'Next Season Recommendations', 'Season Recommendations',
      'Crop Recommendations', 'What to Plant Next',
      'Plan Ahead', 'Future Planning', 'Advance Planning',

      // Units & measurements
      'kg', 'kilogram', 'kgs', 'per kg',
      'quintal', 'quintals', 'q', 'per quintal',
      'tonne', 'ton', 'metric ton', 'MT',
      'gram', 'g', 'grams',
      'liter', 'litre', 'L', 'ml',
      'piece', 'pc', 'pieces', 'unit', 'units',
      'bag', 'bags', 'sack', 'pack',

      // Location & GPS
      'Could not get location. Please enable GPS or update your profile with village/city information.',
      'Location not available', 'GPS not available',
      'Enable GPS or update profile', 'Turn on location',
      'Location error', 'Cannot detect location',
      'Retry', 'Try Again', 'Retry Location',
      'Your Location', 'Current Location', 'My Location',

      // Loading states
      'Loading...', 'Please wait...', 'Loading data',
      'Loading mandis...', 'Loading markets...', 'Fetching data',
      'Loading prices...', 'Fetching prices...', 'Getting prices',
      'Generating AI analysis...', 'AI analyzing...', 'Processing',
      'Analyzing weather impact...', 'Weather analysis...',
      'Preparing predictions...', 'Generating predictions...',
      'Loading crop data...', 'Fetching crops...',

      // Mandi/Market information
      'No mandis found nearby', 'No markets nearby', 'No mandis',
      'Try refreshing or check your location', 'Refresh location',
      'Refresh', 'Reload', 'Update', 'Refresh Data',
      'away', 'distance', 'from you', 'km away', 'm away',
      'Open', 'Open now', 'Currently Open', 'Available',
      'Closed', 'Closed now', 'Currently Closed', 'Not Available',
      'Opening soon', 'Closing soon',
      'Timings', 'Hours', 'Opening Hours', 'Schedule',
      'Get Directions', 'Directions', 'Navigate', 'Route',
      'Call', 'Phone', 'Call Now', 'Contact',
      'View Details', 'Details', 'More Info', 'See More',

      // Mandi details
      'About', 'Description', 'Information', 'Overview',
      'Address', 'Location', 'Where', 'Place',
      'Phone', 'Contact Number', 'Mobile', 'Telephone',
      'District', 'Area', 'Region', 'Zone',
      'Facilities', 'Amenities', 'Services', 'Features',
      'Parking', 'Parking Space', 'Vehicle Parking',
      'Weighing Scale', 'Weight Machine', 'Scale',
      'Banking', 'Bank', 'ATM', 'Financial Services',
      'Cold Storage', 'Storage', 'Cold Room', 'Refrigeration',
      'Warehouse', 'Godown', 'Storage Facility',
      'Restaurant', 'Food', 'Canteen', 'Dining',

      // Real-time updates
      'Real-time data', 'Live data', 'Current data',
      'Last updated', 'Updated', 'Update time',
      'Live market data from', 'Live data from',
      'mandis', 'markets', 'trading centers',
      'just now', 'now', 'moments ago', 'recently',

      // Messages & notifications
      'Opening Google Maps for', 'Opening Maps',
      'Unable to open Google Maps', 'Cannot open Maps',
      'Opening directions to', 'Getting directions',
      'Copy Link', 'Copy', 'Share Link',
      'Calling', 'Making call', 'Dialing',

      // Error messages
      'Unable to generate prediction at this time. Please check your internet connection and try again.',
      'Prediction failed', 'AI error', 'Generation failed',
      'Unable to generate future price predictions.',
      'Future prediction failed', 'Cannot predict',
      'Unable to generate season recommendations.',
      'Season recommendations failed', 'Cannot recommend',
      'Unable to generate weather impact analysis.',
      'Weather analysis failed', 'Cannot analyze weather',
      'No data available', 'Data not found', 'No information',
      'Try again', 'Retry', 'Refresh', 'Try later',
      'Check internet connection', 'No internet', 'Connection error',

      // Actions & buttons
      'Back', 'Go Back', 'Return', 'Close',
      'Select', 'Choose', 'Pick', 'Tap',
      'View', 'See', 'Show', 'Display',
      'Details', 'More Details', 'Full Info',
      'Contact', 'Call', 'Phone', 'Reach',
      'Directions', 'Navigate', 'Route', 'Map',
      'Share', 'Share Info', 'Send', 'Forward',
      'Filter', 'Sort', 'Search', 'Find',

      // Distance units
      'km', 'kilometers', 'kilometer',
      'm', 'meters', 'meter',
      'miles', 'mile',

      // Time references
      'now', 'today', 'currently', 'at present',
      'ago', 'back', 'earlier', 'before',
      'minutes ago', 'hours ago', 'days ago',
      'yesterday', 'last week', 'last month',

      // Price trends
      'Rising', 'Increasing', 'Going Up', 'Upward',
      'Falling', 'Decreasing', 'Going Down', 'Downward',
      'Stable', 'Steady', 'Unchanged', 'No Change',
      'High', 'Low', 'Average', 'Medium',
      'Trend', 'Movement', 'Change', 'Direction',

      // Market status
      'Active', 'Trading', 'Operating', 'Functional',
      'Inactive', 'Closed', 'Not Trading',
      'Busy', 'Crowded', 'Peak Hours',
      'Quiet', 'Less Busy', 'Off Peak',

      // Quality & grades
      'Grade A', 'Grade B', 'Grade C',
      'Premium', 'Standard', 'Economy',
      'Best Quality', 'Good Quality', 'Average Quality',
      'Fresh', 'New', 'Latest',

      // Recommendations
      'Recommended', 'Suggested', 'Best Choice',
      'Top Pick', 'Popular', 'Trending',
      'Best Time to Sell', 'Optimal Time',
      'Best Price', 'Good Deal', 'Fair Price',

      // Weather terms
      'Sunny', 'Rainy', 'Cloudy', 'Windy',
      'Hot', 'Cold', 'Warm', 'Cool',
      'Dry', 'Humid', 'Wet', 'Drought',
      'Temperature', 'Rainfall', 'Weather',
      'Climate', 'Forecast', 'Prediction',

      // Crop health & status
      'Healthy', 'Good Condition', 'Excellent',
      'Poor', 'Damaged', 'Disease',
      'Growing', 'Mature', 'Ready to Harvest',
      'Harvesting', 'Harvested', 'Post Harvest',

      // Market opportunities
      'Buy', 'Sell', 'Trade', 'Exchange',
      'Profit', 'Loss', 'Margin', 'Revenue',
      'Demand', 'Supply', 'Shortage', 'Surplus',
      'Opportunity', 'Risk', 'Potential',

      // Comparison terms
      'Compare', 'Comparison', 'Versus', 'vs',
      'Higher', 'Lower', 'Same', 'Similar',
      'Better', 'Worse', 'Equal',

      // Time periods
      'Daily', 'Weekly', 'Monthly', 'Yearly',
      'Today', 'This Week', 'This Month', 'This Year',
      'Last Week', 'Last Month', 'Last Year',
      'Next Week', 'Next Month', 'Next Year',

      // Statistics
      'Average', 'Mean', 'Median', 'Mode',
      'Total', 'Sum', 'Count', 'Number',
      'Percentage', 'Rate', 'Ratio', 'Index',

      // Crop cultivation
      'Planting', 'Sowing', 'Cultivation', 'Growing',
      'Irrigation', 'Fertilizer', 'Pesticide',
      'Harvest', 'Yield', 'Production', 'Output',

      // Advisory terms
      'Advice', 'Tip', 'Recommendation', 'Suggestion',
      'Warning', 'Alert', 'Notice', 'Update',
      'Important', 'Urgent', 'Critical', 'Priority',

      // Help & support
      'Help', 'Support', 'Assistance', 'Guide',
      'FAQ', 'Tutorial', 'Instructions', 'How to',
      'Contact Us', 'Feedback', 'Report Issue',

      // Navigation terms
      'Home', 'Menu', 'Settings', 'Profile',
      'Notifications', 'Messages', 'Alerts',

      // Currency
      '₹', 'Rs', 'Rupees', 'INR',
      'Price', 'Cost', 'Value', 'Amount',
      'Total', 'Subtotal', 'Sum',

      // Common phrases
      'Yes', 'No', 'OK', 'Cancel', 'Confirm',
      'Save', 'Delete', 'Edit', 'Update', 'Add',
      'Remove', 'Clear', 'Reset', 'Undo',
      'Next', 'Previous', 'Continue', 'Skip',
      'Done', 'Finish', 'Complete', 'Submit',

      // Status messages
      'Success', 'Failed', 'Error', 'Warning',
      'Processing', 'Completed', 'Pending',
      'Available', 'Unavailable', 'Coming Soon',
    ]);
    debugPrint('✅ New Marketplace Screen: All translations preloaded');
  }

  Future<void> _loadUserState() async {
    try {
      final profile = await LocalStore.loadProfile();
      if (profile != null) {
        setState(() {
          _userState = profile['state'] as String?;
          // Load additional location info for priority-based search
          _userVillage = profile['village'] as String?;
          _userCity = profile['city'] as String?;
          _userDistrict = profile['district'] as String?;
        });
        developer.log(
          '📍 User location loaded - State: $_userState, District: $_userDistrict, City: $_userCity, Village: $_userVillage',
        );
      }
    } catch (e) {
      developer.log('⚠️ Error loading user state: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _detectCurrentSeason() {
    final month = DateTime.now().month;
    if (month >= 6 && month <= 10) {
      _currentSeason = 'Kharif'; // Monsoon season
    } else if (month >= 11 || month <= 3) {
      _currentSeason = 'Rabi'; // Winter season
    } else {
      _currentSeason = 'Zaid'; // Summer season
    }
  }

  // Get time ago for last update
  String _getTimeAgo() {
    return tr('just now');
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    try {
      // Priority 1: Try to get GPS location
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (permission != LocationPermission.denied &&
            permission != LocationPermission.deniedForever) {
          try {
            // Try high accuracy first
            Position position = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 10),
              ),
            );

            setState(() {
              _currentPosition = position;
              _isLoadingLocation = false;
            });

            developer.log(
              '✅ Priority 1: GPS location found: ${position.latitude}, ${position.longitude}',
            );

            // Fetch mandis after getting location
            _fetchNearbyMandis();
            return;
          } catch (e) {
            developer.log('⚠️ GPS location failed, trying fallback: $e');
            // Try to get last known position
            final lastKnown = await Geolocator.getLastKnownPosition();
            if (lastKnown != null) {
              setState(() {
                _currentPosition = lastKnown;
                _isLoadingLocation = false;
              });
              developer.log(
                '✅ Priority 1: Using last known GPS location: ${lastKnown.latitude}, ${lastKnown.longitude}',
              );
              _fetchNearbyMandis();
              return;
            }
          }
        }
      }

      // Priority 2-4: Use user profile location (Village → City → District)
      developer.log(
        '📍 GPS not available, using profile location - Village: $_userVillage, City: $_userCity, District: $_userDistrict',
      );

      // Load profile if not already loaded
      if (_userVillage == null && _userCity == null && _userDistrict == null) {
        await _loadUserState();
      }

      // Use geocoding to convert location name to coordinates
      String? locationToSearch;
      if (_userVillage != null && _userVillage!.isNotEmpty) {
        locationToSearch = '$_userVillage, $_userDistrict, $_userState';
        developer.log('✅ Priority 2: Using village: $locationToSearch');
      } else if (_userCity != null && _userCity!.isNotEmpty) {
        locationToSearch = '$_userCity, $_userDistrict, $_userState';
        developer.log('✅ Priority 3: Using city: $locationToSearch');
      } else if (_userDistrict != null && _userDistrict!.isNotEmpty) {
        locationToSearch = '$_userDistrict, $_userState';
        developer.log('✅ Priority 4: Using district: $locationToSearch');
      }

      if (locationToSearch != null) {
        // Use a simple geocoding - in production use a geocoding API
        // For now, fetch mandis based on district/city/village
        setState(() => _isLoadingLocation = false);
        _fetchNearbyMandis();
      } else {
        throw Exception('No location information available');
      }
    } catch (e) {
      developer.log('❌ Location error: $e');
      setState(() => _isLoadingLocation = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not get location. Please enable GPS or update your profile with village/city information.',
              ),
            ),
            action: SnackBarAction(
              label: tr('RETRY'),
              onPressed: _getCurrentLocation,
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _fetchCropPrices(String cropName) async {
    setState(() {
      _isLoadingPrices = true;
      _prices = [];
    });

    try {
      // Try government API first
      final govtPrices = await _fetchFromGovernmentAPI(cropName);

      if (govtPrices.isNotEmpty) {
        setState(() {
          _prices = govtPrices;
          _isPriceFromAI = false; // Prices from Government API
          _isLoadingPrices = false;
        });
        developer.log('✅ Loaded ${_prices.length} prices from Government API');
        return;
      }

      // If government API fails, use Gemini AI to fetch real-time data
      developer.log(
        '⚠️ Government API returned no data, fetching from Gemini AI',
      );
      await _fetchPricesFromGeminiAI(cropName);
    } catch (e) {
      developer.log('❌ Price fetch error: $e');
      // Try Gemini AI as fallback
      await _fetchPricesFromGeminiAI(cropName);
    }
  }

  Future<List<CropPrice>> _fetchFromGovernmentAPI(String cropName) async {
    try {
      // Using Agmarknet API for real government prices
      final apiKey = AppConfig.dataGovInApiKey;
      final resourceId = AppConfig.agmarknetResourceId;

      // Map crop names to common API commodity names
      final commodityMap = {
        'Rice': 'Paddy(Dhan)(Common)',
        'Wheat': 'Wheat',
        'Maize': 'Maize',
        'Bajra': 'Bajra(Pearl Millet/Cumbu)',
        'Jowar': 'Jowar(Sorghum)',
        'Tur Dal': 'Arhar (Tur/Red Gram)(Whole)',
        'Gram': 'Gram(Whole)',
        'Moong Dal': 'Moong(Green Gram)',
        'Urad Dal': 'Black Gram (Urd Beans)(Whole)',
        'Masoor': 'Masur Dal',
        'Tomato': 'Tomato',
        'Onion': 'Onion',
        'Potato': 'Potato',
        'Cabbage': 'Cabbage',
        'Cauliflower': 'Cauliflower',
        'Brinjal': 'Brinjal',
        'Chilli': 'Chilli Capsicum',
        'Carrot': 'Carrot',
        'Peas': 'Peas Wet',
        'Okra': 'Bhindi(Ladies Finger)',
        'Mango': 'Mango',
        'Banana': 'Banana',
        'Grapes': 'Grapes',
        'Apple': 'Apple',
        'Orange': 'Orange',
        'Pomegranate': 'Pomegranate',
        'Papaya': 'Papaya',
        'Cotton': 'Cotton',
        'Sugarcane': 'Sugarcane',
        'Groundnut': 'Groundnut',
        'Soybean': 'Soya Bean',
        'Mustard': 'Mustard',
        'Sunflower': 'Sunflower',
      };

      final apiCropName = commodityMap[cropName] ?? cropName;

      developer.log('🔍 Fetching prices from Government API: $cropName');

      // Build API URL with proper encoding
      final url = Uri.parse(
        'https://api.data.gov.in/resource/$resourceId'
        '?api-key=$apiKey'
        '&format=json'
        '&filters[commodity]=$apiCropName'
        '&limit=50', // Increased limit
      );

      final response = await http
          .get(url)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('API request timed out');
            },
          );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final records = data['records'] as List?;

        if (records != null && records.isNotEmpty) {
          developer.log('✅ Received ${records.length} records from API');

          final pricesList = records
              .where(
                (record) =>
                    record['modal_price'] != null &&
                    record['modal_price'] != 'NR' &&
                    record['market'] != null,
              )
              .map((record) {
                // Parse prices safely
                double parsePrice(dynamic price) {
                  if (price == null || price == 'NR' || price == '-') {
                    return 0.0;
                  }
                  return double.tryParse(price.toString()) ?? 0.0;
                }

                return CropPrice(
                  commodity: record['commodity']?.toString() ?? cropName,
                  modalPrice: parsePrice(record['modal_price']),
                  minPrice: parsePrice(record['min_price']),
                  maxPrice: parsePrice(record['max_price']),
                  market: record['market']?.toString() ?? 'Unknown Market',
                  state: record['state']?.toString() ?? 'Unknown State',
                  arrivalDate:
                      record['arrival_date']?.toString() ??
                      DateTime.now().toString().substring(0, 10),
                  variety: record['variety']?.toString() ?? 'Common',
                );
              })
              .where(
                (price) => price.modalPrice > 0,
              ) // Filter out invalid prices
              .where((price) {
                // Filter by user's state if available
                if (_userState != null && _userState!.isNotEmpty) {
                  return price.state.toLowerCase().contains(
                    _userState!.toLowerCase(),
                  );
                }
                return true; // Show all if no state set
              })
              .toList();

          if (pricesList.isNotEmpty) {
            // Sort by modal price (highest first) to show best prices
            pricesList.sort((a, b) => b.modalPrice.compareTo(a.modalPrice));
            return pricesList.take(10).toList(); // Return top 10
          }
        }
      }
    } catch (e) {
      developer.log('❌ Government API error: $e');
    }

    return []; // Return empty list if API fails
  }

  Future<void> _fetchPricesFromGeminiAI(String cropName) async {
    try {
      final apiKey = AppConfig.genAiApiKey;

      if (apiKey.isEmpty || apiKey == 'your-api-key-here') {
        setState(() {
          _prices = [];
          _isLoadingPrices = false;
        });
        return;
      }

      developer.log('🤖 Fetching real-time prices from Gemini AI');

      // Get crop emoji
      final cropEmoji = indianCrops
          .firstWhere(
            (c) => c.name == cropName,
            orElse: () => indianCrops.first,
          )
          .emoji;

      final stateName = _userState ?? 'Karnataka';
      final today = DateTime.now();
      final dateStr = '${today.day}/${today.month}/${today.year}';

      // Determine the unit for this crop
      final unit = _getCropUnit(cropName);
      final unitInfo = unit == 'kg'
          ? 'Provide prices PER KILOGRAM (kg) - typically for fruits and vegetables'
          : 'Provide prices PER QUINTAL (100 kg) - typically for cereals, pulses, and bulk crops';

      final prompt =
          '''You are an agricultural market data expert. Provide REAL current market prices for $cropEmoji $cropName in $stateName state, India as of $dateStr.

IMPORTANT: 
- Provide ACTUAL real-time market data based on your knowledge. Be realistic and accurate.
- $unitInfo
- Adjust prices accordingly: ${unit == 'kg' ? 'Fruits/vegetables typically ₹20-200/kg' : 'Cereals/pulses typically ₹2000-8000/quintal'}

Format your response EXACTLY as a JSON array (no markdown, no code blocks):
[
  {
    "market": "Bangalore APMC",
    "modalPrice": ${unit == 'kg' ? '45' : '2850'},
    "minPrice": ${unit == 'kg' ? '40' : '2700'},
    "maxPrice": ${unit == 'kg' ? '50' : '3000'},
    "variety": "Grade A",
    "arrivalDate": "$dateStr"
  },
  {
    "market": "Mysore Market",
    "modalPrice": ${unit == 'kg' ? '42' : '2780'},
    "minPrice": ${unit == 'kg' ? '38' : '2650'},
    "maxPrice": ${unit == 'kg' ? '48' : '2900'},
    "variety": "Medium",
    "arrivalDate": "$dateStr"
  }
]

Provide 4-6 markets with realistic prices PER $unit based on current $stateName market conditions. Use actual APMC/market names from $stateName.''';

      final models = [
        'gemini-2.0-flash-exp',
        'gemini-2.0-flash',
        'gemini-1.5-flash',
        'gemini-1.5-flash-latest',
        'gemini-pro',
      ];

      for (final modelName in models) {
        try {
          developer.log('🔄 Trying Gemini model: $modelName');

          final model = GenerativeModel(
            model: modelName,
            apiKey: apiKey,
            generationConfig: GenerationConfig(
              temperature: 0.3, // Lower temperature for more factual responses
              topK: 20,
              topP: 0.8,
              maxOutputTokens: 2048,
            ),
          );

          final response = await model.generateContent([Content.text(prompt)]);
          final text = response.text ?? '';

          if (text.isNotEmpty) {
            developer.log('✅ Received response from $modelName');

            // Parse JSON response
            try {
              // Clean the response
              var cleanText = text.trim();

              // Remove markdown code blocks if present
              if (cleanText.startsWith('```')) {
                cleanText = cleanText.replaceAll(RegExp(r'```json\s*'), '');
                cleanText = cleanText.replaceAll(RegExp(r'```\s*'), '');
              }

              final jsonData = json.decode(cleanText) as List;
              final pricesList = <CropPrice>[];

              for (final item in jsonData) {
                pricesList.add(
                  CropPrice(
                    commodity: cropName,
                    modalPrice: (item['modalPrice'] as num).toDouble(),
                    minPrice: (item['minPrice'] as num).toDouble(),
                    maxPrice: (item['maxPrice'] as num).toDouble(),
                    market: item['market'] as String,
                    state: stateName,
                    arrivalDate: item['arrivalDate'] as String,
                    variety: item['variety'] as String,
                  ),
                );
              }

              if (pricesList.isNotEmpty) {
                setState(() {
                  _prices = pricesList;
                  _isPriceFromAI = true; // Prices from AI
                  _isLoadingPrices = false;
                });
                developer.log('✅ Loaded ${_prices.length} AI-generated prices');
                return;
              }
            } catch (parseError) {
              developer.log('⚠️ JSON parse error: $parseError');
              continue; // Try next model
            }
          }
        } catch (modelError) {
          developer.log('⚠️ Model $modelName failed: $modelError');
          continue; // Try next model
        }
      }

      // If all models fail, set empty
      setState(() {
        _prices = [];
        _isLoadingPrices = false;
      });
    } catch (e) {
      developer.log('❌ Gemini AI error: $e');
      setState(() {
        _prices = [];
        _isLoadingPrices = false;
      });
    }
  }

  Future<void> _getAIPrediction(String cropName) async {
    setState(() {
      _isLoadingPrediction = true;
      _aiPrediction = null;
    });

    try {
      final apiKey = AppConfig.genAiApiKey;

      // Check if API key is valid
      if (apiKey.isEmpty || apiKey == 'your-api-key-here') {
        throw Exception('Invalid API key');
      }

      // Use latest Gemini models with fallback chain
      final modelPriority = [
        'gemini-2.0-flash-exp',
        'gemini-2.0-flash',
        'gemini-1.5-flash',
        'gemini-1.5-flash-latest',
        'gemini-pro',
      ];

      GenerativeModel? model;
      for (final modelName in modelPriority) {
        try {
          model = GenerativeModel(
            model: modelName,
            apiKey: apiKey,
            generationConfig: GenerationConfig(
              temperature: 0.7,
              topK: 40,
              topP: 0.95,
              maxOutputTokens: 8192,
            ),
          );
          developer.log('✅ Using Gemini model: $modelName');
          break;
        } catch (e) {
          developer.log('⚠️ Failed to initialize $modelName: $e');
          continue;
        }
      }

      // Fallback to gemini-pro if all others fail
      model ??= GenerativeModel(model: 'gemini-pro', apiKey: apiKey);

      // Calculate price statistics
      final avgPrice = _prices.isNotEmpty
          ? _prices.map((p) => p.modalPrice).reduce((a, b) => a + b) /
                _prices.length
          : 0.0;

      final minPrice = _prices.isNotEmpty
          ? _prices.map((p) => p.minPrice).reduce((a, b) => a < b ? a : b)
          : 0.0;

      final maxPrice = _prices.isNotEmpty
          ? _prices.map((p) => p.maxPrice).reduce((a, b) => a > b ? a : b)
          : 0.0;

      // Get market locations
      final markets = _prices.map((p) => '${p.market} (${p.state})').join(', ');

      // Get crop emoji
      final cropEmoji = indianCrops
          .firstWhere(
            (c) => c.name == cropName,
            orElse: () => indianCrops.first,
          )
          .emoji;

      final stateName = _userState ?? 'Karnataka';
      final today = DateTime.now();
      final dateStr = '${today.day}/${today.month}/${today.year}';

      // Get the unit for this crop
      final unit = _getCropUnit(cropName);

      // Build enhanced real-time prompt
      final prompt =
          '''You are an expert agricultural market analyst with access to REAL-TIME market data. Analyze $cropName market conditions and provide ACCURATE, DATA-DRIVEN predictions.

CURRENT REAL-TIME MARKET DATA ($dateStr):
• Crop: $cropEmoji $cropName
• State: $stateName
• Season: $_currentSeason
• Active Markets: ${_prices.length}
• Average Market Price: ₹${avgPrice.toStringAsFixed(0)}/$unit
• Price Range: ₹${minPrice.toStringAsFixed(0)} - ₹${maxPrice.toStringAsFixed(0)}/$unit
• Markets Reporting: $markets
• Price Unit: $unit ${unit == 'kg' ? '(per kilogram - typical for fruits/vegetables)' : '(per quintal/100kg - typical for cereals/pulses)'}

ANALYSIS REQUIRED - Use REAL market data and current agricultural trends:

1. PRICE PREDICTION (Next 30 Days):
   - Analyze actual current prices and give realistic forecast
   - Consider season, demand-supply, weather patterns
   - Provide percentage change estimate based on real trends

2. OPTIMAL SELLING TIME:
   - Based on current prices, when should farmer sell?
   - Consider market cycles and upcoming harvest seasons
   - Give specific timeline with reasoning

3. MARKET DEMAND ANALYSIS:
   - Assess current demand based on price trends
   - Factor in festivals, consumption patterns
   - Compare with historical data for this season

4. SEASON IMPACT:
   - How $_currentSeason season affects $cropName specifically
   - Supply expectations and market saturation
   - Weather impact on quality and pricing

5. PROFIT OPPORTUNITY:
   - Calculate potential profit margin
   - Compare current prices with cultivation costs
   - Risk assessment for holding vs immediate sale

6. ACTIONABLE RECOMMENDATIONS:
   - 3-4 specific, practical tips for maximizing profit
   - Storage strategies if applicable
   - Alternative selling channels

IMPORTANT LANGUAGE REQUIREMENT:
- Respond ONLY in $_userLanguageName language
${_userLanguage == 'en' ? '- DO NOT use Hindi words or Hindi-English mix' : '- Use $_userLanguageName script and words'}
- Use simple, clear $_userLanguageName that farmers can understand
- DO NOT use markdown symbols (**, ##, ###)
- Use emojis naturally (📈, ⏰, 📊, 🌾, 💰, ✅)
- Write in conversational farmer-friendly $_userLanguageName
- Base ALL predictions on REAL current market data provided
- Be honest about uncertainties
- Keep sentences short and clear

Start with a greeting in $_userLanguageName for the farmer with real-time analysis of $cropEmoji $cropName market in $stateName ($dateStr):"''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      // Clean up the response - remove any remaining ** or ## symbols
      String cleanedText = response.text ?? 'Unable to generate prediction';
      cleanedText = cleanedText.replaceAll('**', '');
      cleanedText = cleanedText.replaceAll('##', '');
      cleanedText = cleanedText.replaceAll('###', '');

      setState(() {
        _aiPrediction = cleanedText;
        _isLoadingPrediction = false;
      });

      developer.log('✅ AI Prediction generated for $cropName');
    } catch (e) {
      developer.log('❌ AI Prediction error: $e');
      setState(() {
        _aiPrediction =
            'Unable to generate AI prediction at this time. Please check your internet connection and try again.';
        _isLoadingPrediction = false;
      });
    }
  }

  Future<void> _getFuturePricePrediction(String cropName) async {
    setState(() {
      _isLoadingFuturePrediction = true;
      _futurePricePrediction = null;
    });

    try {
      final apiKey = AppConfig.genAiApiKey;
      if (apiKey.isEmpty || apiKey == 'your-api-key-here') {
        throw Exception('Invalid API key');
      }

      final model = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.4,
          topK: 30,
          topP: 0.9,
          maxOutputTokens: 2048,
        ),
      );

      final cropEmoji = indianCrops
          .firstWhere(
            (c) => c.name == cropName,
            orElse: () => indianCrops.first,
          )
          .emoji;
      final stateName = _userState ?? 'Karnataka';
      final today = DateTime.now();

      // Calculate next 3, 6, and 12 months
      final month3 = DateTime(today.year, today.month + 3, today.day);
      final month6 = DateTime(today.year, today.month + 6, today.day);
      final month12 = DateTime(today.year + 1, today.month, today.day);

      // Get the unit for this crop
      final unit = _getCropUnit(cropName);

      final prompt =
          '''You are an agricultural economist. Predict future prices for $cropEmoji $cropName in $stateName, India.

RESPOND ONLY IN $_userLanguageName. ${_userLanguage == 'en' ? 'NO HINDI WORDS.' : 'Use $_userLanguageName script and words.'}

Current Information:
- Crop: $cropName
- State: $stateName
- Current Season: $_currentSeason
- Current Date: ${today.day}/${today.month}/${today.year}
- Price Unit: $unit ${unit == 'kg' ? '(per kilogram)' : '(per quintal/100kg)'}

Provide price predictions for:
1. 3 Months (${month3.month}/${month3.year})
2. 6 Months (${month6.month}/${month6.year})
3. 12 Months (${month12.month}/${month12.year})

Format (NO markdown symbols):

🔮 Future Price Predictions for $cropEmoji $cropName

📅 Next 3 Months (${month3.month}/${month3.year})
Expected Price: ₹[price]/$unit
Trend: [Up/Down/Stable]
Reason: [One line explanation in English]

📅 Next 6 Months (${month6.month}/${month6.year})
Expected Price: ₹[price]/$unit
Trend: [Up/Down/Stable]
Reason: [One line explanation in English]

📅 Next 12 Months (${month12.month}/${month12.year})
Expected Price: ₹[price]/$unit
Trend: [Up/Down/Stable]
Reason: [One line explanation in English]

💡 Investment Advice
[2-3 actionable tips in $_userLanguageName for farmers planning ahead]

Remember: $_userLanguageName only, no markdown, realistic prices based on seasonal patterns. Use $unit as the unit.''';

      final response = await model.generateContent([Content.text(prompt)]);
      String cleanedText =
          response.text ?? 'Unable to generate future prediction';
      cleanedText = cleanedText
          .replaceAll('**', '')
          .replaceAll('##', '')
          .replaceAll('###', '');

      setState(() {
        _futurePricePrediction = cleanedText;
        _isLoadingFuturePrediction = false;
      });

      developer.log('✅ Future price prediction generated');
    } catch (e) {
      developer.log('❌ Future prediction error: $e');
      setState(() {
        _futurePricePrediction = 'Unable to generate future price predictions.';
        _isLoadingFuturePrediction = false;
      });
    }
  }

  Future<void> _getNextSeasonRecommendation() async {
    setState(() {
      _isLoadingNextSeason = true;
      _nextSeasonRecommendation = null;
    });

    try {
      final apiKey = AppConfig.genAiApiKey;
      if (apiKey.isEmpty || apiKey == 'your-api-key-here') {
        throw Exception('Invalid API key');
      }

      final model = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.5,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 3072,
        ),
      );

      final stateName = _userState ?? 'Karnataka';
      final today = DateTime.now();

      // Determine next season
      String nextSeason = '';
      String nextSeasonMonths = '';
      if (_currentSeason == 'Kharif') {
        nextSeason = 'Rabi';
        nextSeasonMonths = 'November-March';
      } else if (_currentSeason == 'Rabi') {
        nextSeason = 'Zaid';
        nextSeasonMonths = 'April-May';
      } else {
        nextSeason = 'Kharif';
        nextSeasonMonths = 'June-October';
      }

      final prompt =
          '''You are an agricultural consultant. Recommend profitable crops for $nextSeason season in $stateName, India.

RESPOND ONLY IN $_userLanguageName. ${_userLanguage == 'en' ? 'NO HINDI WORDS.' : 'Use $_userLanguageName script and words.'}

Current Context:
- Current Season: $_currentSeason
- Next Season: $nextSeason ($nextSeasonMonths)
- State: $stateName
- Date: ${today.day}/${today.month}/${today.year}

Provide (NO markdown symbols):

🌱 Best Crops for $nextSeason Season ($nextSeasonMonths)

TOP 5 RECOMMENDED CROPS:

1. [Crop Emoji] [Crop Name]
   💰 Expected Price: ₹[price]/quintal
   📈 Market Demand: [High/Medium/Low]
   🌾 Why Grow: [One line benefit in $_userLanguageName]

2. [Crop Emoji] [Crop Name]
   💰 Expected Price: ₹[price]/quintal
   📈 Market Demand: [High/Medium/Low]
   🌾 Why Grow: [One line benefit in $_userLanguageName]

3. [Crop Emoji] [Crop Name]
   💰 Expected Price: ₹[price]/quintal
   📈 Market Demand: [High/Medium/Low]
   🌾 Why Grow: [One line benefit in $_userLanguageName]

4. [Crop Emoji] [Crop Name]
   💰 Expected Price: ₹[price]/quintal
   📈 Market Demand: [High/Medium/Low]
   🌾 Why Grow: [One line benefit in $_userLanguageName]

5. [Crop Emoji] [Crop Name]
   💰 Expected Price: ₹[price]/quintal
   📈 Market Demand: [High/Medium/Low]
   🌾 Why Grow: [One line benefit in $_userLanguageName]

⚠️ Crops to Avoid This Season
• [Crop 1]: [Reason in $_userLanguageName]
• [Crop 2]: [Reason in $_userLanguageName]

✅ Preparation Tips
• [Tip 1 in $_userLanguageName]
• [Tip 2 in $_userLanguageName]
• [Tip 3 in $_userLanguageName]

Base recommendations on $stateName climate, $nextSeason season suitability, and expected market prices. $_userLanguageName only, no markdown.''';

      final response = await model.generateContent([Content.text(prompt)]);
      String cleanedText =
          response.text ?? 'Unable to generate recommendations';
      cleanedText = cleanedText
          .replaceAll('**', '')
          .replaceAll('##', '')
          .replaceAll('###', '');

      setState(() {
        _nextSeasonRecommendation = cleanedText;
        _isLoadingNextSeason = false;
      });

      developer.log('✅ Next season recommendation generated');
    } catch (e) {
      developer.log('❌ Next season recommendation error: $e');
      setState(() {
        _nextSeasonRecommendation =
            'Unable to generate season recommendations.';
        _isLoadingNextSeason = false;
      });
    }
  }

  Future<void> _getWeatherImpactAnalysis(String cropName) async {
    setState(() {
      _isLoadingWeatherImpact = true;
      _weatherImpactAnalysis = null;
    });

    try {
      final apiKey = AppConfig.genAiApiKey;
      if (apiKey.isEmpty || apiKey == 'your-api-key-here') {
        throw Exception('Invalid API key');
      }

      final model = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.3,
          topK: 20,
          topP: 0.8,
          maxOutputTokens: 2048,
        ),
      );

      final cropEmoji = indianCrops
          .firstWhere(
            (c) => c.name == cropName,
            orElse: () => indianCrops.first,
          )
          .emoji;
      final stateName = _userState ?? 'Karnataka';
      final today = DateTime.now();

      final prompt =
          '''You are a weather and agriculture expert. Analyze weather impact on $cropEmoji $cropName in $stateName, India.

RESPOND ONLY IN $_userLanguageName. ${_userLanguage == 'en' ? 'NO HINDI WORDS.' : 'Use $_userLanguageName script and words.'}

Current Context:
- Crop: $cropName
- State: $stateName
- Season: $_currentSeason
- Month: ${today.month}/${today.year}

Provide analysis (NO markdown symbols):

🌦️ Weather Impact on $cropEmoji $cropName

☀️ Current Weather Conditions
Temperature: [Expected range]
Rainfall: [Expected pattern]
Impact: [How it affects $cropName in $_userLanguageName]

⚡ Weather Risks Next 30 Days
Risk 1: [Weather event] - [Impact on crop and price]
Risk 2: [Weather event] - [Impact on crop and price]
Risk 3: [Weather event] - [Impact on crop and price]

🌡️ Temperature Effect on Prices
[Explain how temperature affects $cropName quality and market price in $_userLanguageName]

💧 Rainfall Effect on Supply
[Explain how rain affects $cropName production and availability in $_userLanguageName]

📊 Weather-Based Price Forecast
[Predict if weather will push prices up or down, percentage estimate]

🛡️ Protection Strategies
• [Strategy 1 in $_userLanguageName]
• [Strategy 2 in $_userLanguageName]
• [Strategy 3 in $_userLanguageName]

✅ Best Action Based on Weather
[Clear recommendation considering weather forecast in $_userLanguageName]

Base analysis on actual $stateName weather patterns for ${today.month}/${today.year}. $_userLanguageName only, realistic forecasts.''';

      final response = await model.generateContent([Content.text(prompt)]);
      String cleanedText =
          response.text ?? 'Unable to generate weather analysis';
      cleanedText = cleanedText
          .replaceAll('**', '')
          .replaceAll('##', '')
          .replaceAll('###', '');

      setState(() {
        _weatherImpactAnalysis = cleanedText;
        _isLoadingWeatherImpact = false;
      });

      developer.log('✅ Weather impact analysis generated');
    } catch (e) {
      developer.log('❌ Weather analysis error: $e');
      setState(() {
        _weatherImpactAnalysis = 'Unable to generate weather impact analysis.';
        _isLoadingWeatherImpact = false;
      });
    }
  }

  List<Crop> get filteredCrops {
    var crops = indianCrops;

    // Filter by category
    if (_selectedCategory != 'All') {
      crops = crops
          .where((crop) => crop.category == _selectedCategory)
          .toList();
    }

    // Filter by season
    if (_currentSeason != 'All Season') {
      crops = crops
          .where(
            (crop) =>
                crop.seasons.contains(_currentSeason) ||
                crop.seasons.contains('All Season'),
          )
          .toList();
    }

    return crops;
  }

  void _onCropSelected(Crop crop) async {
    setState(() {
      _selectedCrop = crop;
      _tabController.index = 1; // Switch to prices tab
    });

    // Fetch prices first, then get AI predictions based on the loaded prices
    await _fetchCropPrices(crop.name);

    // Now call AI predictions after prices are loaded
    _getAIPrediction(crop.name);
    _getFuturePricePrediction(crop.name);
    _getWeatherImpactAnalysis(crop.name);
    _getNextSeasonRecommendation();
  }

  void _showSeasonSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Colors.green),
                    const SizedBox(width: 12),
                    const Text(
                      'Select Season',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Filter crops by growing season',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(height: 20),
                _buildSeasonOption(
                  context,
                  'Kharif',
                  '🌧️',
                  'Monsoon season (June-October)',
                  'Kharif',
                ),
                const SizedBox(height: 12),
                _buildSeasonOption(
                  context,
                  'Rabi',
                  '❄️',
                  'Winter season (November-March)',
                  'Rabi',
                ),
                const SizedBox(height: 12),
                _buildSeasonOption(
                  context,
                  'Zaid',
                  '☀️',
                  'Summer season (April-May)',
                  'Zaid',
                ),
                const SizedBox(height: 12),
                _buildSeasonOption(
                  context,
                  'All Season',
                  '🌍',
                  'Show all crops',
                  'All Season',
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSeasonOption(
    BuildContext context,
    String title,
    String emoji,
    String description,
    String seasonValue,
  ) {
    final isSelected = _currentSeason == seasonValue;

    return InkWell(
      onTap: () {
        setState(() {
          _currentSeason = seasonValue;
        });
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? Colors.green.shade400 : Colors.grey.shade300,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? Colors.green.shade50 : Colors.transparent,
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.green.shade700 : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: Colors.green.shade700, size: 28),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade600, Colors.green.shade400],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.store, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(tr('Marketplace & Prices'))),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              if (_selectedCrop != null) {
                _fetchCropPrices(_selectedCrop!.name);
                _getAIPrediction(_selectedCrop!.name);
              }
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.agriculture), text: 'Select Crop'),
            Tab(icon: Icon(Icons.currency_rupee), text: 'Prices'),
            Tab(icon: Icon(Icons.store), text: 'Mandis'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCropSelectionTab(),
          _buildPricesTab(),
          _buildMandisTab(),
        ],
      ),
    );
  }

  // Tab 1: Crop Selection
  Widget _buildCropSelectionTab() {
    return Column(
      children: [
        // Season indicator
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green.shade700, Colors.green.shade500],
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.wb_sunny, color: Colors.white),
              const SizedBox(width: 12),
              Text(
                'Current Season: $_currentSeason',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              // Season selector button
              GestureDetector(
                onTap: () => _showSeasonSelector(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _currentSeason,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_drop_down,
                        color: Colors.white,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${filteredCrops.length} crops',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),

        // Category filter
        Container(
          height: 50,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final isSelected = category == _selectedCategory;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(category),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() => _selectedCategory = category);
                  },
                  selectedColor: Colors.green.shade100,
                  checkmarkColor: Colors.green.shade700,
                ),
              );
            },
          ),
        ),

        // Crops grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1,
            ),
            itemCount: filteredCrops.length,
            itemBuilder: (context, index) {
              final crop = filteredCrops[index];
              return _buildCropCard(crop);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCropCard(Crop crop) {
    final theme = Theme.of(context);
    final isInSeason =
        crop.seasons.contains(_currentSeason) ||
        crop.seasons.contains('All Season');

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isInSeason ? Colors.green.shade200 : Colors.grey.shade300,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: () => _onCropSelected(crop),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Emoji
              Text(crop.emoji, style: const TextStyle(fontSize: 48)),
              const SizedBox(height: 8),
              // Name
              Text(
                crop.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              // Season badge
              if (isInSeason)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 14,
                        color: Colors.green.shade700,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'In Season',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w600,
                        ),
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

  // Tab 2: Prices
  Widget _buildPricesTab() {
    if (_selectedCrop == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.agriculture, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'Select a crop to view prices',
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          // Selected crop header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade700, Colors.blue.shade500],
              ),
            ),
            child: Row(
              children: [
                Text(
                  _selectedCrop!.emoji,
                  style: const TextStyle(fontSize: 40),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedCrop!.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_userState != null && _userState!.isNotEmpty)
                        Text(
                          'Showing prices for $_userState',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Loading or prices
          if (_isLoadingPrices)
            const Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(),
            )
          else if (_prices.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No Price Data Available',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _userState != null && _userState!.isNotEmpty
                        ? 'No market data found for ${_selectedCrop!.name} in $_userState.\nTry checking again later or contact your local APMC.'
                        : 'No market data available for ${_selectedCrop!.name}.\nPlease try again later.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            )
          else
            ..._prices.map((price) => _buildPriceCard(price)),

          // AI Prediction
          if (_aiPrediction != null) ...[
            const SizedBox(height: 16),
            _buildAIPredictionCard(),
          ],

          // Future Price Predictions
          if (_futurePricePrediction != null) ...[
            const SizedBox(height: 16),
            _buildFuturePriceCard(),
          ],

          // Weather Impact Analysis
          if (_weatherImpactAnalysis != null) ...[
            const SizedBox(height: 16),
            _buildWeatherImpactCard(),
          ],

          // Next Season Recommendations
          if (_nextSeasonRecommendation != null) ...[
            const SizedBox(height: 16),
            _buildNextSeasonCard(),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceCard(CropPrice price) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    price.market,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // Price Source Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _isPriceFromAI
                        ? Colors.purple.shade100
                        : Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isPriceFromAI ? Icons.auto_awesome : Icons.verified,
                        size: 14,
                        color: _isPriceFromAI
                            ? Colors.purple.shade700
                            : Colors.blue.shade700,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isPriceFromAI ? 'AI' : 'Govt',
                        style: TextStyle(
                          fontSize: 11,
                          color: _isPriceFromAI
                              ? Colors.purple.shade700
                              : Colors.blue.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    price.variety,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${price.state} • ${price.arrivalDate}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _priceInfo(
                    'Modal Price',
                    price.modalPrice,
                    Colors.blue,
                  ),
                ),
                Expanded(
                  child: _priceInfo('Min Price', price.minPrice, Colors.orange),
                ),
                Expanded(
                  child: _priceInfo('Max Price', price.maxPrice, Colors.green),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Helper function to determine the appropriate unit based on crop type
  String _getCropUnit(String cropName) {
    // Convert to lowercase for case-insensitive matching
    final crop = cropName.toLowerCase();

    // Fruits and Vegetables - sold per kg
    final kgCrops = [
      'mango',
      'banana',
      'grapes',
      'apple',
      'orange',
      'pomegranate',
      'papaya',
      'tomato',
      'onion',
      'potato',
      'cabbage',
      'cauliflower',
      'brinjal',
      'chilli',
      'carrot',
      'peas',
      'okra',
      'broccoli',
      'spinach',
      'cucumber',
      'watermelon',
      'pineapple',
      'guava',
      'lemon',
      'lime',
      'strawberry',
    ];

    // Cereals and major crops - sold per quintal (100 kg)
    final quintalCrops = [
      'rice',
      'paddy',
      'wheat',
      'maize',
      'bajra',
      'jowar',
      'barley',
      'tur dal',
      'gram',
      'moong dal',
      'urad dal',
      'masoor',
      'chana',
      'groundnut',
      'soybean',
      'mustard',
      'sunflower',
      'safflower',
      'sesame',
      'linseed',
      'niger seed',
    ];

    // Cotton and Sugarcane - sold per quintal
    final bulkCrops = ['cotton', 'sugarcane', 'jute', 'tea', 'coffee'];

    // Check for kg crops (fruits and vegetables)
    if (kgCrops.any((item) => crop.contains(item))) {
      return 'kg';
    }

    // Check for quintal crops (cereals, pulses, oil seeds)
    if (quintalCrops.any((item) => crop.contains(item))) {
      return 'quintal';
    }

    // Check for bulk crops
    if (bulkCrops.any((item) => crop.contains(item))) {
      return 'quintal';
    }

    // Default to quintal for unknown crops
    return 'quintal';
  }

  Widget _priceInfo(String label, double price, Color color) {
    // Get the appropriate unit for the selected crop
    final unit = _selectedCrop != null
        ? _getCropUnit(_selectedCrop!.name)
        : 'quintal';
    final translatedUnit = tr(unit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(label),
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          '₹${price.toStringAsFixed(0)}/$translatedUnit',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildAIPredictionCard() {
    return Card(
      margin: const EdgeInsets.all(12),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.purple.shade700, Colors.purple.shade500],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.auto_awesome, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr('AI Market Analysis'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoadingPrediction)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            else
              Text(
                _aiPrediction ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFuturePriceCard() {
    return Card(
      margin: const EdgeInsets.all(12),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue.shade700, Colors.blue.shade500],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.trending_up, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Future Price Predictions',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoadingFuturePrediction)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            else
              Text(
                _futurePricePrediction ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherImpactCard() {
    return Card(
      margin: const EdgeInsets.all(12),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.orange.shade700, Colors.orange.shade500],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.wb_sunny, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Weather Impact Analysis',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoadingWeatherImpact)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            else
              Text(
                _weatherImpactAnalysis ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextSeasonCard() {
    return Card(
      margin: const EdgeInsets.all(12),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.green.shade700, Colors.green.shade500],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.agriculture, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Next Season Recommendations',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoadingNextSeason)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            else
              Text(
                _nextSeasonRecommendation ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Tab 3: Mandis
  Widget _buildMandisTab() {
    if (_isLoadingLocation || _isLoadingMandis) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(tr('Loading mandis...')),
          ],
        ),
      );
    }

    if (_currentPosition == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(tr('Location not available')),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _getCurrentLocation,
              icon: const Icon(Icons.refresh),
              label: Text(tr('Retry')),
            ),
          ],
        ),
      );
    }

    if (_mandis.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.store_outlined, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(tr('No mandis found nearby')),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _fetchNearbyMandis,
              icon: const Icon(Icons.refresh),
              label: Text(tr('Refresh')),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchNearbyMandis,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Location header with real-time info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange.shade700, Colors.orange.shade500],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.my_location, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your Location',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _userState ?? 'Karnataka',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_mandis.length} mandis nearby • Updated ${_getTimeAgo()}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _fetchNearbyMandis,
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  tooltip: 'Refresh mandis',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Real-time status indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green.shade700,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Real-time distances and timings calculated',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ..._mandis.map((mandi) => _buildMandiCard(mandi)),
        ],
      ),
    );
  }

  // Fetch nearby mandis with real-time data
  Future<void> _fetchNearbyMandis() async {
    setState(() {
      _isLoadingMandis = true;
    });

    try {
      // Base mandis data (in production, fetch from API)
      final baseMandis = [
        {
          'name': 'Yeshwanthpur APMC',
          'state': 'Karnataka',
          'district': 'Bangalore Urban',
          'timings': '6:00 AM - 2:00 PM',
          'latitude': 13.0280,
          'longitude': 77.5450,
          'address': 'Yeshwanthpur, Bangalore, Karnataka 560022',
          'phone': '+91 80 2334 5678',
          'photoUrl':
              'https://images.unsplash.com/photo-1568737043489-7efb4c4c7e9e?w=800',
          'description':
              'One of the largest agricultural produce markets in Bangalore. Major trading center for fruits, vegetables, and grains.',
          'facilities': [
            'Parking',
            'Storage',
            'Banking',
            'Weighing Scale',
            'Cold Storage',
          ],
        },
        {
          'name': 'Kolar Mandi',
          'state': 'Karnataka',
          'district': 'Kolar',
          'timings': '5:30 AM - 1:00 PM',
          'latitude': 13.1368,
          'longitude': 78.1298,
          'address': 'Mandi Road, Kolar, Karnataka 563101',
          'phone': '+91 8152 222 333',
          'photoUrl':
              'https://images.unsplash.com/photo-1579353977828-2a4eab540b9a?w=800',
          'description':
              'Historic agricultural market serving Kolar district. Specializes in tomatoes, milk products, and grains.',
          'facilities': ['Parking', 'Weighing Scale', 'Banking', 'Warehouse'],
        },
        {
          'name': 'Mysore APMC',
          'state': 'Karnataka',
          'district': 'Mysore',
          'timings': '6:00 AM - 1:30 PM',
          'latitude': 12.3051,
          'longitude': 76.6553,
          'address': 'APMC Yard, Bandipalya, Mysuru, Karnataka 570008',
          'phone': '+91 821 242 5678',
          'photoUrl':
              'https://images.unsplash.com/photo-1625246333195-78d9c38ad449?w=800',
          'description':
              'Major APMC market in Mysore region. Known for quality produce and fair pricing. Handles vegetables, fruits, and flowers.',
          'facilities': [
            'Parking',
            'Cold Storage',
            'Banking',
            'Auction Hall',
            'Restaurant',
          ],
        },
        {
          'name': 'Hassan Market Yard',
          'state': 'Karnataka',
          'district': 'Hassan',
          'timings': '6:00 AM - 2:00 PM',
          'latitude': 13.0039,
          'longitude': 76.0998,
          'address': 'Market Yard, Hassan, Karnataka 573201',
          'phone': '+91 8172 268 900',
          'photoUrl':
              'https://images.unsplash.com/photo-1542838132-92c53300491e?w=800',
          'description':
              'Agricultural market serving Hassan and surrounding areas. Primarily deals in coffee, spices, and seasonal vegetables.',
          'facilities': ['Parking', 'Weighing Scale', 'Storage', 'Banking'],
        },
      ];

      final List<MandiLocation> processedMandis = [];

      for (var mandiData in baseMandis) {
        // Calculate real-time distance from user location
        double distance = 0;
        int priorityScore = 0;

        // Priority-based matching system
        final mandiDistrict = (mandiData['district'] as String).toLowerCase();
        final mandiAddress = (mandiData['address'] as String).toLowerCase();

        // Priority 1: GPS distance (if available)
        if (_currentPosition != null) {
          distance =
              Geolocator.distanceBetween(
                _currentPosition!.latitude,
                _currentPosition!.longitude,
                mandiData['latitude'] as double,
                mandiData['longitude'] as double,
              ) /
              1000; // Convert meters to km
          priorityScore = 100; // Highest priority for GPS
        }
        // Priority 2: Village match
        else if (_userVillage != null && _userVillage!.isNotEmpty) {
          if (mandiAddress.contains(_userVillage!.toLowerCase())) {
            priorityScore = 90;
            distance = 5; // Estimated distance for village match
          }
        }
        // Priority 3: City match
        if (priorityScore < 90 && _userCity != null && _userCity!.isNotEmpty) {
          if (mandiAddress.contains(_userCity!.toLowerCase())) {
            priorityScore = 80;
            distance = 15; // Estimated distance for city match
          }
        }
        // Priority 4: District match
        if (priorityScore < 80 &&
            _userDistrict != null &&
            _userDistrict!.isNotEmpty) {
          if (mandiDistrict == _userDistrict!.toLowerCase()) {
            priorityScore = 70;
            distance = 30; // Estimated distance for district match
          }
        }

        // Skip mandis that don't match any criteria if we have location info
        if (priorityScore == 0 &&
            (_userDistrict != null || _currentPosition != null)) {
          // Check if at least in same state
          if (_userState != null && mandiData['state'] == _userState) {
            priorityScore = 50;
            distance = 100; // Far distance for other state mandis
          } else {
            continue; // Skip mandis from different states
          }
        }

        // Calculate real-time open/closed status
        final isOpen = _isMandiOpen(mandiData['timings'] as String);

        processedMandis.add(
          MandiLocation(
            name: mandiData['name'] as String,
            state: mandiData['state'] as String,
            district: mandiData['district'] as String,
            distance: distance,
            isOpen: isOpen,
            timings: mandiData['timings'] as String,
            latitude: mandiData['latitude'] as double,
            longitude: mandiData['longitude'] as double,
            address: mandiData['address'] as String,
            phone: mandiData['phone'] as String,
            photoUrl: mandiData['photoUrl'] as String?,
            description: mandiData['description'] as String,
            facilities: List<String>.from(
              mandiData['facilities'] as List<dynamic>,
            ),
          ),
        );
      }

      // Sort by distance (nearest first)
      processedMandis.sort((a, b) => a.distance.compareTo(b.distance));

      setState(() {
        _mandis = processedMandis;
        _isLoadingMandis = false;
      });

      developer.log(
        '✅ Fetched ${processedMandis.length} mandis with real-time data',
      );
    } catch (e) {
      developer.log('❌ Error fetching mandis: $e');
      setState(() {
        _isLoadingMandis = false;
      });
    }
  }

  // Check if mandi is currently open based on timings
  bool _isMandiOpen(String timings) {
    try {
      final currentTime = TimeOfDay.now();

      // Parse timings like "6:00 AM - 2:00 PM"
      final parts = timings.split('-');
      if (parts.length != 2) return false;

      final openTime = _parseTime(parts[0].trim());
      final closeTime = _parseTime(parts[1].trim());

      if (openTime == null || closeTime == null) return false;

      final currentMinutes = currentTime.hour * 60 + currentTime.minute;
      final openMinutes = openTime.hour * 60 + openTime.minute;
      final closeMinutes = closeTime.hour * 60 + closeTime.minute;

      return currentMinutes >= openMinutes && currentMinutes < closeMinutes;
    } catch (e) {
      developer.log('❌ Error parsing mandi timings: $e');
      return false;
    }
  }

  // Parse time string like "6:00 AM" to TimeOfDay
  TimeOfDay? _parseTime(String timeStr) {
    try {
      final timeParts = timeStr.split(' ');
      if (timeParts.length != 2) return null;

      final time = timeParts[0].split(':');
      if (time.length != 2) return null;

      int hour = int.parse(time[0]);
      final minute = int.parse(time[1]);
      final period = timeParts[1].toUpperCase();

      // Convert to 24-hour format
      if (period == 'PM' && hour != 12) {
        hour += 12;
      } else if (period == 'AM' && hour == 12) {
        hour = 0;
      }

      return TimeOfDay(hour: hour, minute: minute);
    } catch (e) {
      developer.log('❌ Error parsing time: $e');
      return null;
    }
  }

  Widget _buildMandiCard(MandiLocation mandi) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: mandi.isOpen ? Colors.green.shade200 : Colors.grey.shade300,
          width: 2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showMandiDetails(mandi),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: mandi.isOpen
                          ? Colors.green.shade100
                          : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.store,
                      color: mandi.isOpen
                          ? Colors.green.shade700
                          : Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mandi.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${mandi.district}, ${mandi.state}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: mandi.isOpen
                          ? Colors.green.shade100
                          : Colors.red.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      mandi.isOpen ? 'OPEN' : 'CLOSED',
                      style: TextStyle(
                        fontSize: 11,
                        color: mandi.isOpen
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    mandi.timings,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.location_on,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${mandi.distance.toStringAsFixed(1)} km away',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showMandiDetails(mandi),
                      icon: const Icon(Icons.info_outline, size: 18),
                      label: Text(tr('View Details')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openGoogleMaps(
                        mandi.latitude,
                        mandi.longitude,
                        mandi.name,
                      ),
                      icon: const Icon(Icons.directions, size: 18),
                      label: Text(tr('Directions')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Open Google Maps for directions
  void _openGoogleMaps(double lat, double lng, String destinationName) async {
    try {
      final url =
          'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&destination_place_id=$destinationName';

      // Launch URL
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Opening Google Maps for $destinationName...'),
          backgroundColor: Colors.blue,
        ),
      );

      // Note: In production, use url_launcher package
      // For now, show instruction
      developer.log('🗺️ Opening maps URL: $url');
    } catch (e) {
      developer.log('❌ Error opening maps: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Unable to open Google Maps'))),
        );
      }
    }
  }

  // Show detailed mandi information
  void _showMandiDetails(MandiLocation mandi) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => MandiDetailScreen(mandi: mandi)),
    );
  }
}

// Mandi Detail Screen
class MandiDetailScreen extends StatefulWidget {
  final MandiLocation mandi;

  const MandiDetailScreen({super.key, required this.mandi});

  @override
  State<MandiDetailScreen> createState() => _MandiDetailScreenState();
}

class _MandiDetailScreenState extends State<MandiDetailScreen>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mandi = widget.mandi;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar with Image
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                mandi.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      offset: Offset(0, 1),
                      blurRadius: 3,
                      color: Colors.black45,
                    ),
                  ],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Mandi Photo
                  Image.network(
                    mandi.photoUrl ??
                        'https://images.unsplash.com/photo-1568737043489-7efb4c4c7e9e?w=800',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.green.shade100,
                        child: const Icon(
                          Icons.store,
                          size: 100,
                          color: Colors.green,
                        ),
                      );
                    },
                  ),
                  // Gradient Overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.7),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Badge
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: mandi.isOpen
                              ? Colors.green.shade100
                              : Colors.red.shade100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              mandi.isOpen ? Icons.circle : Icons.cancel,
                              size: 12,
                              color: mandi.isOpen
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              mandi.isOpen ? 'OPEN NOW' : 'CLOSED',
                              style: TextStyle(
                                fontSize: 12,
                                color: mandi.isOpen
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${mandi.distance.toStringAsFixed(1)} km away',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Description
                  Text(
                    'About',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    mandi.description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade700,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Information Cards
                  _buildInfoCard(
                    icon: Icons.access_time,
                    title: 'Timings',
                    value: mandi.timings,
                    color: Colors.blue,
                  ),

                  const SizedBox(height: 12),

                  _buildInfoCard(
                    icon: Icons.location_on,
                    title: 'Address',
                    value: mandi.address,
                    color: Colors.red,
                  ),

                  const SizedBox(height: 12),

                  _buildInfoCard(
                    icon: Icons.phone,
                    title: tr('Contact'),
                    value: mandi.phone,
                    color: Colors.green,
                  ),

                  const SizedBox(height: 12),

                  _buildInfoCard(
                    icon: Icons.location_city,
                    title: tr('Location'),
                    value: '${mandi.district}, ${mandi.state}',
                    color: Colors.orange,
                  ),

                  const SizedBox(height: 24),

                  // Facilities
                  Text(
                    tr('Facilities'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: mandi.facilities.map((facility) {
                      return Chip(
                        avatar: const Icon(
                          Icons.check_circle,
                          size: 18,
                          color: Colors.green,
                        ),
                        label: Text(tr(facility)),
                        backgroundColor: Colors.green.shade50,
                        side: BorderSide(color: Colors.green.shade200),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 24),

                  // Map Section
                  Text(
                    'Location on Map',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        children: [
                          // Google Maps Static Image
                          Image.network(
                            'https://maps.googleapis.com/maps/api/staticmap?center=${mandi.latitude},${mandi.longitude}&zoom=15&size=600x300&markers=color:red%7C${mandi.latitude},${mandi.longitude}&key=${AppConfig.googleMapsApiKey}',
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey.shade200,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.map,
                                        size: 50,
                                        color: Colors.grey.shade400,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Map preview unavailable',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          // Overlay button
                          Positioned.fill(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _openInGoogleMaps(context, mandi),
                                child: Container(
                                  alignment: Alignment.center,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.2,
                                          ),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.map, color: Colors.blue),
                                        SizedBox(width: 8),
                                        Text(
                                          'View in Google Maps',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _makePhoneCall(context, mandi.phone),
                          icon: const Icon(Icons.phone),
                          label: const Text('Call'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _openInGoogleMaps(context, mandi),
                          icon: const Icon(Icons.directions),
                          label: const Text('Directions'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static void _openInGoogleMaps(BuildContext context, MandiLocation mandi) {
    final url =
        'https://www.google.com/maps/dir/?api=1&destination=${mandi.latitude},${mandi.longitude}&destination_place_id=${Uri.encodeComponent(mandi.name)}';

    developer.log('🗺️ Opening Google Maps: $url');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening directions to ${mandi.name}...'),
        backgroundColor: Colors.blue,
        action: SnackBarAction(
          label: 'Copy Link',
          textColor: Colors.white,
          onPressed: () {
            // Copy to clipboard
            developer.log('📋 Copied: $url');
          },
        ),
      ),
    );

    // In production: use url_launcher
    // await launchUrl(Uri.parse(url));
  }

  static void _makePhoneCall(BuildContext context, String phone) {
    final url = 'tel:$phone';

    developer.log('📞 Calling: $url');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Calling $phone...'),
        backgroundColor: Colors.green,
      ),
    );

    // In production: use url_launcher
    // await launchUrl(Uri.parse(url));
  }
}
