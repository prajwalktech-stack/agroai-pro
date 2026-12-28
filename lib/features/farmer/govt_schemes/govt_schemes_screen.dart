// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agroai_pro/features/farmer/govt_schemes/data/govt_resources.dart';
import '../../../services/translation/translation_mixin.dart';

class GovtSchemesScreen extends StatefulWidget {
  const GovtSchemesScreen({super.key});

  @override
  State<GovtSchemesScreen> createState() => _GovtSchemesScreenState();
}

class _GovtSchemesScreenState extends State<GovtSchemesScreen>
    with TranslationMixin {
  final Set<String> _favorites = <String>{};
  bool _loaded = false;
  final _provider = const GovtResourcesProvider();

  @override
  void initState() {
    super.initState();
    _preloadGovtSchemesTranslations();
    _loadFavorites();
  }

  void _preloadGovtSchemesTranslations() {
    preloadTranslations([
      // Screen title & tabs
      'Government Resources',
      'Schemes',
      'Facilities',
      'Machinery',
      'Tech',
      'Links',

      // Common UI elements
      'Favorites',
      'Cannot open link',
      'Central',
      'Search schemes...',
      'Search facilities...',
      'Search machinery...',
      'Search technologies...',
      'Search links...',

      // Empty states
      'No schemes found',
      'Try adjusting your search or filters',
      'No schemes available',
      'No facilities found',
      'No machinery found',
      'No technologies found',
      'No links found',

      // Favorites actions
      'Remove favorite',
      'Add to favorites',
      'Bookmark added',
      'Bookmark removed',

      // Card actions
      'Open Portal',
      'View Details',
      'Learn More',
      'Visit Website',
      'Apply Now',
      'Download',

      // Stats banner
      'Government Schemes',
      'Total',
      'Saved',
      'Available',
      'Active',

      // State resources
      'Choose your state:',
      'Select state',
      'State Resources (quick find)',
      'Search State Agri Dept',
      'Schemes in',
      'Tip: Use the buttons above to quickly find official portals and state-specific schemes.',
      'Popular State Portals',
      'Government Facilities & Resources',

      // Links section
      'Central Government Portals',
      'Quick Searches',
      'Useful Links',
      'External Resources',

      // Filter tags - Machinery
      'irrigation',
      'postharvest',
      'power',
      'energy',
      'tillage',
      'harvesting',
      'sowing',
      'spraying',

      // Filter tags - Technology
      'drones',
      'sensors',
      'remote-sensing',
      'weather',
      'protected',
      'precision',
      'automation',
      'IoT',
      'AI',
      'satellite',

      // All 28 Indian states
      'Andhra Pradesh',
      'Arunachal Pradesh',
      'Assam',
      'Bihar',
      'Chhattisgarh',
      'Goa',
      'Gujarat',
      'Haryana',
      'Himachal Pradesh',
      'Jharkhand',
      'Karnataka',
      'Kerala',
      'Madhya Pradesh',
      'Maharashtra',
      'Manipur',
      'Meghalaya',
      'Mizoram',
      'Nagaland',
      'Odisha',
      'Punjab',
      'Rajasthan',
      'Sikkim',
      'Tamil Nadu',
      'Telangana',
      'Tripura',
      'Uttar Pradesh',
      'Uttarakhand',
      'West Bengal',

      // Union Territories
      'Andaman and Nicobar Islands',
      'Chandigarh',
      'Dadra and Nagar Haveli and Daman and Diu',
      'Delhi',
      'Jammu and Kashmir',
      'Ladakh',
      'Lakshadweep',
      'Puducherry',

      // Scheme categories
      'Agricultural Insurance',
      'Crop Insurance',
      'Financial Assistance',
      'Subsidies',
      'Loans',
      'Credit',
      'Market Access',
      'Training Programs',
      'Capacity Building',
      'Infrastructure',
      'Technology Adoption',
      'Organic Farming',
      'Horticulture',
      'Animal Husbandry',
      'Fisheries',
      'Dairy',

      // Facility types
      'Cold Storage',
      'Warehousing',
      'Processing Units',
      'Testing Labs',
      'Research Centers',
      'Training Centers',
      'Demonstration Farms',
      'Seed Banks',
      'Soil Testing',
      'Water Testing',

      // Machinery categories
      'Tractors',
      'Tillers',
      'Harvesters',
      'Combine Harvesters',
      'Seeders',
      'Planters',
      'Sprayers',
      'Irrigation Equipment',
      'Pumps',
      'Drip Systems',
      'Sprinkler Systems',
      'Threshers',
      'Power Weeders',
      'Cultivators',

      // Technology types
      'Precision Agriculture',
      'Smart Farming',
      'Agricultural Drones',
      'Soil Sensors',
      'Weather Stations',
      'Remote Sensing',
      'Satellite Imagery',
      'IoT Devices',
      'AI Solutions',
      'Automated Systems',
      'Protected Cultivation',
      'Greenhouse Technology',
      'Hydroponics',
      'Vertical Farming',

      // Search & filter
      'Search',
      'Filter',
      'Sort by',
      'Clear filters',
      'Apply filters',
      'All categories',
      'Reset',
      'Showing',
      'results',
      'of',

      // Status indicators
      'Active scheme',
      'Upcoming',
      'Expired',
      'New',
      'Updated',
      'Popular',
      'Trending',
      'Recommended',

      // Scheme details
      'Eligibility',
      'Benefits',
      'How to Apply',
      'Required Documents',
      'Application Process',
      'Deadline',
      'Last Date',
      'Contact',
      'Helpline',
      'More Information',

      // Financial terms
      'Subsidy Amount',
      'Loan Amount',
      'Interest Rate',
      'Tenure',
      'Premium',
      'Coverage',
      'Maximum Benefit',
      'Minimum Benefit',

      // Application status
      'Applied',
      'Pending',
      'Approved',
      'Rejected',
      'Under Review',
      'Completed',

      // Common scheme names
      'PM-KISAN',
      'PMFBY',
      'Pradhan Mantri Fasal Bima Yojana',
      'Kisan Credit Card',
      'KCC',
      'Soil Health Card',
      'Paramparagat Krishi Vikas Yojana',
      'PKVY',
      'National Mission on Sustainable Agriculture',
      'NMSA',
      'Rashtriya Krishi Vikas Yojana',
      'RKVY',
      'National Food Security Mission',
      'NFSM',
      'Sub-Mission on Agricultural Mechanization',
      'SMAM',
      'Pradhan Mantri Krishi Sinchai Yojana',
      'PMKSY',
      'Micro Irrigation',
      'Per Drop More Crop',

      // Portal names
      'Ministry of Agriculture',
      'Department of Agriculture',
      'APMC',
      'Mandi Board',
      'Agricultural Marketing Board',
      'Krishi Vigyan Kendra',
      'KVK',
      'Indian Council of Agricultural Research',
      'ICAR',
      'National Bank for Agriculture and Rural Development',
      'NABARD',

      // Actions & buttons
      'View All',
      'Show More',
      'Show Less',
      'Expand',
      'Collapse',
      'Share',
      'Copy Link',
      'Download PDF',
      'Print',
      'Refresh',
      'Reload',
      'Back',
      'Next',
      'Previous',
      'Close',
      'Cancel',
      'Confirm',
      'Submit',
      'Save',

      // Messages
      'Loading...',
      'Please wait...',
      'Fetching data...',
      'No internet connection',
      'Connection error',
      'Failed to load',
      'Try again',
      'Retry',
      'Success',
      'Error',
      'Warning',
      'Information',

      // Time indicators
      'Today',
      'Yesterday',
      'Last week',
      'Last month',
      'Recent',
      'New updates',
      'Just now',
      'minutes ago',
      'hours ago',
      'days ago',

      // Help & support
      'Need help?',
      'Contact support',
      'FAQs',
      'User guide',
      'Tutorial',
      'Feedback',
      'Report issue',
      'Rate this resource',

      // Additional features
      'Compare',
      'Compare schemes',
      'Add to compare',
      'Remove from compare',
      'Notify me',
      'Set reminder',
      'Subscribe',
      'Unsubscribe',

      // Section headers
      'Featured Schemes',
      'Latest Updates',
      'Recommended for You',
      'State Schemes',
      'Central Schemes',
      'Banking Services',
      'Insurance Services',
      'Market Information',
      'Technical Support',

      // Additional tags
      'organic',
      'horticulture',
      'livestock',
      'fisheries',
      'dairy',
      'poultry',
      'apiculture',
      'sericulture',
      'floriculture',
      'mushroom',
      'spices',
      'plantation',
      'forestry',
      'agroforestry',

      // Equipment details
      'Specifications',
      'Features',
      'Price Range',
      'Subsidy Available',
      'Manufacturer',
      'Distributor',
      'Warranty',
      'Maintenance',
      'Spare Parts',

      // Technology details
      'Implementation',
      'Cost',
      'ROI',
      'Return on Investment',
      'Payback Period',
      'Technical Requirements',
      'Training Required',
      'Support Available',
      'Success Stories',
      'Case Studies',

      // Additional UI text
      'Swipe to see more',
      'Tap to view details',
      'Pull to refresh',
      'No data available',
      'Coming soon',
      'Under maintenance',
      'Last updated on',
      'Updated',
      'ago',
      'Version',

      // Additional search terms
      'All states',
      'All categories',
      'All tags',
      'Custom search',
      'Advanced search',
      'Quick filters',
      'Save search',
      'Recent searches',
      'Clear history',

      // Notifications
      'New scheme available',
      'Application deadline approaching',
      'Status updated',
      'Document uploaded',
      'Verification pending',
      'Payment received',
      'Benefits disbursed',
    ]);
    debugPrint('✅ Government Schemes Screen: All translations preloaded');
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_PrefsKeys.favorites) ?? <String>[];
    setState(() {
      _favorites
        ..clear()
        ..addAll(list);
      _loaded = true;
    });
  }

  Future<void> _toggleFavorite(String id) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_favorites.contains(id)) {
        _favorites.remove(id);
      } else {
        _favorites.add(id);
      }
    });
    await prefs.setStringList(_PrefsKeys.favorites, _favorites.toList());
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Government Resources')),
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: Colors.white,
            tabs: [
              Tab(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: .2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.account_balance_wallet, size: 20),
                ),
                text: tr('Schemes'),
              ),
              Tab(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: .2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.business, size: 20),
                ),
                text: tr('Facilities'),
              ),
              Tab(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: .2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.precision_manufacturing, size: 20),
                ),
                text: tr('Machinery'),
              ),
              Tab(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: .2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.rocket_launch, size: 20),
                ),
                text: tr('Tech'),
              ),
              Tab(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: .2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.link, size: 20),
                ),
                text: tr('Links'),
              ),
            ],
          ),
        ),
        body: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _SchemesTab(
                    favorites: _favorites,
                    onToggleFavorite: _toggleFavorite,
                    provider: _provider,
                  ),
                  _FacilitiesTab(
                    favorites: _favorites,
                    onToggleFavorite: _toggleFavorite,
                    provider: _provider,
                  ),
                  _MachineryTab(
                    favorites: _favorites,
                    onToggleFavorite: _toggleFavorite,
                    provider: _provider,
                  ),
                  _TechTab(
                    favorites: _favorites,
                    onToggleFavorite: _toggleFavorite,
                    provider: _provider,
                  ),
                  _LinksTab(
                    favorites: _favorites,
                    onToggleFavorite: _toggleFavorite,
                    provider: _provider,
                  ),
                ],
              ),
      ),
    );
  }
}

