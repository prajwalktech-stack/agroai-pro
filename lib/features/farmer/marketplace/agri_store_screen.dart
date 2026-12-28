// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '/app/app_routes.dart';
import 'data/catalog.dart';
import 'data/orders.dart';
import 'data/product_aggregator.dart';
import 'data/product_detail_screen.dart';
import 'data/wishlist.dart';
import '/widgets/shimmer.dart';
import 'dart:developer' as developer;
import '/services/translation/translation_mixin.dart';

class AgriStoreScreen extends StatefulWidget {
  const AgriStoreScreen({super.key});

  @override
  State<AgriStoreScreen> createState() => _AgriStoreScreenState();
}

class _AgriStoreScreenState extends State<AgriStoreScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late final TabController _tab;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 7, vsync: this);
    _searchController.addListener(() => setState(() {}));
    _preloadAgriStoreTranslations();
  }

  void _preloadAgriStoreTranslations() {
    preloadTranslations([
      // Screen title & main UI
      'Agri Store',
      'Agricultural Store',
      'Farm Store',
      'Marketplace',

      // Main actions
      'Wishlist',
      'Order history',
      'My Orders',
      'Cart',
      'Checkout',

      // Product categories
      'Pesticides',
      'Fertilizers',
      'Seeds',
      'Organic Protection',
      'Organic Nutrition',
      'Cattle Feed',
      'Tools & Machinery',
      'Organic Crop Protection',
      'Organic Crop Nutrition',
      'Tools and Machinery',

      // Search & navigation
      'Search products, brands, categories...',
      'Search',
      'Search products',
      'Search brands',
      'Search categories',
      'More',
      'Options',
      'Menu',

      // Banner & welcome
      'Welcome to Agri Store',
      'Quality products for modern farming',
      'Deals',
      'Offers',
      'Special Offers',
      'Limited Time Deals',

      // Section headers
      'Shop by Category',
      'All Categories',
      'Browse Categories',
      'Featured Products',
      'Best Sellers',
      'New Arrivals',
      'Popular Products',

      // Product count
      'products',
      'product',
      'items',
      'item',
      'Available',
      'In Stock',

      // Filter & sort
      'Filter',
      'Filters',
      'Sort',
      'Sort by',
      'Popularity',
      'Price Low to High',
      'Price High to Low',
      'Price: Low to High',
      'Price: High to Low',
      'Newest First',
      'Rating',
      'Best Rated',

      // Price & range
      'Price range',
      'Min Price',
      'Max Price',
      'Price',
      'From',
      'To',

      // Filter actions
      'Apply Filters',
      'Apply',
      'Clear',
      'Clear all',
      'Clear filters',
      'Reset',
      'Reset filters',

      // Empty states
      'No products found',
      'No products available',
      'No results',
      'Try adjusting your filters or search terms',
      'Check back later for new products',
      'No items to display',
      'Search returned no results',

      // Wishlist messages
      'Added to wishlist',
      'Removed from wishlist',
      'Wishlist feature coming soon',
      'Wishlist screen coming soon',
      'Save for later',
      'Saved',
      'Unsaved',

      // View actions
      'View',
      'View Details',
      'View Product',
      'View All',
      'Show More',
      'Show Less',

      // Product sources
      'e-NAM',
      'Amazon',
      'Flipkart',
      'AgriMarket',
      'BigHaat',
      'DeHaat',
      'Opening',
      'Saved to order history. Opening',
      'View Orders',

      // Stock status
      'Out of Stock',
      'In Stock',
      'Limited Stock',
      'Available',
      'Not Available',
      'Coming Soon',

      // Product actions
      'Buy on',
      'Buy Now',
      'Add to cart',
      'Add to Cart',
      'Purchase',
      'Order Now',
      'Shop Now',

      // Product badges
      'Bestseller',
      'Best Seller',
      'Top Rated',
      'Organic',
      'Certified Organic',
      'New',
      'Sale',
      'Discount',
      'Featured',

      // Order history
      'No orders yet',
      'Order Details',
      'Order Information',
      'Order Summary',
      'Order ID',
      'Product',
      'Brand',
      'Pack',
      'Package',
      'Size',
      'Quantity',
      'Amount',
      'Total',
      'Price',
      'Source',
      'Store',
      'Status',
      'Order Status',
      'Date',
      'Order Date',
      'Placed',
      'Delivered',
      'Processing',
      'Shipped',
      'Cancelled',
      'Close',
      'Dismiss',

      // Product details
      'Description',
      'Specifications',
      'Features',
      'Benefits',
      'Usage',
      'Instructions',
      'Ingredients',
      'Composition',

      // Units & measurements
      'kg',
      'gram',
      'liter',
      'ml',
      'piece',
      'pack',
      'box',
      'bag',
      'bottle',

      // Reviews & ratings
      'Reviews',
      'Rating',
      'Ratings',
      'Stars',
      'Customer Reviews',
      'No reviews yet',
      'Write a review',

      // Loading & errors
      'Loading...',
      'Please wait...',
      'Error loading products',
      'Failed to load',
      'Retry',
      'Try again',
      'Refresh',

      // Actions & buttons
      'Cancel',
      'Confirm',
      'OK',
      'Yes',
      'No',
      'Done',
      'Save',
      'Delete',
      'Remove',
      'Edit',
      'Update',

      // Messages & notifications
      'Success',
      'Error',
      'Warning',
      'Info',
      'Added successfully',
      'Removed successfully',
      'Updated successfully',
      'Deleted successfully',

      // Comparison
      'Compare',
      'Compare Products',
      'Add to Compare',
      'Remove from Compare',

      // Share & social
      'Share',
      'Share Product',
      'Share with Friends',
      'Copy Link',
      'Link Copied',

      // Help & support
      'Help',
      'Support',
      'Contact Us',
      'Customer Support',
      'FAQ',
      'Need Help?',

      // Additional features
      'Recommended',
      'Recommended for You',
      'Similar Products',
      'Related Products',
      'You may also like',
      'Frequently Bought Together',

      // Delivery & shipping
      'Delivery',
      'Shipping',
      'Free Delivery',
      'Fast Delivery',
      'Estimated Delivery',
      'Delivery Charges',

      // Payment
      'Payment',
      'Payment Method',
      'Cash on Delivery',
      'COD',
      'Online Payment',
      'Pay Now',

      // Offers & discounts
      'Offer',
      'Discount',
      'Save',
      'You Save',
      'Coupon',
      'Promo Code',
      'Apply Coupon',

      // Additional UI text
      'Back',
      'Next',
      'Previous',
      'Continue',
      'Skip',
      'Finish',
      'Submit',
    ]);
    debugPrint('✅ Agri Store Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tab.dispose();
    super.dispose();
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
              child: const Icon(Icons.store, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Text(tr('Agri Store')),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                tooltip: tr('Wishlist'),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(tr('Wishlist feature coming soon')),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.favorite_border),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.pink.shade600,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: const Text(
                    '0',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: tr('Order history'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.agriOrderHistory),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(108),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _SearchBar(controller: _searchController),
              ),
              const Divider(height: 1),
              TabBar(
                controller: _tab,
                isScrollable: true,
                tabs: [
                  Tab(
                    child: _TabWithIcon(
                      icon: Icons.bug_report,
                      label: tr('Pesticides'),
                      color: Colors.red.shade400,
                    ),
                  ),
                  Tab(
                    child: _TabWithIcon(
                      icon: Icons.grass,
                      label: tr('Fertilizers'),
                      color: Colors.brown.shade400,
                    ),
                  ),
                  Tab(
                    child: _TabWithIcon(
                      icon: Icons.spa,
                      label: tr('Seeds'),
                      color: Colors.green.shade400,
                    ),
                  ),
                  Tab(
                    child: _TabWithIcon(
                      icon: Icons.verified,
                      label: tr('Organic Protection'),
                      color: Colors.teal.shade400,
                    ),
                  ),
                  Tab(
                    child: _TabWithIcon(
                      icon: Icons.eco,
                      label: tr('Organic Nutrition'),
                      color: Colors.lightGreen.shade400,
                    ),
                  ),
                  Tab(
                    child: _TabWithIcon(
                      icon: Icons.pets,
                      label: tr('Cattle Feed'),
                      color: Colors.orange.shade400,
                    ),
                  ),
                  Tab(
                    child: _TabWithIcon(
                      icon: Icons.build,
                      label: tr('Tools & Machinery'),
                      color: Colors.blueGrey.shade400,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _StoreTab(
            category: 'Pesticides',
            queryListenable: _searchController,
            onCategoryTap: _animateToCategory,
          ),
          _StoreTab(
            category: 'Fertilizers',
            queryListenable: _searchController,
            onCategoryTap: _animateToCategory,
          ),
          _StoreTab(
            category: 'Seeds',
            queryListenable: _searchController,
            onCategoryTap: _animateToCategory,
          ),
          _StoreTab(
            category: 'Organic Crop Protection',
            queryListenable: _searchController,
            onCategoryTap: _animateToCategory,
          ),
          _StoreTab(
            category: 'Organic Crop Nutrition',
            queryListenable: _searchController,
            onCategoryTap: _animateToCategory,
          ),
          _StoreTab(
            category: 'Cattle Feed',
            queryListenable: _searchController,
            onCategoryTap: _animateToCategory,
          ),
          _StoreTab(
            category: 'Tools and Machinery',
            queryListenable: _searchController,
            onCategoryTap: _animateToCategory,
          ),
        ],
      ),
    );
  }

  void _animateToCategory(String category) {
    final tabs = const [
      'Pesticides',
      'Fertilizers',
      'Seeds',
      'Organic Crop Protection',
      'Organic Crop Nutrition',
      'Cattle Feed',
      'Tools and Machinery',
      // Product sources
      'e-NAM',
      'Amazon',
      'Flipkart',
      'AgriMarket',
      'BigHaat',
      'DeHaat',
    ];
    final index = tabs.indexOf(category);
    if (index != -1) {
      _tab.animateTo(index);
    }
  }
}

class _TabWithIcon extends StatelessWidget {
  const _TabWithIcon({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }
}

class _SearchBar extends StatefulWidget {
  const _SearchBar({this.controller});
  final TextEditingController? controller;

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Search products, brands, categories...',
      'More',
      'Order history',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: widget.controller,
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.search, color: Colors.green.shade600),
          hintText: tr('Search products, brands, categories...'),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: theme.colorScheme.surface,
          suffixIcon: widget.controller?.text.isNotEmpty == true
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => widget.controller?.clear(),
                )
              : PopupMenuButton<String>(
                  tooltip: tr('More'),
                  position: PopupMenuPosition.under,
                  onSelected: (v) {
                    if (v == 'orders') {
                      Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.agriOrderHistory);
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'orders',
                      child: Row(
                        children: [
                          const Icon(Icons.receipt_long_outlined),
                          const SizedBox(width: 12),
                          Text(tr('Order history')),
                        ],
                      ),
                    ),
                  ],
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: Icon(Icons.more_vert),
                  ),
                ),
        ),
      ),
    );
  }
}

