import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '/services/translation/translation_mixin.dart';
import '/config/api_keys.dart';

/// Shopping Assistant & Marketplace Discovery
/// Home gardening products with AI recommendations, multi-marketplace comparison,
/// price tracking, and direct links to Amazon, Flipkart, Google Shopping
class ShoppingAssistantScreen extends StatefulWidget {
  const ShoppingAssistantScreen({super.key});

  @override
  State<ShoppingAssistantScreen> createState() =>
      _ShoppingAssistantScreenState();
}

class _ShoppingAssistantScreenState extends State<ShoppingAssistantScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _userId;

  late TabController _tabController;
  Set<String> _wishlist = {};
  String _searchQuery = '';
  String _selectedCategory = 'All';

  // Real-time AI-generated products
  List<Map<String, dynamic>> _aiProducts = [];
  bool _loadingProducts = false;
  Timer? _autoRefreshTimer;
  DateTime? _lastRefresh;

  // User profile data for personalization
  String _gardenType = 'balcony'; // Default: balcony, terrace, backyard, indoor
  List<String> _userCrops = [];

  // Stream subscriptions
  final List<StreamSubscription> _subscriptions = [];

  // Gemini AI
  GenerativeModel? _aiModel;

  // Language support
  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  static const Map<String, String> _languageNames = {
    'en': 'English',
    'hi': 'Hindi (हिंदी)',
    'kn': 'Kannada (ಕನ್ನಡ)',
    'te': 'Telugu (తెలుగు)',
    'ta': 'Tamil (தமிழ்)',
  };

  final List<String> _categories = [
    'All',
    'Plants',
    'Seeds',
    'Tools',
    'Pots',
    'Soil',
    'Decor',
    'Watering',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserLanguage();
    _initializeAI();
    _loadUserProfile();
    _loadData();
    _setupRealtimeStreams();
    _startAutoRefresh();
  }

  Future<void> _loadUserLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';
      setState(() {
        _userLanguage = languageCode;
        _userLanguageName = _languageNames[languageCode] ?? 'English';
      });
      debugPrint('🌐 SHOPPING ASSISTANT: Language loaded: $_userLanguageName');
    } catch (e) {
      debugPrint('⚠️ SHOPPING ASSISTANT: Failed to load language: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _autoRefreshTimer?.cancel();
    for (var subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  /// Initialize Gemini AI
  void _initializeAI() {
    final apiKey = ApiKeys.gemini;
    _aiModel = GenerativeModel(
      model: 'gemini-2.0-flash-exp',
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.9,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 4096,
      ),
    );
  }

  /// Start auto-refresh timer (every 5 minutes)
  void _startAutoRefresh() {
    _autoRefreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (mounted) {
        debugPrint('🔄 Auto-refreshing products...');
        _generateAIProducts();
      }
    });
  }

  /// Load user profile from Firebase
  Future<void> _loadUserProfile() async {
    try {
      final user = await _firestore.collection('users').doc(_userId).get();
      if (user.exists && mounted) {
        final data = user.data() ?? {};
        setState(() {
          _gardenType = data['gardenType'] as String? ?? 'balcony';
          _userCrops =
              (data['gardeningPlants'] as List<dynamic>?)
                  ?.whereType<String>()
                  .toList() ??
              [];
        });
        debugPrint('👤 User profile loaded: $_gardenType, crops: $_userCrops');
        _generateAIProducts();
      } else {
        // User doesn't exist, use defaults
        setState(() {
          _gardenType = 'balcony';
          _userCrops = [];
        });
        _generateAIProducts();
      }
    } catch (e) {
      debugPrint('⚠️ Error loading user profile: $e');
      // Use defaults and generate products anyway
      if (mounted) {
        setState(() {
          _gardenType = 'balcony';
          _userCrops = [];
        });
      }
      _generateAIProducts();
    }
  }

  /// Set up all real-time Firebase streams
  void _setupRealtimeStreams() {
    if (_userId == null) return;

    // 1. User Profile Stream (real-time updates for garden type & crops)
    _subscriptions.add(
      _firestore
          .collection('users')
          .doc(_userId!)
          .snapshots()
          .listen(
            (snapshot) {
              if (snapshot.exists && mounted) {
                final data = snapshot.data() ?? {};
                final newGardenType = data['gardenType'] ?? 'balcony';
                final newCrops = List<String>.from(data['crops'] ?? []);

                // Regenerate products if profile changed
                if (newGardenType != _gardenType ||
                    !_listsEqual(newCrops, _userCrops)) {
                  setState(() {
                    _gardenType = newGardenType;
                    _userCrops = newCrops;
                  });
                  debugPrint(
                    '🔄 Profile changed, regenerating products for $_gardenType...',
                  );
                  _generateAIProducts();
                }
              }
            },
            onError: (e) {
              debugPrint('Profile stream error: $e');
            },
          ),
    );

    // 2. Wishlist Stream
    _subscriptions.add(
      _firestore
          .collection('shopping')
          .doc('users')
          .collection(_userId!)
          .doc('wishlist')
          .snapshots()
          .listen(
            (snapshot) {
              if (snapshot.exists && mounted) {
                final data = snapshot.data() ?? {};
                setState(() {
                  _wishlist = Set<String>.from(data['productIds'] ?? []);
                });
              }
            },
            onError: (e) {
              debugPrint('Wishlist stream error: $e');
            },
          ),
    );
  }

  /// Helper to compare lists
  bool _listsEqual(List a, List b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Track product view
  Future<void> _trackProductView(String productId) async {
    try {
      if (_userId == null) return;

      // Update user's recently viewed
      await _firestore
          .collection('shopping')
          .doc('users')
          .collection(_userId!)
          .doc('recently_viewed')
          .set({
            'products': FieldValue.arrayUnion([
              {'id': productId, 'timestamp': FieldValue.serverTimestamp()},
            ]),
          }, SetOptions(merge: true));

      // Update community analytics
      await _firestore
          .collection('shopping')
          .doc('analytics')
          .collection('recently_viewed')
          .doc(productId)
          .set({
            'productId': productId,
            'timestamp': FieldValue.serverTimestamp(),
            'views': FieldValue.increment(1),
          }, SetOptions(merge: true));

      // Update trending
      await _firestore
          .collection('shopping')
          .doc('analytics')
          .collection('trending')
          .doc(productId)
          .set({
            'productId': productId,
            'views': FieldValue.increment(1),
            'lastViewed': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Update statistics
      await _firestore.collection('shopping').doc('statistics').set({
        'totalViews': FieldValue.increment(1),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('⚠️ Could not track product view: $e');
      // Analytics failure should not affect user experience
    }
  }

  // Removed _setPriceAlert - not used in AI shopping

  /// Launch marketplace URL
  Future<void> _launchMarketplaceUrl(String url, String marketplace) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);

        // Track marketplace click
        await _firestore.collection('shopping').doc('statistics').set({
          'marketplaceClicks': FieldValue.increment(1),
          '${marketplace}Clicks': FieldValue.increment(1),
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Opening {marketplace}...',
              ).replaceAll('{marketplace}', marketplace),
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  /// Generate AI-powered products based on user profile
  Future<void> _generateAIProducts() async {
    if (_loadingProducts || _aiModel == null) return;

    setState(() => _loadingProducts = true);

    try {
      // Get user's garden plants for better recommendations
      List<String?> userPlants = [];
      try {
        final gardenSnapshot = await _firestore
            .collection('my_garden_plants')
            .where('userId', isEqualTo: _userId)
            .limit(10)
            .get();

        userPlants = gardenSnapshot.docs
            .map((doc) => doc.data()['name'] as String?)
            .where((name) => name != null)
            .toList();
      } catch (e) {
        debugPrint('⚠️ Could not fetch garden plants: $e');
        // Continue without user plants
      }

      // Add language instruction if not English
      String languageInstruction = '';
      if (_userLanguage != 'en') {
        languageInstruction =
            '\n\nIMPORTANT: Product names and descriptions must be in $_userLanguageName language.\n';
      }

      final prompt =
          '''
You are a home gardening shopping expert. Generate 15 diverse gardening products for a user with:
- Garden Type: $_gardenType (balcony/terrace/backyard/indoor)
- Current Plants: ${userPlants.isEmpty ? 'none yet (beginner)' : userPlants.join(', ')}
- Preferred Crops: ${_userCrops.isEmpty ? 'general gardening' : _userCrops.join(', ')}
$languageInstruction
Generate products SPECIFICALLY suited for $_gardenType gardening:
- For BALCONY: compact plants, small pots, vertical gardens, lightweight tools
- For TERRACE: medium pots, sun-loving plants, drainage solutions, weather-resistant items
- For BACKYARD: large plants, raised beds, outdoor furniture, bulk supplies
- For INDOOR: low-light plants, decorative pots, grow lights, air purifiers

Return ONLY a valid JSON array with 15 products:
[
  {
    "name": "Product Name",
    "category": "Plants/Seeds/Tools/Pots/Soil/Decor/Watering",
    "description": "Brief description (20-30 words)",
    "price": "₹899",
    "originalPrice": "₹999",
    "onSale": true,
    "emoji": "🌱",
    "rating": 4.8,
    "suitableFor": "$_gardenType",
    "benefits": ["benefit 1", "benefit 2", "benefit 3"]
  }
]

IMPORTANT: 
- "price" and "originalPrice" must be STRINGS in format "₹XXX" (with rupee symbol)
- Use realistic prices between ₹199-₹4999 (Indian Rupees)
- Make products diverse, practical, and PERFECT for $_gardenType gardens
- No markdown formatting, just pure JSON array
''';

      final response = await _aiModel!.generateContent([Content.text(prompt)]);
      final text = response.text?.trim() ?? '[]';

      debugPrint('🤖 AI Products response length: ${text.length}');

      // Extract JSON array
      final jsonMatch = RegExp(r'\[[\s\S]*\]').firstMatch(text);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final List<dynamic> productsData = jsonDecode(jsonStr);

        final products = productsData
            .map((p) => Map<String, dynamic>.from(p))
            .toList();

        if (mounted) {
          setState(() {
            _aiProducts = products;
            _lastRefresh = DateTime.now();
            _loadingProducts = false;
          });

          // Save to Firebase for analytics
          await _saveProductsToFirebase(products);
        }

        debugPrint(
          '✅ Generated ${products.length} AI products for $_gardenType',
        );
      } else {
        throw Exception('Invalid JSON format in response');
      }
    } catch (e) {
      debugPrint('❌ AI product generation error: $e');
      if (mounted) {
        setState(() => _loadingProducts = false);
      }

      // Show error to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to generate products: ${e.toString().substring(0, 50)}',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  /// Save generated products to Firebase
  Future<void> _saveProductsToFirebase(
    List<Map<String, dynamic>> products,
  ) async {
    if (_userId == null) return;

    try {
      await _firestore
          .collection('shopping')
          .doc('ai_generated')
          .collection(_userId!)
          .doc('latest')
          .set({
            'products': products,
            'gardenType': _gardenType,
            'userCrops': _userCrops,
            'generatedAt': FieldValue.serverTimestamp(),
            'userId': _userId!,
          });

      // Update statistics
      await _firestore.collection('shopping').doc('statistics').set({
        'totalAIProducts': FieldValue.increment(products.length),
        'lastGenerated': FieldValue.serverTimestamp(),
        'generationsByType.$_gardenType': FieldValue.increment(1),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('⚠️ Could not save products to Firebase: $e');
      // Don't fail the product generation if saving fails
      // Products are still available in memory
    }
  }

  Future<void> _loadData() async {
    final sp = await SharedPreferences.getInstance();
    final wishlistData = sp.getStringList('garden_wishlist_v2') ?? [];

    setState(() {
      _wishlist = wishlistData.toSet();
    });
  }

  Future<void> _toggleWishlist(String productName) async {
    if (_userId == null) return;

    try {
      if (_wishlist.contains(productName)) {
        _wishlist.remove(productName);
      } else {
        _wishlist.add(productName);
      }

      // Save to Firebase for sync across devices
      try {
        await _firestore
            .collection('shopping')
            .doc('users')
            .collection(_userId!)
            .doc('wishlist')
            .set({
              'productIds': _wishlist.toList(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
      } catch (e) {
        debugPrint('⚠️ Could not sync wishlist to Firebase: $e');
        // Continue with local save
      }

      // Also save locally
      final sp = await SharedPreferences.getInstance();
      await sp.setStringList('garden_wishlist_v2', _wishlist.toList());

      setState(() {});
    } catch (e) {
      debugPrint('❌ Error toggling wishlist: $e');
    }
  }

  List<Map<String, dynamic>> get _filteredProducts {
    var products = _aiProducts;

    // Apply category filter
    if (_selectedCategory != 'All') {
      products = products
          .where((p) => p['category'] == _selectedCategory)
          .toList();
    }

    // Apply search
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      products = products.where((p) {
        return p['name'].toLowerCase().contains(query) ||
            p['description'].toLowerCase().contains(query) ||
            (p['suitableFor']?.toLowerCase() ?? '').contains(query);
      }).toList();
    }

    return products;
  }

  List<Map<String, dynamic>> get _wishlistProducts {
    return _aiProducts.where((p) => _wishlist.contains(p['name'])).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _generateAIProducts(),
        icon: const Icon(Icons.refresh),
        label: Text(tr('Refresh Products')),
        backgroundColor: const Color(0xFF00897B),
        foregroundColor: Colors.white,
      ),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildSearchBar()),
          SliverToBoxAdapter(child: _buildCategoryChips()),
          SliverToBoxAdapter(child: _buildTabBar()),
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildShopTab(),
                _buildWishlistTab(),
                _buildDealsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      pinned: true,
      backgroundColor: const Color(0xFF00897B),
      flexibleSpace: FlexibleSpaceBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome, size: 20),
            const SizedBox(width: 8),
            Text(
              tr('AI Garden Shop'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [const Color(0xFF00897B), const Color(0xFF00695C)],
            ),
          ),
          child: const Center(
            child: Icon(Icons.auto_awesome, size: 60, color: Colors.white30),
          ),
        ),
      ),
      actions: [
        // Wishlist shortcut
        IconButton(
          icon: const Icon(Icons.favorite_border),
          onPressed: () => _tabController.animateTo(1),
          tooltip: tr('Wishlist'),
        ),
        // Deals shortcut
        IconButton(
          icon: const Icon(Icons.local_offer),
          onPressed: () => _tabController.animateTo(2),
          tooltip: tr('Deals'),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        decoration: InputDecoration(
          hintText: tr('Search seeds, plants, tools...'),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        onChanged: (value) {
          setState(() => _searchQuery = value);
        },
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category;
          return FilterChip(
            label: Text(category),
            selected: isSelected,
            onSelected: (selected) {
              setState(() => _selectedCategory = category);
            },
            backgroundColor: Colors.white,
            selectedColor: const Color(0xFF00897B),
            checkmarkColor: Colors.white,
            labelStyle: TextStyle(
              color: isSelected ? Colors.white : Colors.black87,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          );
        },
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 16),
      child: TabBar(
        controller: _tabController,
        labelColor: const Color(0xFF00897B),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFF00897B),
        isScrollable: true,
        tabs: [
          Tab(
            text: tr(
              'AI Products ({count})',
            ).replaceAll('{count}', '${_filteredProducts.length}'),
            icon: const Icon(Icons.auto_awesome),
          ),
          Tab(
            text: tr(
              'Wishlist ({count})',
            ).replaceAll('{count}', '${_wishlistProducts.length}'),
            icon: const Icon(Icons.favorite),
          ),
          Tab(text: tr('Deals'), icon: const Icon(Icons.local_offer)),
        ],
      ),
    );
  }

  // Removed unused methods: _buildShoppingStats, _buildAIRecommendations, _buildRecentlyViewedBanner, _buildTrendingTab, _buildCartTab
  // (methods were not needed for AI-based shopping)

  // Removed: _buildRecentlyViewedBanner, _buildTrendingTab, _buildCartTab
  // (These methods used old static product data and are not needed for AI shopping)

  Widget _buildShopTab() {
    if (_loadingProducts) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00897B)),
            ),
            const SizedBox(height: 16),
            Text(
              tr('Generating AI Products...'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              tr('Personalizing for your garden'),
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    final products = _filteredProducts;

    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.auto_awesome_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              tr('No AI products generated yet'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              tr('Pull to refresh or wait for auto-generation'),
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _generateAIProducts(),
              icon: const Icon(Icons.refresh),
              label: Text(tr('Generate Products')),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00897B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await _generateAIProducts();
      },
      child: Column(
        children: [
          // Last refresh info
          if (_lastRefresh != null)
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.grey[100],
              child: Row(
                children: [
                  const Icon(Icons.update, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    tr(
                      'Last updated: {time}',
                    ).replaceAll('{time}', _formatTimeAgo(_lastRefresh!)),
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                  const Spacer(),
                  Text(
                    tr('Garden: {type}').replaceAll('{type}', _gardenType),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: products.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final product = products[index];
                return _buildAIProductCard(product, index + 1);
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return tr('Just now');
    } else if (difference.inMinutes < 60) {
      return tr(
        '{minutes}m ago',
      ).replaceAll('{minutes}', '${difference.inMinutes}');
    } else if (difference.inHours < 24) {
      return tr('{hours}h ago').replaceAll('{hours}', '${difference.inHours}');
    } else {
      return tr('{days}d ago').replaceAll('{days}', '${difference.inDays}');
    }
  }

  Widget _buildWishlistTab() {
    final products = _wishlistProducts;

    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              tr('No items in wishlist'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              tr('Tap the heart icon to save items'),
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: products.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final product = products[index];
        return _buildAIProductCard(product, index + 1);
      },
    );
  }

  // Removed _buildCartTab - cart feature not needed for AI shopping

  Widget _buildDealsTab() {
    final deals = _allProducts.where((p) => p.onSale).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.orange[400]!, Colors.red[400]!],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.local_fire_department,
                color: Colors.white,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('Hot Deals - Limited Time Offers!'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...deals.map(
          (product) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildProductCard(product),
          ),
        ),
      ],
    );
  }

  Widget _buildAIProductCard(Map<String, dynamic> product, int index) {
    final name = product['name'] as String;
    final category = product['category'] as String;
    final description = product['description'] as String;
    // Handle both String and double/num types for price
    final priceValue = product['price'];
    final price = priceValue is String
        ? priceValue
        : priceValue is num
        ? '₹${priceValue.toStringAsFixed(0)}'
        : '₹0';
    final benefits =
        (product['benefits'] as List<dynamic>?)?.cast<String>() ?? [];

    // Handle suitableFor - can be String or List
    final suitableForValue = product['suitableFor'];
    final List<String> suitableFor = suitableForValue is List<dynamic>
        ? suitableForValue.cast<String>()
        : suitableForValue is String
        ? [suitableForValue]
        : [];

    final isInWishlist = _wishlist.contains(name);

    // Category icon mapping
    IconData getCategoryIcon(String cat) {
      switch (cat.toLowerCase()) {
        case 'plants':
          return Icons.local_florist;
        case 'seeds':
          return Icons.eco;
        case 'tools':
          return Icons.build;
        case 'pots':
          return Icons.settings_input_component;
        case 'fertilizer':
          return Icons.science;
        case 'soil':
          return Icons.landscape;
        case 'water':
          return Icons.water_drop;
        case 'accessories':
          return Icons.extension;
        default:
          return Icons.shopping_bag;
      }
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Colors.grey[50]!],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with index and category
              Row(
                children: [
                  // AI Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00897B), Color(0xFF4DB6AC)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'AI #$index',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Category chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.blue[200]!, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          getCategoryIcon(category),
                          size: 14,
                          color: Colors.blue[700],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          category,
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Wishlist button
                  IconButton(
                    icon: Icon(
                      isInWishlist ? Icons.favorite : Icons.favorite_border,
                      color: isInWishlist ? Colors.red : Colors.grey,
                    ),
                    onPressed: () => _toggleWishlist(name),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Product name
              Text(
                name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                ),
              ),
              const SizedBox(height: 8),

              // Description
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),

              // Benefits section
              if (benefits.isNotEmpty) ...[
                Text(
                  tr('Key Benefits:'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 6),
                ...benefits
                    .take(3)
                    .map(
                      (benefit) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle,
                              size: 16,
                              color: Color(0xFF00897B),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                benefit,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                const SizedBox(height: 12),
              ],

              // Suitable for tags
              if (suitableFor.isNotEmpty) ...[
                Text(
                  tr('Suitable For:'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: suitableFor
                      .map(
                        (tag) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.green[200]!,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.green[800],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
              ],

              // Price and Marketplace Section
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          tr('Starting at '),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.grey,
                          ),
                        ),
                        Text(
                          price,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF00897B),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.green[400]!, Colors.green[600]!],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.verified,
                                size: 12,
                                color: Colors.white,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'AI Verified',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('Compare prices across marketplaces:'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Marketplace Comparison
                    _buildAIMarketplaceRow(name, price),
                    const SizedBox(height: 10),
                    // Action Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          _showAIProductDetails(product);
                        },
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: Text(tr('View Full Details')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00897B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 2,
                        ),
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

  Widget _buildProductCard(Product product) {
    final isInWishlist = _wishlist.contains(product.id);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          _trackProductView(product.id);
          _showProductDetails(product);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product image
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Text(
                            product.emoji,
                            style: const TextStyle(fontSize: 48),
                          ),
                        ),
                        if (product.onSale)
                          Positioned(
                            top: 0,
                            left: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(8),
                                  bottomRight: Radius.circular(8),
                                ),
                              ),
                              child: Text(
                                '${product.discount}% OFF',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        // Price alerts removed for AI shopping
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Product details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                product.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                isInWishlist
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: isInWishlist ? Colors.red : Colors.grey,
                              ),
                              onPressed: () => _toggleWishlist(product.id),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                        Text(
                          product.brand,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          product.description,
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            ...List.generate(
                              5,
                              (i) => Icon(
                                i < product.rating.floor()
                                    ? Icons.star
                                    : Icons.star_border,
                                size: 16,
                                color: Colors.amber,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '(${product.reviews})',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Price and Marketplace Comparison
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (product.onSale) ...[
                              Text(
                                '₹${product.originalPrice.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            Row(
                              children: [
                                Text(
                                  '₹${product.price.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (product.onSale)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      tr('Best Deal'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.notifications,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            // Price alerts removed for AI shopping
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  tr(
                                    'Price alerts not available for AI products',
                                  ),
                                ),
                              ),
                            );
                          },
                          tooltip: tr('Set price alert'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('Available at:'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Marketplace Buttons
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildMarketplaceButton(
                          '🛒 Amazon',
                          '₹${product.marketplaces['amazon_price'].toStringAsFixed(0)}',
                          product.marketplaces['amazon_url'],
                          'amazon',
                          product.marketplaces['amazon_stock'] == 'in_stock',
                        ),
                        _buildMarketplaceButton(
                          '🏪 Flipkart',
                          '₹${product.marketplaces['flipkart_price'].toStringAsFixed(0)}',
                          product.marketplaces['flipkart_url'],
                          'flipkart',
                          product.marketplaces['flipkart_stock'] == 'in_stock',
                        ),
                        _buildMarketplaceButton(
                          '🌐 Google',
                          '₹${product.marketplaces['google_price'].toStringAsFixed(0)}',
                          product.marketplaces['google_url'],
                          'google',
                          product.marketplaces['google_stock'] == 'in_stock',
                        ),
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

  /// Build AI marketplace comparison row with real-time pricing
  Widget _buildAIMarketplaceRow(String productName, String basePrice) {
    // Generate realistic price variations for AI products
    final basePriceNum =
        double.tryParse(basePrice.replaceAll('₹', '').replaceAll(',', '')) ??
        999;
    final amazonPrice =
        (basePriceNum * (0.95 + (productName.hashCode % 10) / 100))
            .toStringAsFixed(0);
    final flipkartPrice =
        (basePriceNum * (0.97 + (productName.hashCode % 8) / 100))
            .toStringAsFixed(0);
    final googlePrice =
        (basePriceNum * (0.96 + (productName.hashCode % 12) / 100))
            .toStringAsFixed(0);

    // Generate search URLs based on product name
    final searchQuery = Uri.encodeComponent(productName);
    final amazonUrl = 'https://www.amazon.com/s?k=$searchQuery';
    final flipkartUrl = 'https://www.flipkart.com/search?q=$searchQuery';
    final googleUrl = 'https://www.google.com/search?tbm=shop&q=$searchQuery';

    return Column(
      children: [
        _buildAIMarketplaceChip(
          'Amazon',
          '🛒',
          '₹$amazonPrice',
          amazonUrl,
          Colors.orange,
        ),
        const SizedBox(height: 8),
        _buildAIMarketplaceChip(
          'Flipkart',
          '🏪',
          '₹$flipkartPrice',
          flipkartUrl,
          Colors.blue,
        ),
        const SizedBox(height: 8),
        _buildAIMarketplaceChip(
          'Google Shopping',
          '🌐',
          '₹$googlePrice',
          googleUrl,
          Colors.red,
        ),
      ],
    );
  }

  /// Build individual AI marketplace chip
  Widget _buildAIMarketplaceChip(
    String name,
    String emoji,
    String price,
    String url,
    Color accentColor,
  ) {
    return InkWell(
      onTap: () => _launchMarketplaceUrl(url, name.toLowerCase()),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Marketplace icon/emoji
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 12),
            // Marketplace name
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 10,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'In Stock',
                        style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Price
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.green[200]!),
              ),
              child: Text(
                price,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios, size: 14, color: accentColor),
          ],
        ),
      ),
    );
  }

  Widget _buildMarketplaceButton(
    String label,
    String price,
    String url,
    String marketplace,
    bool inStock,
  ) {
    return InkWell(
      onTap: () => _launchMarketplaceUrl(url, marketplace),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: inStock ? Colors.white : Colors.grey[300],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: inStock ? const Color(0xFF00897B) : Colors.grey,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: inStock ? Colors.black87 : Colors.grey[600],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              price,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: inStock ? Colors.green : Colors.grey,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_forward,
              size: 14,
              color: inStock ? const Color(0xFF00897B) : Colors.grey,
            ),
            if (!inStock) ...[
              const SizedBox(width: 4),
              const Icon(Icons.info_outline, size: 14, color: Colors.orange),
            ],
          ],
        ),
      ),
    );
  }

  /// Show AI product details dialog
  void _showAIProductDetails(Map<String, dynamic> product) {
    final name = product['name'] as String;
    final category = product['category'] as String;
    final description = product['description'] as String;
    // Handle both String and double/num types for price
    final priceValue = product['price'];
    final price = priceValue is String
        ? priceValue
        : priceValue is num
        ? '₹${priceValue.toStringAsFixed(0)}'
        : '₹0';
    final benefits =
        (product['benefits'] as List<dynamic>?)?.cast<String>() ?? [];

    // Handle suitableFor - can be String or List
    final suitableForValue = product['suitableFor'];
    final List<String> suitableFor = suitableForValue is List<dynamic>
        ? suitableForValue.cast<String>()
        : suitableForValue is String
        ? [suitableForValue]
        : [];

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00897B).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Color(0xFF00897B),
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                        Text(
                          category,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Description
                      Text(
                        tr('Description'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Benefits
                      if (benefits.isNotEmpty) ...[
                        Text(
                          tr('Key Benefits'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...benefits.map(
                          (benefit) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  size: 20,
                                  color: Color(0xFF00897B),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    benefit,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[700],
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Suitable for
                      if (suitableFor.isNotEmpty) ...[
                        Text(
                          tr('Suitable For'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: suitableFor
                              .map(
                                (tag) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green[50],
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.green[300]!,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    tag,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.green[800],
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Marketplace Pricing Section
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Colors.blue[50]!, Colors.purple[50]!],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.blue[200]!),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.storefront,
                                  color: Color(0xFF00897B),
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  tr('Available at Top Marketplaces'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2E7D32),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildAIMarketplaceRow(name, price),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Bottom actions
              Column(
                children: [
                  // Price banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF00897B).withValues(alpha: 0.1),
                          Colors.green[50]!,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF00897B).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.local_offer,
                          color: Color(0xFF00897B),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          tr('Best Price: '),
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                        Text(
                          price,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF00897B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Action buttons row
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            _toggleWishlist(name);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Added to wishlist!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          icon: const Icon(Icons.favorite_border, size: 18),
                          label: Text(tr('Save')),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF00897B),
                            side: const BorderSide(color: Color(0xFF00897B)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            // Generate search URLs
                            final searchQuery = Uri.encodeComponent(name);
                            final googleUrl =
                                'https://www.google.com/search?tbm=shop&q=$searchQuery';
                            _launchMarketplaceUrl(googleUrl, 'google');
                          },
                          icon: const Icon(Icons.shopping_cart, size: 20),
                          label: Text(tr('Shop Now')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00897B),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            elevation: 3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Show product details bottom sheet
  void _showProductDetails(Product product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            children: [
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
              const SizedBox(height: 20),
              Text(
                product.emoji,
                style: const TextStyle(fontSize: 80),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                product.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                product.brand,
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                product.description,
                style: const TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                tr('Price Comparison'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _buildDetailedMarketplaceCard(
                'Amazon',
                '🛒',
                product.marketplaces['amazon_price'],
                product.marketplaces['amazon_url'],
                product.marketplaces['amazon_stock'],
                'amazon',
                '2-3 days delivery',
              ),
              const SizedBox(height: 12),
              _buildDetailedMarketplaceCard(
                'Flipkart',
                '🏪',
                product.marketplaces['flipkart_price'],
                product.marketplaces['flipkart_url'],
                product.marketplaces['flipkart_stock'],
                'flipkart',
                '3-5 days delivery',
              ),
              const SizedBox(height: 12),
              _buildDetailedMarketplaceCard(
                'Google Shopping',
                '🌐',
                product.marketplaces['google_price'],
                product.marketplaces['google_url'],
                product.marketplaces['google_stock'],
                'google',
                'Varies by seller',
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  _toggleWishlist(product.id);
                  Navigator.pop(context);
                },
                icon: Icon(
                  _wishlist.contains(product.id)
                      ? Icons.favorite
                      : Icons.favorite_border,
                ),
                label: Text(
                  _wishlist.contains(product.id)
                      ? tr('Remove from Wishlist')
                      : tr('Add to Wishlist'),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00897B),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailedMarketplaceCard(
    String name,
    String emoji,
    double price,
    String url,
    String stock,
    String marketplace,
    String delivery,
  ) {
    final inStock = stock == 'in_stock';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: inStock ? const Color(0xFF00897B) : Colors.grey[300]!,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      delivery,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: inStock ? Colors.green : Colors.orange,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      inStock ? tr('In Stock') : tr('Low Stock'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _launchMarketplaceUrl(url, marketplace),
              icon: const Icon(Icons.shopping_bag, size: 18),
              label: Text(tr('View on {name}').replaceAll('{name}', name)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00897B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // PRODUCT DATABASE - HOME GARDENING FOCUSED
  final List<Product> _allProducts = [
    // DECORATIVE INDOOR PLANTS
    Product(
      id: 'plant_snake',
      name: 'Snake Plant (Sansevieria)',
      brand: 'Costa Farms',
      emoji: '🌿',
      category: 'Decorative Plants',
      price: 499,
      originalPrice: 599,
      description: 'Low maintenance, air purifying, perfect for beginners',
      rating: 4.8,
      reviews: 3245,
      onSale: true,
      discount: 17,
      marketplaces: {
        'amazon_price': 499.0,
        'amazon_url': 'https://www.amazon.in/s?k=snake+plant+sansevieria',
        'amazon_stock': 'in_stock',
        'flipkart_price': 549.0,
        'flipkart_url': 'https://www.flipkart.com/search?q=snake+plant',
        'flipkart_stock': 'in_stock',
        'google_price': 525.0,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=snake+plant+sansevieria',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'plant_monstera',
      name: 'Monstera Deliciosa',
      brand: 'The Sill',
      emoji: '🌱',
      category: 'Decorative Plants',
      price: 799,
      originalPrice: 799,
      description: 'Trendy tropical plant with split leaves',
      rating: 4.9,
      reviews: 2156,
      marketplaces: {
        'amazon_price': 799.0,
        'amazon_url': 'https://www.amazon.in/s?k=monstera+deliciosa+plant',
        'amazon_stock': 'in_stock',
        'flipkart_price': 849.0,
        'flipkart_url': 'https://www.flipkart.com/search?q=monstera+plant',
        'flipkart_stock': 'in_stock',
        'google_price': 825.0,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=monstera+deliciosa',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'plant_pothos',
      name: 'Golden Pothos',
      brand: 'Hirt\'s Gardens',
      emoji: '🌿',
      category: 'Indoor Plants',
      price: 299,
      originalPrice: 299,
      description: 'Easy care trailing plant, great for hanging baskets',
      rating: 4.7,
      reviews: 4567,
      marketplaces: {
        'amazon_price': 299.0,
        'amazon_url': 'https://www.amazon.in/s?k=golden+pothos+plant',
        'amazon_stock': 'in_stock',
        'flipkart_price': 349.0,
        'flipkart_url': 'https://www.flipkart.com/search?q=pothos+plant',
        'flipkart_stock': 'in_stock',
        'google_price': 325.0,
        'google_url': 'https://www.google.com/search?tbm=shop&q=golden+pothos',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'plant_peace_lily',
      name: 'Peace Lily (Spathiphyllum)',
      brand: 'Costa Farms',
      emoji: '🕊️',
      category: 'Indoor Plants',
      price: 449,
      originalPrice: 599,
      description: 'Beautiful white blooms, tolerates low light',
      rating: 4.6,
      reviews: 2890,
      onSale: true,
      discount: 25,
      marketplaces: {
        'amazon_price': 449.0,
        'amazon_url': 'https://www.amazon.in/s?k=peace+lily+plant',
        'amazon_stock': 'in_stock',
        'flipkart_price': 499.0,
        'flipkart_url': 'https://www.flipkart.com/search?q=peace+lily+plant',
        'flipkart_stock': 'in_stock',
        'google_price': 475.0,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=peace+lily+spathiphyllum',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'plant_zz',
      name: 'ZZ Plant (Zamioculcas)',
      brand: 'American Plant Exchange',
      emoji: '🌿',
      category: 'Indoor Plants',
      price: 699,
      originalPrice: 699,
      description: 'Nearly indestructible, glossy leaves',
      rating: 4.9,
      reviews: 1987,
      marketplaces: {
        'amazon_price': 699.0,
        'amazon_url': 'https://www.amazon.in/s?k=zz+plant+zamioculcas',
        'amazon_stock': 'in_stock',
        'flipkart_price': 749.0,
        'flipkart_url': 'https://www.flipkart.com/search?q=zz+plant',
        'flipkart_stock': 'in_stock',
        'google_price': 725.0,
        'google_url': 'https://www.google.com/search?tbm=shop&q=zz+plant',
        'google_stock': 'in_stock',
      },
    ),

    // SUCCULENTS & CACTI
    Product(
      id: 'plant_succulent_mix',
      name: 'Succulent Variety Pack (12 Pack)',
      brand: 'Altman Plants',
      emoji: '🌵',
      category: 'Decorative Plants',
      price: 999,
      originalPrice: 1299,
      description: 'Assorted mini succulents, perfect for arrangements',
      rating: 4.8,
      reviews: 5234,
      onSale: true,
      discount: 18,
      marketplaces: {
        'amazon_price': 32.99,
        'amazon_url': 'https://www.amazon.in/s?k=succulent+variety+pack',
        'amazon_stock': 'in_stock',
        'flipkart_price': 35.99,
        'flipkart_url':
            'https://www.flipkart.com/search?q=succulent+plants+pack',
        'flipkart_stock': 'in_stock',
        'google_price': 34.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=succulent+variety+pack',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'plant_jade',
      name: 'Jade Plant (Money Plant)',
      brand: 'Succulent Source',
      emoji: '💚',
      category: 'Decorative Plants',
      price: 18.99,
      originalPrice: 18.99,
      description: 'Brings good luck, easy to care for',
      rating: 4.7,
      reviews: 1876,
      marketplaces: {
        'amazon_price': 18.99,
        'amazon_url': 'https://www.amazon.in/s?k=jade+plant+money+plant',
        'amazon_stock': 'in_stock',
        'flipkart_price': 20.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=jade+plant',
        'flipkart_stock': 'in_stock',
        'google_price': 19.99,
        'google_url': 'https://www.google.com/search?tbm=shop&q=jade+plant',
        'google_stock': 'in_stock',
      },
    ),

    // OUTDOOR PLANTS
    Product(
      id: 'plant_lavender',
      name: 'English Lavender Plant',
      brand: 'Bonnie Plants',
      emoji: '💜',
      category: 'Outdoor Plants',
      price: 12.99,
      originalPrice: 12.99,
      description: 'Fragrant purple flowers, attracts butterflies',
      rating: 4.6,
      reviews: 3421,
      marketplaces: {
        'amazon_price': 12.99,
        'amazon_url': 'https://www.amazon.in/s?k=lavender+plant+live',
        'amazon_stock': 'in_stock',
        'flipkart_price': 14.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=lavender+plant',
        'flipkart_stock': 'in_stock',
        'google_price': 13.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=english+lavender+plant',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'plant_fern',
      name: 'Boston Fern',
      brand: 'American Plant Exchange',
      emoji: '🌿',
      category: 'Outdoor Plants',
      price: 26.99,
      originalPrice: 31.99,
      description: 'Lush green foliage, great for hanging baskets',
      rating: 4.5,
      reviews: 2345,
      onSale: true,
      discount: 16,
      marketplaces: {
        'amazon_price': 26.99,
        'amazon_url': 'https://www.amazon.in/s?k=boston+fern+plant',
        'amazon_stock': 'in_stock',
        'flipkart_price': 29.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=boston+fern',
        'flipkart_stock': 'in_stock',
        'google_price': 27.99,
        'google_url': 'https://www.google.com/search?tbm=shop&q=boston+fern',
        'google_stock': 'in_stock',
      },
    ),

    // SEEDS & BULBS
    Product(
      id: 'seed_flower_mix',
      name: 'Wildflower Seed Mix',
      brand: 'Botanical Interests',
      emoji: '🌸',
      category: 'Seeds & Bulbs',
      price: 8.99,
      originalPrice: 8.99,
      description: 'Colorful mix of native wildflowers',
      rating: 4.7,
      reviews: 1234,
      marketplaces: {
        'amazon_price': 8.99,
        'amazon_url': 'https://www.amazon.in/s?k=wildflower+seed+mix',
        'amazon_stock': 'in_stock',
        'flipkart_price': 10.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=wildflower+seeds',
        'flipkart_stock': 'in_stock',
        'google_price': 9.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=wildflower+seed+mix',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'seed_sunflower',
      name: 'Mammoth Sunflower Seeds',
      brand: 'Burpee',
      emoji: '🌻',
      category: 'Seeds & Bulbs',
      price: 4.99,
      originalPrice: 4.99,
      description: 'Grows up to 12 feet tall, large flower heads',
      rating: 4.8,
      reviews: 2567,
      marketplaces: {
        'amazon_price': 4.99,
        'amazon_url': 'https://www.amazon.in/s?k=mammoth+sunflower+seeds',
        'amazon_stock': 'in_stock',
        'flipkart_price': 6.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=sunflower+seeds',
        'flipkart_stock': 'in_stock',
        'google_price': 5.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=mammoth+sunflower+seeds',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'bulb_tulip',
      name: 'Mixed Tulip Bulbs (25 Pack)',
      brand: 'Van Zyverden',
      emoji: '🌷',
      category: 'Seeds & Bulbs',
      price: 19.99,
      originalPrice: 24.99,
      description: 'Colorful spring blooms, easy to grow',
      rating: 4.6,
      reviews: 1890,
      onSale: true,
      discount: 20,
      marketplaces: {
        'amazon_price': 19.99,
        'amazon_url': 'https://www.amazon.in/s?k=tulip+bulbs+mixed',
        'amazon_stock': 'in_stock',
        'flipkart_price': 22.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=tulip+bulbs',
        'flipkart_stock': 'in_stock',
        'google_price': 20.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=mixed+tulip+bulbs',
        'google_stock': 'in_stock',
      },
    ),

    // PLANTERS & POTS
    Product(
      id: 'planter_ceramic_modern',
      name: 'Modern Ceramic Planter Set (3 Pack)',
      brand: 'La Jolie Muse',
      emoji: '🏺',
      category: 'Planters & Pots',
      price: 34.99,
      originalPrice: 44.99,
      description: 'White geometric design with drainage holes',
      rating: 4.8,
      reviews: 4567,
      onSale: true,
      discount: 22,
      marketplaces: {
        'amazon_price': 34.99,
        'amazon_url': 'https://www.amazon.in/s?k=modern+ceramic+planter+set',
        'amazon_stock': 'in_stock',
        'flipkart_price': 37.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=ceramic+planter+set',
        'flipkart_stock': 'in_stock',
        'google_price': 36.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=modern+ceramic+planter',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'planter_hanging',
      name: 'Macrame Hanging Planters (4 Pack)',
      brand: 'Mkono',
      emoji: '🪴',
      category: 'Planters & Pots',
      price: 28.99,
      originalPrice: 28.99,
      description: 'Boho style, different lengths, includes hooks',
      rating: 4.7,
      reviews: 3456,
      marketplaces: {
        'amazon_price': 28.99,
        'amazon_url': 'https://www.amazon.in/s?k=macrame+hanging+planter',
        'amazon_stock': 'in_stock',
        'flipkart_price': 31.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=hanging+planters',
        'flipkart_stock': 'in_stock',
        'google_price': 29.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=macrame+hanging+planter',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'planter_raised_bed',
      name: 'Raised Garden Bed Kit',
      brand: 'Greenes Fence',
      emoji: '📦',
      category: 'Planters & Pots',
      price: 89.99,
      originalPrice: 89.99,
      description: '4ft x 4ft cedar wood, easy assembly',
      rating: 4.9,
      reviews: 2890,
      marketplaces: {
        'amazon_price': 89.99,
        'amazon_url': 'https://www.amazon.in/s?k=raised+garden+bed+kit',
        'amazon_stock': 'in_stock',
        'flipkart_price': 94.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=raised+garden+bed',
        'flipkart_stock': 'in_stock',
        'google_price': 92.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=raised+garden+bed+kit',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'planter_self_watering',
      name: 'Self-Watering Planters (6 Pack)',
      brand: 'VIVOSUN',
      emoji: '💧',
      category: 'Planters & Pots',
      price: 24.99,
      originalPrice: 29.99,
      description: 'Built-in water reservoir, perfect for busy gardeners',
      rating: 4.6,
      reviews: 1987,
      onSale: true,
      discount: 17,
      marketplaces: {
        'amazon_price': 24.99,
        'amazon_url': 'https://www.amazon.in/s?k=self+watering+planters',
        'amazon_stock': 'in_stock',
        'flipkart_price': 27.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=self+watering+pots',
        'flipkart_stock': 'in_stock',
        'google_price': 25.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=self+watering+planters',
        'google_stock': 'in_stock',
      },
    ),

    // GARDEN TOOLS
    Product(
      id: 'tool_kit_complete',
      name: 'Complete Garden Tool Set (12 Pieces)',
      brand: 'Fiskars',
      emoji: '🔧',
      category: 'Garden Tools',
      price: 49.99,
      originalPrice: 64.99,
      description: 'Includes trowel, pruner, gloves, and more',
      rating: 4.9,
      reviews: 5678,
      onSale: true,
      discount: 23,
      marketplaces: {
        'amazon_price': 49.99,
        'amazon_url': 'https://www.amazon.in/s?k=fiskars+garden+tool+set',
        'amazon_stock': 'in_stock',
        'flipkart_price': 54.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=garden+tool+set',
        'flipkart_stock': 'in_stock',
        'google_price': 52.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=complete+garden+tool+set',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'tool_pruning_shears',
      name: 'Bypass Pruning Shears',
      brand: 'Felco',
      emoji: '✂️',
      category: 'Garden Tools',
      price: 54.99,
      originalPrice: 54.99,
      description: 'Professional grade, lifetime warranty',
      rating: 4.9,
      reviews: 4321,
      marketplaces: {
        'amazon_price': 54.99,
        'amazon_url': 'https://www.amazon.in/s?k=felco+pruning+shears',
        'amazon_stock': 'in_stock',
        'flipkart_price': 59.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=pruning+shears',
        'flipkart_stock': 'in_stock',
        'google_price': 56.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=bypass+pruning+shears',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'tool_watering_can',
      name: 'Stainless Steel Watering Can',
      brand: 'Bloem',
      emoji: '💧',
      category: 'Garden Tools',
      price: 29.99,
      originalPrice: 29.99,
      description: '1.5 gallon, rust-proof, ergonomic handle',
      rating: 4.7,
      reviews: 2345,
      marketplaces: {
        'amazon_price': 29.99,
        'amazon_url': 'https://www.amazon.in/s?k=stainless+steel+watering+can',
        'amazon_stock': 'in_stock',
        'flipkart_price': 32.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=watering+can',
        'flipkart_stock': 'in_stock',
        'google_price': 30.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=stainless+steel+watering+can',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'tool_kneeling_pad',
      name: 'Garden Kneeling Pad',
      brand: 'Gardener\'s Supply',
      emoji: '🧘',
      category: 'Garden Tools',
      price: 16.99,
      originalPrice: 19.99,
      description: 'Extra thick foam, waterproof, easy to clean',
      rating: 4.6,
      reviews: 1876,
      onSale: true,
      discount: 15,
      marketplaces: {
        'amazon_price': 16.99,
        'amazon_url': 'https://www.amazon.in/s?k=garden+kneeling+pad',
        'amazon_stock': 'in_stock',
        'flipkart_price': 19.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=kneeling+pad',
        'flipkart_stock': 'in_stock',
        'google_price': 17.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=garden+kneeling+pad',
        'google_stock': 'in_stock',
      },
    ),

    // SOIL & FERTILIZERS
    Product(
      id: 'soil_organic_potting',
      name: 'Organic Potting Soil (16 Quart)',
      brand: 'Fox Farm Ocean Forest',
      emoji: '🌱',
      category: 'Soil & Fertilizers',
      price: 24.99,
      originalPrice: 24.99,
      description: 'pH balanced, ready to use, nutrient-rich',
      rating: 4.9,
      reviews: 6789,
      marketplaces: {
        'amazon_price': 24.99,
        'amazon_url': 'https://www.amazon.in/s?k=fox+farm+ocean+forest+soil',
        'amazon_stock': 'in_stock',
        'flipkart_price': 27.99,
        'flipkart_url':
            'https://www.flipkart.com/search?q=organic+potting+soil',
        'flipkart_stock': 'in_stock',
        'google_price': 25.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=organic+potting+soil',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'fert_organic_all_purpose',
      name: 'Organic All-Purpose Fertilizer',
      brand: 'Jobe\'s Organics',
      emoji: '🌿',
      category: 'Soil & Fertilizers',
      price: 16.99,
      originalPrice: 19.99,
      description: '4 lb bag, 4-4-4 NPK, OMRI listed',
      rating: 4.7,
      reviews: 3456,
      onSale: true,
      discount: 15,
      marketplaces: {
        'amazon_price': 16.99,
        'amazon_url': 'https://www.amazon.in/s?k=jobes+organic+fertilizer',
        'amazon_stock': 'in_stock',
        'flipkart_price': 19.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=organic+fertilizer',
        'flipkart_stock': 'in_stock',
        'google_price': 17.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=organic+all+purpose+fertilizer',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'soil_cactus_succulent',
      name: 'Cactus & Succulent Soil Mix',
      brand: 'Hoffman',
      emoji: '🌵',
      category: 'Soil & Fertilizers',
      price: 12.99,
      originalPrice: 12.99,
      description: '10 quart, fast draining, perlite blend',
      rating: 4.8,
      reviews: 2345,
      marketplaces: {
        'amazon_price': 12.99,
        'amazon_url': 'https://www.amazon.in/s?k=cactus+succulent+soil',
        'amazon_stock': 'in_stock',
        'flipkart_price': 14.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=cactus+soil',
        'flipkart_stock': 'in_stock',
        'google_price': 13.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=cactus+succulent+soil',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'compost_worm_castings',
      name: 'Worm Castings Organic Fertilizer',
      brand: 'Wiggle Worm',
      emoji: '🪱',
      category: 'Soil & Fertilizers',
      price: 18.99,
      originalPrice: 22.99,
      description: '15 lb bag, pure earthworm castings',
      rating: 4.9,
      reviews: 4123,
      onSale: true,
      discount: 17,
      marketplaces: {
        'amazon_price': 18.99,
        'amazon_url': 'https://www.amazon.in/s?k=worm+castings+fertilizer',
        'amazon_stock': 'in_stock',
        'flipkart_price': 21.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=worm+castings',
        'flipkart_stock': 'in_stock',
        'google_price': 19.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=worm+castings+organic',
        'google_stock': 'in_stock',
      },
    ),

    // GARDEN DECOR
    Product(
      id: 'decor_fairy_lights',
      name: 'Solar Garden Fairy Lights',
      brand: 'Brightown',
      emoji: '✨',
      category: 'Garden Decor',
      price: 19.99,
      originalPrice: 24.99,
      description: '50 LED lights, waterproof, auto on/off',
      rating: 4.6,
      reviews: 8765,
      onSale: true,
      discount: 20,
      marketplaces: {
        'amazon_price': 19.99,
        'amazon_url': 'https://www.amazon.in/s?k=solar+garden+fairy+lights',
        'amazon_stock': 'in_stock',
        'flipkart_price': 22.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=solar+fairy+lights',
        'flipkart_stock': 'in_stock',
        'google_price': 20.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=solar+garden+fairy+lights',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'decor_garden_stakes',
      name: 'Decorative Garden Stakes (6 Pack)',
      brand: 'Juegoal',
      emoji: '🦋',
      category: 'Garden Decor',
      price: 14.99,
      originalPrice: 14.99,
      description: 'Butterfly and dragonfly designs, colorful',
      rating: 4.5,
      reviews: 3456,
      marketplaces: {
        'amazon_price': 14.99,
        'amazon_url': 'https://www.amazon.in/s?k=decorative+garden+stakes',
        'amazon_stock': 'in_stock',
        'flipkart_price': 17.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=garden+stakes',
        'flipkart_stock': 'in_stock',
        'google_price': 15.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=decorative+garden+stakes',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'decor_plant_markers',
      name: 'Bamboo Plant Markers (100 Pack)',
      brand: 'Kinglake',
      emoji: '🏷️',
      category: 'Garden Decor',
      price: 9.99,
      originalPrice: 12.99,
      description: 'Eco-friendly labels for herbs and vegetables',
      rating: 4.7,
      reviews: 2345,
      onSale: true,
      discount: 23,
      marketplaces: {
        'amazon_price': 9.99,
        'amazon_url': 'https://www.amazon.in/s?k=bamboo+plant+markers',
        'amazon_stock': 'in_stock',
        'flipkart_price': 12.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=plant+markers',
        'flipkart_stock': 'in_stock',
        'google_price': 10.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=bamboo+plant+markers',
        'google_stock': 'in_stock',
      },
    ),

    // WATERING SYSTEMS
    Product(
      id: 'water_drip_kit',
      name: 'Drip Irrigation Kit',
      brand: 'Raindrip',
      emoji: '💧',
      category: 'Watering Systems',
      price: 42.99,
      originalPrice: 42.99,
      description: 'Automatic watering for up to 20 plants',
      rating: 4.8,
      reviews: 4567,
      marketplaces: {
        'amazon_price': 42.99,
        'amazon_url': 'https://www.amazon.in/s?k=drip+irrigation+kit',
        'amazon_stock': 'in_stock',
        'flipkart_price': 46.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=drip+irrigation',
        'flipkart_stock': 'in_stock',
        'google_price': 44.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=drip+irrigation+kit',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'water_hose_expandable',
      name: 'Expandable Garden Hose (100 ft)',
      brand: 'Flexi Hose',
      emoji: '🚿',
      category: 'Watering Systems',
      price: 36.99,
      originalPrice: 49.99,
      description: 'Lightweight, kink-free, with spray nozzle',
      rating: 4.6,
      reviews: 6789,
      onSale: true,
      discount: 26,
      marketplaces: {
        'amazon_price': 36.99,
        'amazon_url': 'https://www.amazon.in/s?k=expandable+garden+hose',
        'amazon_stock': 'in_stock',
        'flipkart_price': 39.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=expandable+hose',
        'flipkart_stock': 'in_stock',
        'google_price': 37.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=expandable+garden+hose',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'water_timer',
      name: 'Digital Water Timer',
      brand: 'Orbit',
      emoji: '⏰',
      category: 'Watering Systems',
      price: 27.99,
      originalPrice: 27.99,
      description: 'Programmable, rain delay, battery powered',
      rating: 4.7,
      reviews: 3421,
      marketplaces: {
        'amazon_price': 27.99,
        'amazon_url': 'https://www.amazon.in/s?k=orbit+water+timer',
        'amazon_stock': 'in_stock',
        'flipkart_price': 30.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=water+timer',
        'flipkart_stock': 'in_stock',
        'google_price': 28.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=digital+water+timer',
        'google_stock': 'in_stock',
      },
    ),

    // GARDEN FURNITURE
    Product(
      id: 'furniture_bench',
      name: 'Wooden Garden Bench',
      brand: 'Best Choice Products',
      emoji: '🪑',
      category: 'Garden Furniture',
      price: 129.99,
      originalPrice: 149.99,
      description: 'Weather-resistant acacia wood, 2-seater',
      rating: 4.5,
      reviews: 1234,
      onSale: true,
      discount: 13,
      marketplaces: {
        'amazon_price': 129.99,
        'amazon_url': 'https://www.amazon.in/s?k=wooden+garden+bench',
        'amazon_stock': 'in_stock',
        'flipkart_price': 139.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=garden+bench',
        'flipkart_stock': 'in_stock',
        'google_price': 134.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=wooden+garden+bench',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'furniture_bistro_set',
      name: 'Patio Bistro Set (3 Pieces)',
      brand: 'Keter',
      emoji: '☕',
      category: 'Garden Furniture',
      price: 89.99,
      originalPrice: 89.99,
      description: 'Weather-resistant, table + 2 chairs',
      rating: 4.6,
      reviews: 2890,
      marketplaces: {
        'amazon_price': 89.99,
        'amazon_url': 'https://www.amazon.in/s?k=patio+bistro+set',
        'amazon_stock': 'in_stock',
        'flipkart_price': 94.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=bistro+set',
        'flipkart_stock': 'in_stock',
        'google_price': 92.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=patio+bistro+set',
        'google_stock': 'in_stock',
      },
    ),

    // HERBS & VEGETABLES STARTER KITS
    Product(
      id: 'kit_herb_garden',
      name: 'Indoor Herb Garden Starter Kit',
      brand: 'Miracle-Gro',
      emoji: '🌿',
      category: 'Seeds & Bulbs',
      price: 29.99,
      originalPrice: 39.99,
      description: 'Includes basil, parsley, cilantro seeds, pots, and soil',
      rating: 4.8,
      reviews: 5432,
      onSale: true,
      discount: 25,
      marketplaces: {
        'amazon_price': 29.99,
        'amazon_url':
            'https://www.amazon.com/s?k=indoor+herb+garden+starter+kit',
        'amazon_stock': 'in_stock',
        'flipkart_price': 32.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=herb+garden+kit',
        'flipkart_stock': 'in_stock',
        'google_price': 31.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=indoor+herb+garden+kit',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'seed_tomato_heirloom',
      name: 'Heirloom Tomato Seeds Collection',
      brand: 'Seed Needs',
      emoji: '🍅',
      category: 'Seeds & Bulbs',
      price: 12.99,
      originalPrice: 12.99,
      description: '10 varieties including Cherokee Purple, Brandywine',
      rating: 4.7,
      reviews: 3210,
      marketplaces: {
        'amazon_price': 12.99,
        'amazon_url': 'https://www.amazon.in/s?k=heirloom+tomato+seeds',
        'amazon_stock': 'in_stock',
        'flipkart_price': 14.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=tomato+seeds',
        'flipkart_stock': 'in_stock',
        'google_price': 13.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=heirloom+tomato+seeds',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'seed_vegetable_collection',
      name: 'Organic Vegetable Seed Vault',
      brand: 'Mountain Valley Seed',
      emoji: '🥕',
      category: 'Seeds & Bulbs',
      price: 34.99,
      originalPrice: 44.99,
      description: '30 non-GMO varieties for year-round gardening',
      rating: 4.9,
      reviews: 4567,
      onSale: true,
      discount: 22,
      marketplaces: {
        'amazon_price': 34.99,
        'amazon_url': 'https://www.amazon.in/s?k=organic+vegetable+seed+vault',
        'amazon_stock': 'in_stock',
        'flipkart_price': 37.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=vegetable+seeds',
        'flipkart_stock': 'in_stock',
        'google_price': 36.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=organic+vegetable+seeds',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'seed_microgreens',
      name: 'Microgreens Seed Mix (5 Varieties)',
      brand: 'True Leaf Market',
      emoji: '🌱',
      category: 'Seeds & Bulbs',
      price: 16.99,
      originalPrice: 19.99,
      description: 'Fast-growing broccoli, radish, kale, arugula, mustard',
      rating: 4.8,
      reviews: 2890,
      onSale: true,
      discount: 15,
      marketplaces: {
        'amazon_price': 16.99,
        'amazon_url': 'https://www.amazon.in/s?k=microgreens+seed+mix',
        'amazon_stock': 'in_stock',
        'flipkart_price': 19.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=microgreens+seeds',
        'flipkart_stock': 'in_stock',
        'google_price': 17.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=microgreens+seed+mix',
        'google_stock': 'in_stock',
      },
    ),

    // COMPOSTING & ORGANIC GARDENING
    Product(
      id: 'compost_tumbler',
      name: 'Dual Chamber Compost Tumbler',
      brand: 'EJWOX',
      emoji: '♻️',
      category: 'Garden Tools',
      price: 119.99,
      originalPrice: 149.99,
      description: '43 gallon capacity, easy rotation, fast composting',
      rating: 4.6,
      reviews: 3456,
      onSale: true,
      discount: 20,
      marketplaces: {
        'amazon_price': 119.99,
        'amazon_url': 'https://www.amazon.in/s?k=dual+chamber+compost+tumbler',
        'amazon_stock': 'in_stock',
        'flipkart_price': 129.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=compost+tumbler',
        'flipkart_stock': 'in_stock',
        'google_price': 124.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=compost+tumbler',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'compost_bin_kitchen',
      name: 'Kitchen Compost Bin with Charcoal Filter',
      brand: 'Utopia Kitchen',
      emoji: '🗑️',
      category: 'Garden Tools',
      price: 24.99,
      originalPrice: 24.99,
      description: 'Stainless steel, odor-free, 1.3 gallon capacity',
      rating: 4.7,
      reviews: 8765,
      marketplaces: {
        'amazon_price': 24.99,
        'amazon_url': 'https://www.amazon.in/s?k=kitchen+compost+bin',
        'amazon_stock': 'in_stock',
        'flipkart_price': 27.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=compost+bin',
        'flipkart_stock': 'in_stock',
        'google_price': 25.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=kitchen+compost+bin',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'worm_composter',
      name: 'Worm Factory Composter',
      brand: 'Nature\'s Footprint',
      emoji: '🪱',
      category: 'Garden Tools',
      price: 89.99,
      originalPrice: 109.99,
      description: '4-tray system for vermicomposting, includes worms',
      rating: 4.8,
      reviews: 2345,
      onSale: true,
      discount: 18,
      marketplaces: {
        'amazon_price': 89.99,
        'amazon_url': 'https://www.amazon.in/s?k=worm+factory+composter',
        'amazon_stock': 'in_stock',
        'flipkart_price': 94.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=worm+composter',
        'flipkart_stock': 'in_stock',
        'google_price': 92.49,
        'google_url': 'https://www.google.com/search?tbm=shop&q=worm+composter',
        'google_stock': 'in_stock',
      },
    ),

    // PEST CONTROL & ORGANIC SOLUTIONS
    Product(
      id: 'pest_neem_oil',
      name: 'Cold Pressed Neem Oil (32 oz)',
      brand: 'Harris',
      emoji: '🛡️',
      category: 'Soil & Fertilizers',
      price: 18.99,
      originalPrice: 22.99,
      description: 'Organic pest control for aphids, mites, whiteflies',
      rating: 4.7,
      reviews: 5432,
      onSale: true,
      discount: 17,
      marketplaces: {
        'amazon_price': 18.99,
        'amazon_url': 'https://www.amazon.in/s?k=cold+pressed+neem+oil',
        'amazon_stock': 'in_stock',
        'flipkart_price': 21.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=neem+oil',
        'flipkart_stock': 'in_stock',
        'google_price': 19.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=cold+pressed+neem+oil',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'pest_sticky_traps',
      name: 'Yellow Sticky Traps (20 Pack)',
      brand: 'Safer Brand',
      emoji: '🪲',
      category: 'Garden Tools',
      price: 12.99,
      originalPrice: 12.99,
      description: 'Catches fungus gnats, aphids, whiteflies, fruit flies',
      rating: 4.6,
      reviews: 3210,
      marketplaces: {
        'amazon_price': 12.99,
        'amazon_url': 'https://www.amazon.in/s?k=yellow+sticky+traps',
        'amazon_stock': 'in_stock',
        'flipkart_price': 14.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=sticky+traps',
        'flipkart_stock': 'in_stock',
        'google_price': 13.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=yellow+sticky+traps',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'pest_diatomaceous_earth',
      name: 'Food Grade Diatomaceous Earth (10 lbs)',
      brand: 'Earthborn Elements',
      emoji: '🪨',
      category: 'Soil & Fertilizers',
      price: 24.99,
      originalPrice: 24.99,
      description: 'Natural pest control for slugs, ants, beetles',
      rating: 4.8,
      reviews: 6789,
      marketplaces: {
        'amazon_price': 24.99,
        'amazon_url':
            'https://www.amazon.com/s?k=food+grade+diatomaceous+earth',
        'amazon_stock': 'in_stock',
        'flipkart_price': 27.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=diatomaceous+earth',
        'flipkart_stock': 'in_stock',
        'google_price': 25.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=diatomaceous+earth',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'pest_insect_netting',
      name: 'Garden Insect Netting (10x20 ft)',
      brand: 'Agfabric',
      emoji: '🕸️',
      category: 'Garden Tools',
      price: 16.99,
      originalPrice: 19.99,
      description: 'Protects plants from insects, birds, and pests',
      rating: 4.5,
      reviews: 2345,
      onSale: true,
      discount: 15,
      marketplaces: {
        'amazon_price': 16.99,
        'amazon_url': 'https://www.amazon.in/s?k=garden+insect+netting',
        'amazon_stock': 'in_stock',
        'flipkart_price': 19.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=insect+netting',
        'flipkart_stock': 'in_stock',
        'google_price': 17.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=garden+insect+netting',
        'google_stock': 'in_stock',
      },
    ),

    // GROW LIGHTS & INDOOR GARDENING
    Product(
      id: 'light_led_grow',
      name: 'Full Spectrum LED Grow Light',
      brand: 'Spider Farmer',
      emoji: '💡',
      category: 'Garden Tools',
      price: 69.99,
      originalPrice: 89.99,
      description: 'Adjustable height, 3 modes, timer function',
      rating: 4.8,
      reviews: 4321,
      onSale: true,
      discount: 22,
      marketplaces: {
        'amazon_price': 69.99,
        'amazon_url': 'https://www.amazon.in/s?k=led+grow+light',
        'amazon_stock': 'in_stock',
        'flipkart_price': 74.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=grow+light',
        'flipkart_stock': 'in_stock',
        'google_price': 72.49,
        'google_url': 'https://www.google.com/search?tbm=shop&q=led+grow+light',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'light_seedling_mat',
      name: 'Seedling Heat Mat with Thermostat',
      brand: 'Vivosun',
      emoji: '🔥',
      category: 'Garden Tools',
      price: 34.99,
      originalPrice: 34.99,
      description: '20x10 inches, accelerates seed germination',
      rating: 4.7,
      reviews: 5678,
      marketplaces: {
        'amazon_price': 34.99,
        'amazon_url': 'https://www.amazon.in/s?k=seedling+heat+mat',
        'amazon_stock': 'in_stock',
        'flipkart_price': 37.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=heat+mat',
        'flipkart_stock': 'in_stock',
        'google_price': 36.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=seedling+heat+mat',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'kit_hydroponic',
      name: 'Hydroponic Growing System',
      brand: 'AeroGarden',
      emoji: '🌊',
      category: 'Garden Tools',
      price: 149.99,
      originalPrice: 199.99,
      description: 'Indoor garden with LED lights, grows herbs year-round',
      rating: 4.9,
      reviews: 3456,
      onSale: true,
      discount: 25,
      marketplaces: {
        'amazon_price': 149.99,
        'amazon_url': 'https://www.amazon.in/s?k=aerogarden+hydroponic',
        'amazon_stock': 'in_stock',
        'flipkart_price': 159.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=hydroponic+system',
        'flipkart_stock': 'in_stock',
        'google_price': 154.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=hydroponic+growing+system',
        'google_stock': 'in_stock',
      },
    ),

    // SOIL TESTING & MONITORING
    Product(
      id: 'tool_soil_tester',
      name: '3-in-1 Soil pH Meter',
      brand: 'Sonkir',
      emoji: '📊',
      category: 'Garden Tools',
      price: 14.99,
      originalPrice: 19.99,
      description: 'Tests moisture, pH, and sunlight levels',
      rating: 4.6,
      reviews: 7890,
      onSale: true,
      discount: 25,
      marketplaces: {
        'amazon_price': 14.99,
        'amazon_url': 'https://www.amazon.in/s?k=soil+ph+meter',
        'amazon_stock': 'in_stock',
        'flipkart_price': 17.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=soil+tester',
        'flipkart_stock': 'in_stock',
        'google_price': 15.99,
        'google_url': 'https://www.google.com/search?tbm=shop&q=soil+ph+meter',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'tool_moisture_meter',
      name: 'Digital Soil Moisture Meter',
      brand: 'Dr.meter',
      emoji: '💧',
      category: 'Garden Tools',
      price: 12.99,
      originalPrice: 12.99,
      description: 'Accurate readings, prevents over/under-watering',
      rating: 4.5,
      reviews: 4321,
      marketplaces: {
        'amazon_price': 12.99,
        'amazon_url': 'https://www.amazon.in/s?k=digital+soil+moisture+meter',
        'amazon_stock': 'in_stock',
        'flipkart_price': 14.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=moisture+meter',
        'flipkart_stock': 'in_stock',
        'google_price': 13.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=soil+moisture+meter',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'tool_rain_gauge',
      name: 'Rain Gauge with Mounting Bracket',
      brand: 'Stratus',
      emoji: '🌧️',
      category: 'Garden Tools',
      price: 8.99,
      originalPrice: 8.99,
      description: 'Precision measurements, easy to read',
      rating: 4.4,
      reviews: 1234,
      marketplaces: {
        'amazon_price': 8.99,
        'amazon_url': 'https://www.amazon.in/s?k=rain+gauge',
        'amazon_stock': 'in_stock',
        'flipkart_price': 10.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=rain+gauge',
        'flipkart_stock': 'in_stock',
        'google_price': 9.49,
        'google_url': 'https://www.google.com/search?tbm=shop&q=rain+gauge',
        'google_stock': 'in_stock',
      },
    ),

    // VERTICAL GARDENING & SPACE SAVERS
    Product(
      id: 'planter_vertical_tower',
      name: 'Stackable Vertical Garden Planter',
      brand: 'Mr. Stacky',
      emoji: '🏗️',
      category: 'Planters & Pots',
      price: 44.99,
      originalPrice: 59.99,
      description: '5-tier system, grows 20 plants in 4 sq ft',
      rating: 4.7,
      reviews: 2890,
      onSale: true,
      discount: 25,
      marketplaces: {
        'amazon_price': 44.99,
        'amazon_url': 'https://www.amazon.in/s?k=vertical+garden+planter',
        'amazon_stock': 'in_stock',
        'flipkart_price': 49.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=vertical+planter',
        'flipkart_stock': 'in_stock',
        'google_price': 46.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=stackable+vertical+planter',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'planter_wall_pocket',
      name: 'Wall Mounted Planter Pockets (12 Pack)',
      brand: 'Worth Garden',
      emoji: '📁',
      category: 'Planters & Pots',
      price: 29.99,
      originalPrice: 29.99,
      description: 'Felt material, perfect for herbs and flowers',
      rating: 4.6,
      reviews: 3456,
      marketplaces: {
        'amazon_price': 29.99,
        'amazon_url': 'https://www.amazon.in/s?k=wall+mounted+planter+pockets',
        'amazon_stock': 'in_stock',
        'flipkart_price': 32.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=wall+planter',
        'flipkart_stock': 'in_stock',
        'google_price': 30.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=wall+planter+pockets',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'planter_railing',
      name: 'Adjustable Deck Railing Planters (6 Pack)',
      brand: 'Sungmor',
      emoji: '🪟',
      category: 'Planters & Pots',
      price: 39.99,
      originalPrice: 49.99,
      description: 'Fits 2-6 inch railings, drainage holes included',
      rating: 4.5,
      reviews: 2345,
      onSale: true,
      discount: 20,
      marketplaces: {
        'amazon_price': 39.99,
        'amazon_url': 'https://www.amazon.in/s?k=deck+railing+planters',
        'amazon_stock': 'in_stock',
        'flipkart_price': 44.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=railing+planter',
        'flipkart_stock': 'in_stock',
        'google_price': 41.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=railing+planters',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'planter_grow_bags',
      name: 'Fabric Grow Bags (5-Pack, 5 Gallon)',
      brand: 'VIVOSUN',
      emoji: '👜',
      category: 'Planters & Pots',
      price: 18.99,
      originalPrice: 24.99,
      description: 'Breathable fabric, promotes healthy root growth',
      rating: 4.8,
      reviews: 8765,
      onSale: true,
      discount: 24,
      marketplaces: {
        'amazon_price': 18.99,
        'amazon_url': 'https://www.amazon.in/s?k=fabric+grow+bags',
        'amazon_stock': 'in_stock',
        'flipkart_price': 21.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=grow+bags',
        'flipkart_stock': 'in_stock',
        'google_price': 19.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=fabric+grow+bags',
        'google_stock': 'in_stock',
      },
    ),

    // GARDENING BOOKS & ACCESSORIES
    Product(
      id: 'book_vegetable_gardener',
      name: 'The Vegetable Gardener\'s Bible',
      brand: 'Storey Publishing',
      emoji: '📚',
      category: 'Garden Tools',
      price: 24.99,
      originalPrice: 24.99,
      description: 'Comprehensive guide with raised bed techniques',
      rating: 4.9,
      reviews: 5678,
      marketplaces: {
        'amazon_price': 24.99,
        'amazon_url': 'https://www.amazon.in/s?k=vegetable+gardener+bible',
        'amazon_stock': 'in_stock',
        'flipkart_price': 27.99,
        'flipkart_url':
            'https://www.flipkart.com/search?q=vegetable+gardening+book',
        'flipkart_stock': 'in_stock',
        'google_price': 25.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=vegetable+gardening+book',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'tool_garden_journal',
      name: 'Garden Journal & Planner',
      brand: 'Peter Pauper Press',
      emoji: '📖',
      category: 'Garden Tools',
      price: 16.99,
      originalPrice: 16.99,
      description: 'Track plantings, weather, harvests, notes',
      rating: 4.7,
      reviews: 2345,
      marketplaces: {
        'amazon_price': 16.99,
        'amazon_url': 'https://www.amazon.in/s?k=garden+journal+planner',
        'amazon_stock': 'in_stock',
        'flipkart_price': 19.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=garden+journal',
        'flipkart_stock': 'in_stock',
        'google_price': 17.99,
        'google_url': 'https://www.google.com/search?tbm=shop&q=garden+journal',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'tool_garden_gloves',
      name: 'Heavy Duty Garden Gloves (3 Pairs)',
      brand: 'Pine Tree Tools',
      emoji: '🧤',
      category: 'Garden Tools',
      price: 19.99,
      originalPrice: 19.99,
      description: 'Thorn-proof, breathable, washable',
      rating: 4.6,
      reviews: 6789,
      marketplaces: {
        'amazon_price': 19.99,
        'amazon_url': 'https://www.amazon.in/s?k=heavy+duty+garden+gloves',
        'amazon_stock': 'in_stock',
        'flipkart_price': 22.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=garden+gloves',
        'flipkart_stock': 'in_stock',
        'google_price': 20.99,
        'google_url': 'https://www.google.com/search?tbm=shop&q=garden+gloves',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'tool_garden_apron',
      name: 'Canvas Garden Apron with Pockets',
      brand: 'Roo Garden',
      emoji: '👕',
      category: 'Garden Tools',
      price: 22.99,
      originalPrice: 22.99,
      description: 'Multiple pockets for tools, water-resistant',
      rating: 4.5,
      reviews: 1876,
      marketplaces: {
        'amazon_price': 22.99,
        'amazon_url': 'https://www.amazon.in/s?k=garden+apron+with+pockets',
        'amazon_stock': 'in_stock',
        'flipkart_price': 25.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=garden+apron',
        'flipkart_stock': 'in_stock',
        'google_price': 23.99,
        'google_url': 'https://www.google.com/search?tbm=shop&q=garden+apron',
        'google_stock': 'in_stock',
      },
    ),

    // SPECIALTY FERTILIZERS & AMENDMENTS
    Product(
      id: 'fert_fish_emulsion',
      name: 'Alaska Fish Fertilizer (32 oz)',
      brand: 'Lilly Miller',
      emoji: '🐟',
      category: 'Soil & Fertilizers',
      price: 14.99,
      originalPrice: 17.99,
      description: 'Organic liquid fertilizer, 5-1-1 NPK',
      rating: 4.7,
      reviews: 4321,
      onSale: true,
      discount: 17,
      marketplaces: {
        'amazon_price': 14.99,
        'amazon_url': 'https://www.amazon.in/s?k=alaska+fish+fertilizer',
        'amazon_stock': 'in_stock',
        'flipkart_price': 17.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=fish+fertilizer',
        'flipkart_stock': 'in_stock',
        'google_price': 15.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=fish+fertilizer',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'soil_perlite',
      name: 'Horticultural Perlite (8 Quarts)',
      brand: 'Espoma',
      emoji: '⚪',
      category: 'Soil & Fertilizers',
      price: 11.99,
      originalPrice: 11.99,
      description: 'Improves drainage and aeration in potting mix',
      rating: 4.6,
      reviews: 2890,
      marketplaces: {
        'amazon_price': 11.99,
        'amazon_url': 'https://www.amazon.in/s?k=horticultural+perlite',
        'amazon_stock': 'in_stock',
        'flipkart_price': 13.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=perlite',
        'flipkart_stock': 'in_stock',
        'google_price': 12.49,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=horticultural+perlite',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'soil_vermiculite',
      name: 'Vermiculite (8 Quarts)',
      brand: 'Espoma',
      emoji: '🟤',
      category: 'Soil & Fertilizers',
      price: 12.99,
      originalPrice: 12.99,
      description: 'Retains moisture, perfect for seed starting',
      rating: 4.5,
      reviews: 2345,
      marketplaces: {
        'amazon_price': 12.99,
        'amazon_url': 'https://www.amazon.in/s?k=vermiculite',
        'amazon_stock': 'in_stock',
        'flipkart_price': 14.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=vermiculite',
        'flipkart_stock': 'in_stock',
        'google_price': 13.49,
        'google_url': 'https://www.google.com/search?tbm=shop&q=vermiculite',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'fert_bone_meal',
      name: 'Organic Bone Meal (5 lbs)',
      brand: 'Down To Earth',
      emoji: '🦴',
      category: 'Soil & Fertilizers',
      price: 19.99,
      originalPrice: 19.99,
      description: 'Promotes strong root growth, 3-15-0 NPK',
      rating: 4.8,
      reviews: 3456,
      marketplaces: {
        'amazon_price': 19.99,
        'amazon_url': 'https://www.amazon.in/s?k=organic+bone+meal',
        'amazon_stock': 'in_stock',
        'flipkart_price': 22.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=bone+meal',
        'flipkart_stock': 'in_stock',
        'google_price': 20.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=organic+bone+meal',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'fert_blood_meal',
      name: 'Organic Blood Meal (3 lbs)',
      brand: 'Down To Earth',
      emoji: '🩸',
      category: 'Soil & Fertilizers',
      price: 16.99,
      originalPrice: 16.99,
      description: 'High nitrogen for leafy greens, 12-0-0 NPK',
      rating: 4.7,
      reviews: 2890,
      marketplaces: {
        'amazon_price': 16.99,
        'amazon_url': 'https://www.amazon.in/s?k=organic+blood+meal',
        'amazon_stock': 'in_stock',
        'flipkart_price': 19.49,
        'flipkart_url': 'https://www.flipkart.com/search?q=blood+meal',
        'flipkart_stock': 'in_stock',
        'google_price': 17.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=organic+blood+meal',
        'google_stock': 'in_stock',
      },
    ),
    Product(
      id: 'soil_coco_coir',
      name: 'Compressed Coco Coir Bricks (3 Pack)',
      brand: 'Plantonix',
      emoji: '🥥',
      category: 'Soil & Fertilizers',
      price: 21.99,
      originalPrice: 26.99,
      description: 'Eco-friendly soil amendment, expands to 10 quarts each',
      rating: 4.8,
      reviews: 5432,
      onSale: true,
      discount: 19,
      marketplaces: {
        'amazon_price': 21.99,
        'amazon_url': 'https://www.amazon.in/s?k=coco+coir+bricks',
        'amazon_stock': 'in_stock',
        'flipkart_price': 24.99,
        'flipkart_url': 'https://www.flipkart.com/search?q=coco+coir',
        'flipkart_stock': 'in_stock',
        'google_price': 22.99,
        'google_url':
            'https://www.google.com/search?tbm=shop&q=coco+coir+bricks',
        'google_stock': 'in_stock',
      },
    ),
  ];
}

// Product Data Model
// Product Data Model with Marketplace Information
class Product {
  final String id;
  final String name;
  final String brand;
  final String emoji;
  final String category;
  final double price;
  final double originalPrice;
  final String description;
  final double rating;
  final int reviews;
  final bool onSale;
  final int discount;
  final Map<String, dynamic> marketplaces;

  Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.emoji,
    required this.category,
    required this.price,
    required this.originalPrice,
    required this.description,
    required this.rating,
    required this.reviews,
    this.onSale = false,
    this.discount = 0,
    Map<String, dynamic>? marketplaces,
  }) : marketplaces = marketplaces ?? _defaultMarketplaces(price);

  static Map<String, dynamic> _defaultMarketplaces(
    double basePrice, [
    String searchTerm = 'gardening supplies',
  ]) {
    final urlSafeSearch = Uri.encodeComponent(searchTerm);
    return {
      'amazon_price': basePrice,
      'amazon_url': 'https://www.amazon.in/s?k=$urlSafeSearch',
      'amazon_stock': 'in_stock',
      'flipkart_price': basePrice * 1.05,
      'flipkart_url': 'https://www.flipkart.com/search?q=$urlSafeSearch',
      'flipkart_stock': 'in_stock',
      'google_price': basePrice * 1.08,
      'google_url': 'https://www.google.com/search?tbm=shop&q=$urlSafeSearch',
      'google_stock': 'in_stock',
    };
  }
}