class _LinksTab extends StatefulWidget {
  final Set<String> favorites;
  final Future<void> Function(String id) onToggleFavorite;
  final GovtResourcesProvider provider;
  const _LinksTab({
    required this.favorites,
    required this.onToggleFavorite,
    required this.provider,
  });
  @override
  State<_LinksTab> createState() => _LinksTabState();
}

class _LinksTabState extends State<_LinksTab> with TranslationMixin {
  String _query = '';
  bool _favoritesOnly = false;
  List<_ItemCardData> get _centralLinks =>
      _mapItems(widget.provider.centralLinks());
  List<_ItemCardData> get _quickSearches =>
      _mapItems(widget.provider.quickSearches());

  Iterable<_ItemCardData> _applyFilters(Iterable<_ItemCardData> src) {
    final q = _query.trim().toLowerCase();
    return src.where((e) {
      final matchesQuery =
          q.isEmpty ||
          e.title.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q);
      final matchesFav = !_favoritesOnly || widget.favorites.contains(e.id);
      return matchesQuery && matchesFav;
    });
  }

  @override
  Widget build(BuildContext context) {
    final central = _applyFilters(_centralLinks).toList();
    final searches = _applyFilters(_quickSearches).toList();
    return ListView(
      children: [
        _SearchAndChips(
          placeholder: tr('Search links...'),
          onChanged: (v) => setState(() => _query = v),
          chips: [
            FilterChip(
              label: Text(tr('Favorites')),
              selected: _favoritesOnly,
              onSelected: (v) => setState(() => _favoritesOnly = v),
            ),
          ],
        ),
        _Section(
          title: tr('Central Government Portals'),
          children: [
            for (final it in central)
              _ItemCard(
                data: it,
                isFavorite: widget.favorites.contains(it.id),
                onToggleFavorite: () => widget.onToggleFavorite(it.id),
              ),
          ],
        ),
        const Divider(height: 24),
        _Section(
          title: tr('Quick Searches'),
          children: [
            for (final it in searches)
              _ItemCard(
                data: it,
                isFavorite: widget.favorites.contains(it.id),
                onToggleFavorite: () => widget.onToggleFavorite(it.id),
              ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

// --- Common helpers ---

Future<void> _openUrl(
  BuildContext context,
  String url,
  String Function(String) translate,
) async {
  final uri = Uri.parse(url);
  final ok = await canLaunchUrl(uri);
  if (!ok) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${translate('Cannot open link')}: $url')),
      );
    }
    return;
  }
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

// Map provider items into the local UI item type
List<_ItemCardData> _mapItems(List<GovtResourceItem> items) => items
    .map(
      (e) => _ItemCardData(
        id: e.id,
        title: e.title,
        description: e.description,
        url: e.url,
        tags: e.tags,
        actionLabel: e.actionLabel,
      ),
    )
    .toList(growable: false);

class _ListTileButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _ListTileButton({required this.label, required this.onPressed});

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    icon: const Icon(Icons.open_in_new, size: 18),
    label: Text(label),
  );
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary.withValues(alpha: .1),
                  theme.colorScheme.secondary.withValues(alpha: .05),
                ],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: .2),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.label, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

// --- Schemes Tab ---

class _SchemesTab extends StatefulWidget {
  final Set<String> favorites;
  final Future<void> Function(String id) onToggleFavorite;
  final GovtResourcesProvider provider;
  const _SchemesTab({
    required this.favorites,
    required this.onToggleFavorite,
    required this.provider,
  });

  @override
  State<_SchemesTab> createState() => _SchemesTabState();
}

class _SchemesTabState extends State<_SchemesTab> with TranslationMixin {
  String _query = '';
  bool _favoritesOnly = false;
  bool _centralOnly = false;
  List<_ItemCardData> get _allItems => _mapItems(widget.provider.schemes());

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Favorites',
      'Central',
      'Search schemes...',
      'No schemes found',
      'Try adjusting your search or filters',
      'No schemes available',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final items = _allItems.where((e) {
      final q = _query.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          e.title.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q);
      final matchesFavorites =
          !_favoritesOnly || widget.favorites.contains(e.id);
      final matchesCentral = !_centralOnly || e.tags.contains('central');
      return matchesQuery && matchesFavorites && matchesCentral;
    }).toList();

    return Column(
      children: [
        _StatsBanner(
          totalSchemes: _allItems.length,
          favoriteSchemes: widget.favorites.length,
        ),
        _SearchAndChips(
          placeholder: tr('Search schemes...'),
          onChanged: (v) => setState(() => _query = v),
          chips: [
            FilterChip(
              label: Text(tr('Favorites')),
              selected: _favoritesOnly,
              onSelected: (v) => setState(() => _favoritesOnly = v),
              avatar: Icon(
                Icons.bookmark,
                size: 16,
                color: _favoritesOnly ? Colors.amber.shade700 : null,
              ),
            ),
            FilterChip(
              label: Text(tr('Central')),
              selected: _centralOnly,
              onSelected: (v) => setState(() => _centralOnly = v),
              avatar: Icon(
                Icons.account_balance,
                size: 16,
                color: _centralOnly ? Colors.green.shade700 : null,
              ),
            ),
          ],
        ),
        const Divider(height: 1),
        Expanded(
          child: items.isEmpty
              ? _EmptyState(
                  icon: Icons.search_off,
                  title: tr('No schemes found'),
                  message: _query.isNotEmpty
                      ? tr('Try adjusting your search or filters')
                      : tr('No schemes available'),
                )
              : _ItemsListView(
                  items: items,
                  favorites: widget.favorites,
                  onToggleFavorite: widget.onToggleFavorite,
                ),
        ),
      ],
    );
  }
}