class _StoreTab extends StatefulWidget {
  const _StoreTab({
    required this.category,
    this.queryListenable,
    this.onCategoryTap,
  });
  final String category;
  final TextEditingController? queryListenable;
  final ValueChanged<String>? onCategoryTap;
  @override
  State<_StoreTab> createState() => _StoreTabState();
}

class _StoreTabState extends State<_StoreTab> with TranslationMixin {
  Sort _sort = Sort.popularity;
  int? _min;
  int? _max;
  bool _loading = false;
  late final String _prefsKey;

  @override
  void initState() {
    super.initState();
    preloadTranslations(['Shop by Category', 'products']);
    _prefsKey = 'agri_store_filters_${widget.category.replaceAll(' ', '_')}';
    _restorePrefs();
  }

  Future<void> _restorePrefs() async {
    final sp = await SharedPreferences.getInstance();
    final data = sp.getStringList(_prefsKey);
    if (data != null && data.length == 3) {
      setState(() {
        _sort = Sort.values[int.tryParse(data[0]) ?? 0];
        _min = int.tryParse(data[1]);
        _max = (data[2].isEmpty) ? null : int.tryParse(data[2]);
      });
    }
  }

  Future<void> _savePrefs() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setStringList(_prefsKey, [
      _sort.index.toString(),
      _min?.toString() ?? '',
      _max?.toString() ?? '',
    ]);
  }

  Future<void> _openFilter() async {
    // Fixed slider range: ₹100 to ₹10,000+, where selecting max means "or more"
    const absoluteMin = 100 * 100; // paise
    const absoluteMax = 10000 * 100; // paise (10k)
    int initialMin = _min ?? absoluteMin;
    int initialMax = _max ?? absoluteMax;
    // Clamp any previous values into the fixed range
    if (initialMin < absoluteMin) initialMin = absoluteMin;
    if (initialMin > absoluteMax) initialMin = absoluteMax;
    if (initialMax < absoluteMin) initialMax = absoluteMin;
    if (initialMax > absoluteMax) initialMax = absoluteMax;
    final result = await showModalBottomSheet<_FilterResult>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _FilterSheet(
        initialSort: _sort,
        minPaise: initialMin,
        maxPaise: _max, // null means 10k+
        absoluteMin: absoluteMin,
        absoluteMax: absoluteMax,
      ),
    );
    if (result != null) {
      setState(() {
        _sort = result.sort;
        _min = result.minPaise;
        _max = result.maxPaise; // null => unbounded (10k+)
        _loading = true;
      });
      await _savePrefs();
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final query = widget.queryListenable?.text.trim();
    final products = CatalogService.instance.byCategorySorted(
      category,
      sort: _sort,
      minPaise: _min,
      maxPaise: _max,
      query: (query != null && query.isNotEmpty) ? query : null,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const _StoreBanner(),
        const SizedBox(height: 16),
        _SectionHeader(title: tr('Shop by Category')),
        const SizedBox(height: 12),
        _AllCategories(onTap: widget.onCategoryTap),
        const SizedBox(height: 20),
        _SectionHeader(
          title: category,
          subtitle: '${products.length} ${tr('products')}',
          onFilter: _openFilter,
        ),
        if (_sort != Sort.popularity || _min != null || _max != null) ...[
          const SizedBox(height: 8),
          _ActiveFiltersChips(
            sort: _sort,
            minPaise: _min,
            maxPaise: _max,
            onClear: () async {
              setState(() {
                _sort = Sort.popularity;
                _min = null;
                _max = null;
                _loading = true;
              });
              await _savePrefs();
              await Future<void>.delayed(const Duration(milliseconds: 350));
              if (!mounted) return;
              setState(() => _loading = false);
            },
          ),
        ],
        const SizedBox(height: 12),
        _ProductGrid(
          category: category,
          sort: _sort,
          minPaise: _min,
          maxPaise: _max,
          loading: _loading,
          query: query?.isEmpty == true ? null : query,
        ),
      ],
    );
  }

  // navigation handled by parent via onCategoryTap
}

class _StoreBanner extends StatefulWidget {
  const _StoreBanner();

  @override
  State<_StoreBanner> createState() => _StoreBannerState();
}

class _StoreBannerState extends State<_StoreBanner> with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Welcome to Agri Store',
      'Quality products for modern farming',
      'Deals',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade700, Colors.green.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.store, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Welcome to Agri Store'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr('Quality products for modern farming'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(Icons.local_offer, color: Colors.green.shade700, size: 24),
                const SizedBox(height: 4),
                Text(
                  tr('Deals'),
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFiltersChips extends StatefulWidget {
  const _ActiveFiltersChips({
    required this.sort,
    this.minPaise,
    this.maxPaise,
    required this.onClear,
  });
  final Sort sort;
  final int? minPaise;
  final int? maxPaise;
  final VoidCallback onClear;

  @override
  State<_ActiveFiltersChips> createState() => _ActiveFiltersChipsState();
}

class _ActiveFiltersChipsState extends State<_ActiveFiltersChips>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Price: Low to High',
      'Price: High to Low',
      'Clear all',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];

    if (widget.sort != Sort.popularity) {
      chips.add(
        Chip(
          avatar: const Icon(Icons.sort, size: 16),
          label: Text(
            widget.sort == Sort.priceLowToHigh
                ? tr('Price: Low to High')
                : tr('Price: High to Low'),
            style: const TextStyle(fontSize: 12),
          ),
          backgroundColor: Colors.blue.shade50,
        ),
      );
    }

    if (widget.minPaise != null || widget.maxPaise != null) {
      final min = widget.minPaise != null
          ? '₹${(widget.minPaise! / 100).toStringAsFixed(0)}'
          : '₹0';
      final max = widget.maxPaise != null
          ? '₹${(widget.maxPaise! / 100).toStringAsFixed(0)}'
          : '₹10k+';
      chips.add(
        Chip(
          avatar: const Icon(Icons.currency_rupee, size: 16),
          label: Text('$min - $max', style: const TextStyle(fontSize: 12)),
          backgroundColor: Colors.green.shade50,
        ),
      );
    }

    chips.add(
      ActionChip(
        avatar: const Icon(Icons.clear, size: 16),
        label: Text(tr('Clear all'), style: const TextStyle(fontSize: 12)),
        onPressed: widget.onClear,
      ),
    );

    return Wrap(spacing: 8, runSpacing: 8, children: chips);
  }
}