// --- Facilities Tab (Govt facilities & resources, incl. state helpers) ---

class _FacilitiesTab extends StatefulWidget {
  final Set<String> favorites;
  final Future<void> Function(String id) onToggleFavorite;
  const _FacilitiesTab({
    required this.favorites,
    required this.onToggleFavorite,
    required this.provider,
  });
  final GovtResourcesProvider provider;
  @override
  State<_FacilitiesTab> createState() => _FacilitiesTabState();
}

class _FacilitiesTabState extends State<_FacilitiesTab> with TranslationMixin {
  String? selectedState;
  bool _favoritesOnly = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Favorites',
      'Choose your state:',
      'Select state',
      'Search facilities...',
      'Government Facilities & Resources',
      'State Resources (quick find)',
      'Search State Agri Dept',
      'Schemes in',
      'Tip: Use the buttons above to quickly find official portals and state-specific schemes.',
      'Popular State Portals',
    ]);
    _loadSelectedState();
  }

  static const statesAndUTs = <String>[
    // States
    'Andhra Pradesh',
    'Arunachal Pradesh',
    'Assam',
    'Bihar',
    'Chhattisgarh',
    'Goa',
    'Gujarat',
    'Haryana',
    'Himachal Pradesh',
    'Jharkhand',
    'Karnataka',
    'Kerala',
    'Madhya Pradesh',
    'Maharashtra',
    'Manipur',
    'Meghalaya',
    'Mizoram',
    'Nagaland',
    'Odisha',
    'Punjab',
    'Rajasthan',
    'Sikkim',
    'Tamil Nadu',
    'Telangana',
    'Tripura',
    'Uttar Pradesh', 'Uttarakhand', 'West Bengal',
    // Union Territories
    'Andaman and Nicobar Islands', 'Chandigarh',
    'Dadra and Nagar Haveli and Daman and Diu', 'Delhi',
    'Jammu and Kashmir', 'Ladakh', 'Lakshadweep', 'Puducherry',
  ];

  Future<void> _loadSelectedState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      selectedState = prefs.getString(_PrefsKeys.selectedState);
    });
  }

  Future<void> _saveSelectedState(String? state) async {
    final prefs = await SharedPreferences.getInstance();
    if (state == null) {
      await prefs.remove(_PrefsKeys.selectedState);
    } else {
      await prefs.setString(_PrefsKeys.selectedState, state);
    }
  }

  @override
  Widget build(BuildContext context) {
    final facilities = _mapItems(widget.provider.facilities());

    final filteredFacilities = facilities.where((e) {
      final q = _query.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          e.title.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q);
      final matchesFav = !_favoritesOnly || widget.favorites.contains(e.id);
      return matchesQuery && matchesFav;
    }).toList();

    return ListView(
      children: [
        _SearchAndChips(
          placeholder: tr('Search facilities...'),
          onChanged: (v) => setState(() => _query = v),
          chips: [
            FilterChip(
              label: Text(tr('Favorites')),
              selected: _favoritesOnly,
              onSelected: (v) => setState(() => _favoritesOnly = v),
            ),
          ],
        ),
        _Section(
          title: tr('Government Facilities & Resources'),
          children: [
            for (final it in filteredFacilities)
              _ItemCard(
                data: it,
                isFavorite: widget.favorites.contains(it.id),
                onToggleFavorite: () => widget.onToggleFavorite(it.id),
              ),
          ],
        ),
        const Divider(height: 24),
        _Section(
          title: tr('State Resources (quick find)'),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(tr('Choose your state:')),
                DropdownButton<String>(
                  value: selectedState,
                  hint: Text(tr('Select state')),
                  items: [
                    for (final s in statesAndUTs)
                      DropdownMenuItem(value: s, child: Text(s)),
                  ],
                  onChanged: (v) async {
                    setState(() => selectedState = v);
                    await _saveSelectedState(v);
                  },
                ),
                if (selectedState != null) ...[
                  _ListTileButton(
                    label: tr('Search State Agri Dept'),
                    onPressed: () => _openUrl(
                      context,
                      'https://www.google.com/search?q=Agriculture+Department+${Uri.encodeComponent(selectedState!)}+official+site',
                      tr,
                    ),
                  ),
                  _ListTileButton(
                    label: '${tr('Schemes in')} ${selectedState!}',
                    onPressed: () => _openUrl(
                      context,
                      'https://www.google.com/search?q=${Uri.encodeComponent(selectedState!)}+agriculture+schemes+subsidy+official',
                      tr,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'Tip: Use the buttons above to quickly find official portals and state-specific schemes.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const Divider(height: 24),
        _Section(
          title: tr('Popular State Portals'),
          children: [
            for (final entry in widget.provider.statePortals().entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Text(
                  entry.key,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              for (final it in _mapItems(entry.value))
                _ItemCard(
                  data: it,
                  isFavorite: widget.favorites.contains(it.id),
                  onToggleFavorite: () => widget.onToggleFavorite(it.id),
                ),
            ],
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

// --- Machinery Tab (available motors/machines) ---

class _MachineryTab extends StatefulWidget {
  final Set<String> favorites;
  final Future<void> Function(String id) onToggleFavorite;
  final GovtResourcesProvider provider;
  const _MachineryTab({
    required this.favorites,
    required this.onToggleFavorite,
    required this.provider,
  });

  @override
  State<_MachineryTab> createState() => _MachineryTabState();
}

class _MachineryTabState extends State<_MachineryTab> with TranslationMixin {
  String _query = '';
  bool _favoritesOnly = false;
  final Map<String, bool> _filters = {
    'irrigation': false,
    'postharvest': false,
    'power': false,
  };

  List<_ItemCardData> get _allItems => _mapItems(widget.provider.machinery());

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Search machinery...',
      'Favorites',
      'irrigation',
      'postharvest',
      'power',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final activeTags = _filters.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toSet();
    final items = _allItems.where((e) {
      final q = _query.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          e.title.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q);
      final matchesFav = !_favoritesOnly || widget.favorites.contains(e.id);
      final matchesTags = activeTags.isEmpty || e.tags.any(activeTags.contains);
      return matchesQuery && matchesFav && matchesTags;
    }).toList();

    return Column(
      children: [
        _SearchAndChips(
          placeholder: tr('Search machinery...'),
          onChanged: (v) => setState(() => _query = v),
          chips: [
            FilterChip(
              label: Text(tr('Favorites')),
              selected: _favoritesOnly,
              onSelected: (v) => setState(() => _favoritesOnly = v),
            ),
            for (final tag in _filters.keys)
              FilterChip(
                label: Text(tr(tag)),
                selected: _filters[tag]!,
                onSelected: (v) => setState(() => _filters[tag] = v),
              ),
          ],
        ),
        const Divider(height: 1),
        Expanded(
          child: _ItemsListView(
            items: items,
            favorites: widget.favorites,
            onToggleFavorite: widget.onToggleFavorite,
          ),
        ),
      ],
    );
  }
}

// --- Tech Tab (new technologies for agriculture & farmers) ---

class _TechTab extends StatefulWidget {
  final Set<String> favorites;
  final Future<void> Function(String id) onToggleFavorite;
  final GovtResourcesProvider provider;
  const _TechTab({
    required this.favorites,
    required this.onToggleFavorite,
    required this.provider,
  });

  @override
  State<_TechTab> createState() => _TechTabState();
}

class _TechTabState extends State<_TechTab> with TranslationMixin {
  String _query = '';
  bool _favoritesOnly = false;
  final Map<String, bool> _filters = {
    'drones': false,
    'sensors': false,
    'remote-sensing': false,
    'weather': false,
    'protected': false,
  };

  List<_ItemCardData> get _allItems =>
      _mapItems(widget.provider.technologies());

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Search technologies...',
      'Favorites',
      'drones',
      'sensors',
      'remote-sensing',
      'weather',
      'protected',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final activeTags = _filters.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toSet();
    final items = _allItems.where((e) {
      final q = _query.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          e.title.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q);
      final matchesFav = !_favoritesOnly || widget.favorites.contains(e.id);
      final matchesTags = activeTags.isEmpty || e.tags.any(activeTags.contains);
      return matchesQuery && matchesFav && matchesTags;
    }).toList();

    return Column(
      children: [
        _SearchAndChips(
          placeholder: tr('Search technologies...'),
          onChanged: (v) => setState(() => _query = v),
          chips: [
            FilterChip(
              label: Text(tr('Favorites')),
              selected: _favoritesOnly,
              onSelected: (v) => setState(() => _favoritesOnly = v),
            ),
            for (final tag in _filters.keys)
              FilterChip(
                label: Text(tr(tag)),
                selected: _filters[tag]!,
                onSelected: (v) => setState(() => _filters[tag] = v),
              ),
          ],
        ),
        const Divider(height: 1),
        Expanded(
          child: _ItemsListView(
            items: items,
            favorites: widget.favorites,
            onToggleFavorite: widget.onToggleFavorite,
          ),
        ),
      ],
    );
  }
}

// --- Useful Links Tab (central portals + quick searches) ---

// Removed duplicate stateless _LinksTab (stateful version is defined above)

// --- Small components ---

class _ItemsListView extends StatelessWidget {
  final List<_ItemCardData> items;
  final Set<String> favorites;
  final Future<void> Function(String id) onToggleFavorite;
  const _ItemsListView({
    required this.items,
    required this.favorites,
    required this.onToggleFavorite,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, i) => _ItemCard(
        data: items[i],
        isFavorite: favorites.contains(items[i].id),
        onToggleFavorite: () => onToggleFavorite(items[i].id),
      ),
    );
  }
}

class _ItemCardData {
  final String id; // unique id, using url by default
  final String title;
  final String description;
  final String url;
  final List<String> tags;
  final String? actionLabel;
  const _ItemCardData({
    required this.id,
    required this.title,
    required this.description,
    required this.url,
    this.tags = const [],
    this.actionLabel,
  });

  String tr(String text) => text;
}

class _ItemCard extends StatefulWidget {
  final _ItemCardData data;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  const _ItemCard({
    required this.data,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  State<_ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<_ItemCard> with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations(['Remove favorite', 'Add to favorites', 'Open Portal']);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: .3),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getCategoryColor(
                        widget.data.tags,
                      ).withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getCategoryIcon(widget.data.tags),
                      color: _getCategoryColor(widget.data.tags),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.data.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (widget.data.tags.isNotEmpty)
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: widget.data.tags.take(3).map((tag) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _getCategoryColor([
                                    tag,
                                  ]).withValues(alpha: .1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _getCategoryColor([
                                      tag,
                                    ]).withValues(alpha: .3),
                                  ),
                                ),
                                child: Text(
                                  tag,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: _getCategoryColor([tag]),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: widget.isFavorite
                        ? tr('Remove favorite')
                        : tr('Add to favorites'),
                    icon: Icon(
                      widget.isFavorite
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      color: widget.isFavorite
                          ? Colors.amber.shade700
                          : Colors.grey,
                      size: 26,
                    ),
                    onPressed: widget.onToggleFavorite,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                widget.data.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: .7),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _openUrl(context, widget.data.url, tr),
                    icon: Icon(
                      Icons.open_in_new,
                      size: 18,
                      color: Colors.blue.shade700,
                    ),
                    label: Text(
                      widget.data.actionLabel ?? tr('Open Portal'),
                      style: TextStyle(color: Colors.blue.shade700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade50,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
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

  Color _getCategoryColor(List<String> tags) {
    if (tags.isEmpty) return Colors.grey;
    final tag = tags.first.toLowerCase();
    if (tag.contains('central') || tag.contains('scheme')) return Colors.green;
    if (tag.contains('irrigation') || tag.contains('water')) return Colors.blue;
    if (tag.contains('power') || tag.contains('energy')) return Colors.orange;
    if (tag.contains('drone') || tag.contains('tech')) return Colors.purple;
    if (tag.contains('sensor') || tag.contains('weather')) return Colors.teal;
    if (tag.contains('postharvest') || tag.contains('storage')) {
      return Colors.brown;
    }
    return Colors.indigo;
  }

  IconData _getCategoryIcon(List<String> tags) {
    if (tags.isEmpty) return Icons.info;
    final tag = tags.first.toLowerCase();
    if (tag.contains('central') || tag.contains('scheme')) {
      return Icons.account_balance;
    }
    if (tag.contains('irrigation') || tag.contains('water')) {
      return Icons.water_drop;
    }
    if (tag.contains('power') || tag.contains('energy')) return Icons.flash_on;
    if (tag.contains('drone')) return Icons.flight;
    if (tag.contains('sensor')) return Icons.sensors;
    if (tag.contains('weather')) return Icons.cloud;
    if (tag.contains('postharvest') || tag.contains('storage')) {
      return Icons.warehouse;
    }
    if (tag.contains('tech')) return Icons.computer;
    return Icons.work;
  }
}

class _SearchAndChips extends StatelessWidget {
  final String placeholder;
  final ValueChanged<String> onChanged;
  final List<Widget> chips;
  const _SearchAndChips({
    required this.placeholder,
    required this.onChanged,
    required this.chips,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: placeholder,
                hintStyle: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: .5),
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: .3),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: .3),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 2,
                  ),
                ),
                filled: true,
                fillColor: theme.colorScheme.surface,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              onChanged: onChanged,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Wrap(spacing: 8, runSpacing: 8, children: chips),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _PrefsKeys {
  static const favorites = 'govt_favorites';
  static const selectedState = 'selected_state';

  String tr(String text) => text;
}

// --- Enhanced UI Components ---

class _StatsBanner extends StatefulWidget {
  final int totalSchemes;
  final int favoriteSchemes;
  const _StatsBanner({
    required this.totalSchemes,
    required this.favoriteSchemes,
  });

  @override
  State<_StatsBanner> createState() => _StatsBannerState();
}

class _StatsBannerState extends State<_StatsBanner> with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations(['Government Schemes', 'Total', 'Saved']);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.green.shade700.withValues(alpha: .15),
            Colors.green.shade400.withValues(alpha: .15),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade300.withValues(alpha: .5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.shade700.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.auto_awesome,
              color: Colors.green.shade700,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Government Schemes'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade900,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _StatChip(
                      icon: Icons.inventory,
                      label: '${widget.totalSchemes} ${tr('Total')}',
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    _StatChip(
                      icon: Icons.bookmark,
                      label: '${widget.favoriteSchemes} ${tr('Saved')}',
                      color: Colors.amber,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 64,
                color: theme.colorScheme.onSurface.withValues(alpha: .3),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: .6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