class _AllCategories extends StatelessWidget {
  const _AllCategories({this.onTap});
  final void Function(String label)? onTap;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.bug_report_outlined, 'Pesticides', Colors.red.shade400),
      (Icons.grass_outlined, 'Fertilizers', Colors.brown.shade400),
      (Icons.spa_outlined, 'Seeds', Colors.green.shade400),
      (
        Icons.verified_outlined,
        'Organic Crop\nProtection',
        Colors.teal.shade400,
      ),
      (
        Icons.eco_outlined,
        'Organic Crop\nNutrition',
        Colors.lightGreen.shade400,
      ),
      (Icons.pets_outlined, 'Cattle Feed', Colors.orange.shade400),
      (Icons.build_outlined, 'Tools and\nMachinery', Colors.blueGrey.shade400),
    ];
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: items
          .map(
            (e) => _CategoryChip(
              icon: e.$1,
              label: e.$2,
              color: e.$3,
              onTap: onTap,
            ),
          )
          .toList(),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final void Function(String label)? onTap;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onTap?.call(label.replaceAll('\n', ' ')),
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withValues(alpha: 0.7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 32),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 110,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatefulWidget {
  const _SectionHeader({required this.title, this.subtitle, this.onFilter});
  final String title;
  final String? subtitle;
  final VoidCallback? onFilter;

  @override
  State<_SectionHeader> createState() => _SectionHeaderState();
}

class _SectionHeaderState extends State<_SectionHeader> with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations(['Filter']);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          widget.title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 12),
        if (widget.subtitle != null)
          Text(
            widget.subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const Spacer(),
        TextButton.icon(
          onPressed: widget.onFilter,
          icon: const Icon(Icons.tune, size: 18),
          label: Text(tr('Filter')),
        ),
      ],
    );
  }
}

class _ProductGrid extends StatefulWidget {
  final String category;
  final Sort sort;
  final int? minPaise;
  final int? maxPaise;
  final bool loading;
  final String? query;
  const _ProductGrid({
    required this.category,
    this.sort = Sort.popularity,
    this.minPaise,
    this.maxPaise,
    this.loading = false,
    this.query,
  });

  @override
  State<_ProductGrid> createState() => _ProductGridState();
}

class _ProductGridState extends State<_ProductGrid> {
  late Future<List<AggregatedProduct>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void didUpdateWidget(_ProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != widget.category ||
        oldWidget.query != widget.query ||
        oldWidget.loading != widget.loading) {
      _loadProducts();
    }
  }

  void _loadProducts() {
    _productsFuture = ProductAggregatorService.instance.fetchProducts(
      category: widget.category,
      query: widget.query,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth >= 520;
        final three = c.maxWidth >= 900;
        final cross = three ? 3 : (two ? 2 : 1);

        if (widget.loading) {
          return GridView.count(
            crossAxisCount: cross,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            childAspectRatio: 0.68,
            children: List.generate(6, (i) => const _ProductCardSkeleton()),
          );
        }

        return FutureBuilder<List<AggregatedProduct>>(
          future: _productsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return GridView.count(
                crossAxisCount: cross,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                childAspectRatio: 0.68,
                children: List.generate(6, (i) => const _ProductCardSkeleton()),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return _EmptyProductState(query: widget.query);
            }

            final products = snapshot.data!;

            return GridView.count(
              crossAxisCount: cross,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              childAspectRatio: 0.68,
              children: [
                for (final p in products) _AggregatedProductCard(product: p),
              ],
            );
          },
        );
      },
    );
  }
}

class _EmptyProductState extends StatefulWidget {
  const _EmptyProductState({this.query});
  final String? query;

  @override
  State<_EmptyProductState> createState() => _EmptyProductStateState();
}

class _EmptyProductStateState extends State<_EmptyProductState>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'No products found',
      'No products available',
      'Try adjusting your filters or search terms',
      'Check back later for new products',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.5,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.query != null
                ? tr('No products found')
                : tr('No products available'),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.query != null
                ? tr('Try adjusting your filters or search terms')
                : tr('Check back later for new products'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ProductCardSkeleton extends StatelessWidget {
  const _ProductCardSkeleton();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Expanded(
              child: SkeletonBox(
                width: double.infinity,
                height: double.infinity,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
            SizedBox(height: 12),
            SkeletonBox(width: 140, height: 16),
            SizedBox(height: 6),
            SkeletonBox(width: 80, height: 12),
            SizedBox(height: 12),
            SkeletonBox(width: 60, height: 16),
            SizedBox(height: 6),
            SkeletonBox(width: 90, height: 12),
            SizedBox(height: 12),
            SkeletonBox(
              width: double.infinity,
              height: 40,
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
          ],
        ),
      ),
    );
  }
}

/// New card for aggregated products from multiple marketplaces
class _AggregatedProductCard extends StatefulWidget {
  const _AggregatedProductCard({required this.product});
  final AggregatedProduct product;

  @override
  State<_AggregatedProductCard> createState() => _AggregatedProductCardState();
}

class _AggregatedProductCardState extends State<_AggregatedProductCard>
    with TranslationMixin {
  bool _isWishlisted = false;

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Added to wishlist',
      'Removed from wishlist',
      'View',
      'Wishlist screen coming soon',
      'Opening',
      'Saved to order history. Opening',
      'View Orders',
      'Out of Stock',
      'Buy on',
    ]);
    _checkWishlistStatus();
  }

  Future<void> _checkWishlistStatus() async {
    final isInWishlist = await WishlistRepository.instance.contains(
      widget.product.id,
    );
    if (mounted) {
      setState(() {
        _isWishlisted = isInWishlist;
      });
    }
  }

  Future<void> _toggleWishlist() async {
    final newStatus = await WishlistRepository.instance.toggle(widget.product);
    if (mounted) {
      setState(() {
        _isWishlisted = newStatus;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus ? tr('Added to wishlist') : tr('Removed from wishlist'),
          ),
          duration: const Duration(seconds: 1),
          action: SnackBarAction(
            label: tr('View'),
            onPressed: () {
              // Navigate to wishlist screen
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(tr('Wishlist screen coming soon'))),
              );
            },
          ),
        ),
      );
    }
  }

  Future<void> _openProductUrl() async {
    final url = widget.product.productUrl;
    final product = widget.product;

    // Add to order history
    try {
      final repo = OrdersRepository.instance;
      final now = DateTime.now();
      final order = Order(
        id: 'AG${now.millisecondsSinceEpoch}',
        placedAt: now,
        items: [OrderItem.fromProduct(product, qty: 1)],
        totalPaise: product.pricePaise,
        status: 'Opened in ${product.sourceName}',
      );
      final current = await repo.load();
      await repo.save([order, ...current]);
      developer.log('✅ Added to order history: ${product.title}');
    } catch (e) {
      developer.log('❌ Error saving to order history: $e');
    }

    // Open product URL
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        developer.log('🔗 Opened: $url');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${tr('Opening')} ${tr(product.sourceName)}...'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        throw 'Could not launch $url';
      }
    } catch (e) {
      developer.log('❌ Error opening URL: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${tr('Saved to order history. Opening')} ${tr(widget.product.sourceName)}...',
          ),
          action: SnackBarAction(
            label: tr('View Orders'),
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.agriOrderHistory);
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = widget.product;

    // Determine colors based on source
    Color sourceColor;
    switch (product.source) {
      case ProductSource.enam:
        sourceColor = Colors.orange.shade700; // Government
        break;
      case ProductSource.amazon:
        sourceColor = Colors.orange.shade600;
        break;
      case ProductSource.flipkart:
        sourceColor = Colors.yellow.shade700;
        break;
      case ProductSource.agrimarket:
        sourceColor = Colors.green.shade600;
        break;
      case ProductSource.bighaat:
        sourceColor = Colors.blue.shade600;
        break;
      case ProductSource.dehaat:
        sourceColor = Colors.teal.shade600;
        break;
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .3),
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => ProductDetailScreen(product: product),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        // Product Image or fallback
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child:
                              product.imageUrl.isNotEmpty &&
                                  product.imageUrl.startsWith('http')
                              ? Image.network(
                                  product.imageUrl,
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                  loadingBuilder:
                                      (context, child, loadingProgress) {
                                        if (loadingProgress == null) {
                                          return child;
                                        }
                                        return Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                theme
                                                    .colorScheme
                                                    .surfaceContainerHighest,
                                                theme
                                                    .colorScheme
                                                    .surfaceContainer,
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                          ),
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              value:
                                                  loadingProgress
                                                          .expectedTotalBytes !=
                                                      null
                                                  ? loadingProgress
                                                            .cumulativeBytesLoaded /
                                                        loadingProgress
                                                            .expectedTotalBytes!
                                                  : null,
                                            ),
                                          ),
                                        );
                                      },
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            theme
                                                .colorScheme
                                                .surfaceContainerHighest,
                                            theme.colorScheme.surfaceContainer,
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.inventory_2_outlined,
                                          size: 48,
                                        ),
                                      ),
                                    );
                                  },
                                )
                              : Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        theme
                                            .colorScheme
                                            .surfaceContainerHighest,
                                        theme.colorScheme.surfaceContainer,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.inventory_2_outlined,
                                      size: 48,
                                    ),
                                  ),
                                ),
                        ),
                        // Stock status badge
                        if (!product.inStock)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.shade600,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                tr('Out of Stock'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        // Discount badge
                        if (product.discount != null && product.inStock)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade600,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.green.withValues(alpha: 0.3),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.local_offer,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    product.discount!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // Marketplace source badge (bottom right of image)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: _openProductUrl,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: sourceColor,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: sourceColor.withValues(alpha: 0.4),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    product.sourceIcon,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    tr(product.sourceName),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.open_in_new,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    product.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'by ${product.brand}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (product.rating > 0) ...[
                        const Icon(Icons.star, size: 12, color: Colors.amber),
                        const SizedBox(width: 2),
                        Text(
                          product.rating.toStringAsFixed(1),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (product.reviewCount > 0) ...[
                          const SizedBox(width: 2),
                          Text(
                            '(${product.reviewCount})',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        product.priceLabel,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          product.pack,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: sourceColor),
                            foregroundColor: sourceColor,
                          ),
                          icon: Icon(
                            Icons.shopping_bag_outlined,
                            size: 18,
                            color: sourceColor,
                          ),
                          label: Text(
                            '${tr('Buy on')} ${tr(product.sourceName)}',
                          ),
                          onPressed: product.inStock ? _openProductUrl : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: Icon(
                  _isWishlisted ? Icons.favorite : Icons.favorite_border,
                  color: _isWishlisted ? Colors.red : Colors.grey,
                ),
                onPressed: _toggleWishlist,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends StatefulWidget {
  const _ProductCard({required this.product});
  final Product product;

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> with TranslationMixin {
  bool _isWishlisted = false;

  @override
  void initState() {
    super.initState();
    preloadTranslations(['Bestseller', 'Organic', 'Add to cart']);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = widget.product;
    // Determine badge based on popularity
    final isBestseller = product.popularity >= 80;
    final isOrganic = product.category.toLowerCase().contains('organic');

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .3),
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              theme.colorScheme.surfaceContainerHighest,
                              theme.colorScheme.surfaceContainer,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Icon(Icons.inventory_2_outlined, size: 48),
                        ),
                      ),
                      if (isBestseller || isOrganic)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isBestseller
                                  ? Colors.orange.shade600
                                  : Colors.green.shade600,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      (isBestseller
                                              ? Colors.orange
                                              : Colors.green)
                                          .withValues(alpha: 0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isBestseller ? Icons.star : Icons.eco,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isBestseller
                                      ? tr('Bestseller')
                                      : tr('Organic'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  product.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'by ${product.brand}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.star, size: 12, color: Colors.amber),
                    const SizedBox(width: 2),
                    Text(
                      '4.${(product.popularity / 20).floor()}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      product.priceLabel,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        product.pack,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(
                          Icons.shopping_cart_outlined,
                          size: 18,
                        ),
                        label: Text(tr('Add to cart')),
                        onPressed: () async {
                          final repo = OrdersRepository.instance;
                          final now = DateTime.now();
                          final order = Order(
                            id: 'AG${now.millisecondsSinceEpoch}',
                            placedAt: now,
                            items: [OrderItem(productId: product.id, qty: 1)],
                            totalPaise: product.pricePaise,
                            status: 'Paid',
                          );
                          final current = await repo.load();
                          await repo.save([order, ...current]);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(tr('Add to cart')),
                              backgroundColor: Colors.green.shade600,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: Icon(
                _isWishlisted ? Icons.favorite : Icons.favorite_border,
                color: _isWishlisted ? Colors.red : Colors.grey,
              ),
              onPressed: () {
                setState(() {
                  _isWishlisted = !_isWishlisted;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _isWishlisted
                          ? 'Added to wishlist'
                          : 'Removed from wishlist',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                elevation: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AgriOrderHistoryScreen extends StatefulWidget {
  const AgriOrderHistoryScreen({super.key});
  @override
  State<AgriOrderHistoryScreen> createState() => _AgriOrderHistoryScreenState();
}

class _AgriOrderHistoryScreenState extends State<AgriOrderHistoryScreen>
    with TranslationMixin {
  late Future<List<Order>> _ordersF;

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Order history',
      'Clear',
      'No orders yet',
      'Order Details',
      'Order ID',
      'Product',
      'Brand',
      'Pack',
      'Amount',
      'Source',
      'Status',
      'Date',
      'Close',
    ]);
    _ordersF = OrdersRepository.instance.load();
  }

  Future<void> _refresh() async {
    setState(() {
      _ordersF = OrdersRepository.instance.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Order history')),
        actions: [
          IconButton(
            tooltip: tr('Clear'),
            onPressed: () async {
              await OrdersRepository.instance.clear();
              if (!mounted) return;
              await _refresh();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Order>>(
          future: _ordersF,
          builder: (context, snap) {
            if (!snap.hasData) {
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, _) => const _OrderSkeleton(),
                itemCount: 6,
              );
            }
            final orders = snap.data!;
            if (orders.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 64,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 8),
                    Text(tr('No orders yet')),
                  ],
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemCount: orders.length,
              itemBuilder: (context, i) {
                final o = orders[i];
                final date =
                    '${o.placedAt.day.toString().padLeft(2, '0')} ${_month(o.placedAt.month)} ${o.placedAt.year}';
                final time =
                    '${o.placedAt.hour.toString().padLeft(2, '0')}:${o.placedAt.minute.toString().padLeft(2, '0')}';
                final amt = '₹${(o.totalPaise / 100).toStringAsFixed(0)}';

                // Get product details from order item
                final firstItem = o.items.first;
                final productTitle = firstItem.productTitle ?? 'Product';
                final productBrand = firstItem.productBrand ?? '';
                final productPack = firstItem.productPack ?? '';
                final productSource = firstItem.productSource ?? 'Store';

                return Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              theme.colorScheme.surfaceContainerHighest,
                              theme.colorScheme.surfaceContainer,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              productTitle,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (productBrand.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'by $productBrand${productPack.isNotEmpty ? " • $productPack" : ""}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text(
                              '$date at $time',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              children: [
                                _Chip(text: amt),
                                _Chip(text: productSource),
                                _Chip(text: o.status),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          // Show order details dialog
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(tr('Order Details')),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${tr('Order ID')}: ${o.id}'),
                                  const SizedBox(height: 8),
                                  Text('${tr('Product')}: $productTitle'),
                                  if (productBrand.isNotEmpty)
                                    Text('${tr('Brand')}: $productBrand'),
                                  if (productPack.isNotEmpty)
                                    Text('${tr('Pack')}: $productPack'),
                                  const SizedBox(height: 8),
                                  Text('${tr('Amount')}: $amt'),
                                  Text('${tr('Source')}: $productSource'),
                                  Text('${tr('Status')}: ${o.status}'),
                                  const SizedBox(height: 8),
                                  Text('${tr('Date')}: $date at $time'),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(tr('Close')),
                                ),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(Icons.info_outline),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  String _month(int m) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[m - 1];
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text});
  final String text;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}

class _OrderSkeleton extends StatelessWidget {
  const _OrderSkeleton();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: const [
          SkeletonBox(
            width: 56,
            height: 56,
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 160, height: 14),
                SizedBox(height: 8),
                SkeletonBox(width: 200, height: 12),
                SizedBox(height: 8),
                Row(
                  children: [
                    SkeletonBox(
                      width: 60,
                      height: 22,
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    SizedBox(width: 6),
                    SkeletonBox(
                      width: 70,
                      height: 22,
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 8),
          SkeletonBox(
            width: 24,
            height: 24,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ],
      ),
    );
  }
}

class _FilterResult {
  final Sort sort;
  final int minPaise;
  final int? maxPaise; // null means 10k+
  const _FilterResult({
    required this.sort,
    required this.minPaise,
    required this.maxPaise,
  });

  String tr(String text) => text;
}

class _FilterSheet extends StatefulWidget {
  final Sort initialSort;
  final int minPaise;
  final int? maxPaise; // null => 10k+
  final int absoluteMin;
  final int absoluteMax;
  const _FilterSheet({
    required this.initialSort,
    required this.minPaise,
    required this.maxPaise,
    required this.absoluteMin,
    required this.absoluteMax,
  });
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> with TranslationMixin {
  late Sort _sort = widget.initialSort;
  late RangeValues _range = RangeValues(
    widget.minPaise.toDouble(),
    (widget.maxPaise ?? widget.absoluteMax).toDouble(),
  );

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Sort by',
      'Popularity',
      'Price Low to High',
      'Price High to Low',
      'Price range',
      'Apply Filters',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    String formatPrice(int p) => '₹${(p / 100).toStringAsFixed(0)}';
    bool isAtMax() => _range.end.toInt() >= widget.absoluteMax;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: 16 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(tr('Sort by'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final s in Sort.values)
                ChoiceChip(
                  label: Text(
                    s == Sort.popularity
                        ? tr('Popularity')
                        : (s == Sort.priceLowToHigh
                              ? tr('Price Low to High')
                              : tr('Price High to Low')),
                  ),
                  selected: _sort == s,
                  onSelected: (_) => setState(() => _sort = s),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            tr('Price range'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatPrice(_range.start.toInt())),
              Text(
                isAtMax()
                    ? '${formatPrice(widget.absoluteMax)}+'
                    : formatPrice(_range.end.toInt()),
              ),
            ],
          ),
          RangeSlider(
            min: widget.absoluteMin.toDouble(),
            max: widget.absoluteMax.toDouble(),
            values: _range,
            labels: RangeLabels(
              formatPrice(_range.start.toInt()),
              isAtMax()
                  ? '${formatPrice(widget.absoluteMax)}+'
                  : formatPrice(_range.end.toInt()),
            ),
            onChanged: (v) => setState(() => _range = v),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  _FilterResult(
                    sort: _sort,
                    minPaise: _range.start.toInt(),
                    maxPaise: isAtMax() ? null : _range.end.toInt(),
                  ),
                );
              },
              child: Text(tr('Apply Filters')),
            ),
          ),
        ],
      ),
    );
  }
}
