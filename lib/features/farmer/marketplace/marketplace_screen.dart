// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import '/services/text_normalizer.dart';
import '/services/voice_assistant.dart';
import '/services/translation/translation_mixin.dart';
import 'package:agroai_pro/services/market/market_facade.dart';
import 'package:agroai_pro/services/market/models.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    _preloadMarketplaceTranslations();
  }

  void _preloadMarketplaceTranslations() {
    preloadTranslations([
      // Screen title & main actions
      'Market Price Tracker', 'Market Prices', 'Price Tracker', 'Marketplace',
      'Voice Help', 'Voice Assistant', 'Help', 'Live', 'Refresh', 'Favorites',
      'Bookmarks', 'Saved', 'Update', 'Reload',

      // Tab labels (5 tabs)
      'Live Prices', 'Predictions', 'Future Crops', 'Mandis', 'Analytics',
      'Real-time Prices', 'Price Forecast', 'Crop Recommendations',
      'Market Locations', 'Market Analysis',

      // Quick Categories (12 categories)
      'Quick Category Search', 'Category Search', 'Browse Categories',
      'Grains', 'Vegetables', 'Fruits', 'Herbs', 'Tubers', 'Oil Seeds',
      'Citrus', 'Spices', 'Pulses', 'Corn', 'Root Veg', 'Grapes',
      'Select a category to find prices near your location',
      'Searching for', 'prices...', 'Loading category',

      // Search & filters
      'Search crops or commodities...', 'Search', 'Search crops',
      'Sort by Price', 'Sort', 'Filter', 'Filters', 'Apply',
      'Clear filters', 'Reset', 'Sort by', 'Price', 'Name', 'Rating',

      // Stats & metrics
      'Daily Trade Volume', 'Trade Volume', 'Volume', 'Tonnes Traded',
      'Active Traders', 'Traders', 'Commodities', 'Total Commodities',
      'Statistics', 'Market Stats', 'Overview',

      // Price information
      'Grade A', 'Grade B', 'Grade', 'per kg', 'kg', 'per quintal',
      'Volume', 'Quantity', 'Stock', 'Available', 'Availability',
      '7D Pred.', 'Prediction', 'Forecast', 'Expected',
      'Season High', 'Season Low', 'Highest', 'Lowest', 'Peak', 'Bottom',
      'Available at Mandis:', 'Markets:', 'View Map', 'Map View',
      'Alert', 'Price Alert', 'Set Alert', 'Notify',

      // Market comparison
      'Market Comparison', 'Compare Prices', 'Price Comparison',
      'Local Price (Yeshwanthpur)', 'Local Price', 'Local Market',
      'International Price', 'Global Price', 'World Market',
      'Commodity', 'Product', 'Crop', 'Item',
      'Unit Conversion', 'Convert Units', 'Units',
      'Show INR/kg', 'Show Original Units', 'Original', 'Converted',
      'Fetch', 'Get Prices', 'Load', 'Retrieve',
      'Loading prices...', 'Loading', 'Please wait', 'Fetching data',
      'Failed to load price comparison', 'Error loading', 'Load failed',
      'Modal Price', 'Average Price', 'Mean Price',
      'Min Price', 'Minimum', 'Lowest Price',
      'Max Price', 'Maximum', 'Highest Price',
      'Reported On', 'Date', 'Updated', 'Last Updated',
      'Market', 'Mandi', 'Marketplace', 'Trading Center',
      'State', 'Region', 'Province',
      'Country', 'Nation',
      'District', 'Area', 'Zone',

      // Crop names & local translations
      'Tomato', 'Onion', 'Rice', 'Sugarcane', 'Cotton', 'Potato',
      'Wheat', 'Corn', 'Pepper', 'Banana', 'Mango',

      // Predictions tab
      'AI Price Predictions', 'Price Predictions', 'AI Forecast',
      'Advanced machine learning models predict future crop prices based on historical data, weather patterns, and market trends',
      'Tomato Price Forecast', 'Onion Price Forecast',
      'Potato Price Forecast', 'Rice Price Forecast',
      'Prices expected to rise due to increased demand and supply constraints.',
      'Prices may decline due to oversupply and reduced demand.',
      'Prices expected to remain stable with minor fluctuations.',
      'Prices expected to rise due to demand and supply constraints.',
      'Current', 'Today', 'Now', 'Present',
      '7 Days', '1 Week', 'Week', '7d',
      '30 Days', '1 Month', 'Month', '30d',
      '7-Day Confidence', 'Confidence', 'Accuracy', 'Reliability',
      'Price Alert', 'Alert Me', 'Notification', 'Notify Me',
      'Detailed Chart', 'Chart', 'Graph', 'Visualization', 'View Chart',

      // Market insights
      'Market Insights & Analysis', 'Insights', 'Analysis', 'Report',
      'Tomato Price Surge', 'Price Surge', 'Price Increase',
      'Tomato prices up 27% due to reduced supply from Andhra Pradesh',
      'Positive for Karnataka farmers', 'Positive Impact', 'Beneficial',
      'High Priority', 'Priority', 'Important', 'Urgent',
      'Sell within next 3 days for maximum profit', 'Sell Now',
      'Festive Demand Expected', 'Festive Season', 'Demand Expected',
      'Upcoming festivals will increase vegetable demand by 35%',
      'Price increase expected', 'Expected to rise', 'Upward trend',
      'Medium Priority', 'Normal Priority', 'Moderate',
      'Hold stock for better prices during festival season',
      'Impact:', 'Effect:', 'Result:',
      'Recommendation:', 'Suggestion:', 'Advice:', 'Action:',

      // Future crops tab
      'Future Crop Recommendations', 'Crop Recommendations',
      'Recommended Crops', 'Best Crops', 'Profitable Crops',
      'AI-powered analysis of market trends, weather patterns, and demand forecasts to recommend the most profitable crops for future planting',
      'Bell Pepper', 'Cherry Tomato', 'Broccoli', 'Cabbage',
      'Current Price', 'Today Price', 'Market Price',
      'Predicted Price', 'Expected Price', 'Future Price', 'Forecast Price',
      'Planting Time', 'Sowing Time', 'Plant By', 'Best Time to Plant',
      'Harvest Time', 'Harvesting', 'Ready By', 'Maturity Time',
      'Investment/acre', 'Investment', 'Cost', 'Required Investment',
      'Expected Revenue', 'Revenue', 'Income', 'Returns', 'Earnings',
      'Profit Margin', 'Profit', 'Margin', 'Net Profit',
      'Weather Suitability', 'Suitability', 'Climate Match', 'Weather',
      'High export demand', 'Export Demand', 'International Demand',
      'Urban market growth', 'Market Growth', 'Growing Demand',
      'Health consciousness trend', 'Health Trend', 'Health Benefits',
      'Medium Risk', 'Risk Level', 'Investment Risk',
      'Low Risk', 'Safe Investment', 'Minimal Risk',
      'Investment Calculator', 'Calculator', 'Calculate Returns',
      'Calculate Investment', 'ROI Calculator',

      // Mandi locations tab
      'Nearby Mandi Locations', 'Nearby Markets', 'Market Locations',
      'Find the best markets near you with real-time pricing and trade volume information',
      'from you', 'away', 'distance',
      'Open', 'Closed', 'Opening Soon', 'Closing Soon',
      'Traders', 'Active Traders', 'Vendors', 'Sellers',
      'Active today', 'Today', 'Currently Active',
      'Daily volume', 'Volume', 'Trading Volume', 'Turnover',
      'Yeshwanthpur Mandi', 'Yeshwanthpur Market',
      'Kolar Market Yard', 'Kolar Mandi',
      'Mysore Wholesale Market', 'Mysore Market',
      'Hassan APMC', 'Hassan Market',
      'Bangalore', 'Bengaluru',
      'Kolar', 'Mysore', 'Hassan',
      'Distance', 'How Far', 'Location',
      'Timing', 'Hours', 'Schedule', 'Operating Hours',
      'Get Directions', 'Directions', 'Navigate', 'Route',
      'View Prices', 'Prices', 'Check Prices', 'Price List',

      // Analytics tab
      'Market Analytics & Insights', 'Analytics Dashboard',
      'Comprehensive market analysis with advanced charts and predictive insights',
      'Active Price Alerts', 'Price Alerts', 'My Alerts', 'Notifications',
      'Approaching', 'Near Target', 'Almost There',
      'Below Target', 'Under Target', 'Lower',
      'Above Target', 'Over Target', 'Higher',
      'Target', 'Goal', 'Set Target', 'Target Price',
      'Top Performers (24h)', 'Top Performers', 'Best Performing',
      'Declining Prices (24h)', 'Declining Prices', 'Price Drops',
      'Crops Rising', 'Rising Crops', 'Upward Trend', 'Gainers',
      'Crops Falling', 'Falling Crops', 'Downward Trend', 'Losers',
      'Stable Prices', 'Stable', 'Unchanged', 'No Change',
      'Total Volume', 'Total Trade', 'Overall Volume',

      // Common actions & status
      'View', 'See', 'Show', 'Hide', 'More', 'Less',
      'Details', 'Information', 'Info', 'About',
      'Save', 'Delete', 'Remove', 'Add', 'Edit',
      'Cancel', 'OK', 'Done', 'Close', 'Back',
      'Yes', 'No', 'Confirm', 'Continue',

      // Units & measurements
      'kg', 'gram', 'quintal', 'tonne', 'tonnes', 'ton',
      'liter', 'ml', 'piece', 'pack', 'bag', 'unit',
      'acre', 'hectare', 'per', 'each',

      // Currency
      '₹', 'Rs', 'INR', 'Rupees', 'Price', 'Cost', 'Amount',

      // Percentage & changes
      '%', 'percent', 'percentage', 'change', 'increase', 'decrease',
      'up', 'down', 'higher', 'lower', 'rise', 'fall',

      // Time periods
      'today', 'yesterday', 'tomorrow', 'week', 'month', 'year',
      'daily', 'weekly', 'monthly', 'yearly', 'season',
      'day', 'days', 'hour', 'hours', 'minute', 'minutes',

      // Status messages
      'Success', 'Failed', 'Error', 'Loading', 'Complete',
      'No data', 'No results', 'Not found', 'Try again',
      'Updated successfully', 'Failed to update',
    ]);
    debugPrint('✅ Marketplace Screen: All translations preloaded');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green.shade700, Colors.green.shade400],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.trending_up,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  tr('Market Price Tracker'),
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: tr('Voice Help'),
              icon: const Icon(Icons.record_voice_over_outlined),
              onPressed: () {
                final code = Localizations.localeOf(context).languageCode;
                VoiceAssistant.instance.speakKeyOnce(
                  'market_intro',
                  locale: code,
                );
              },
            ),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red.shade400),
                  foregroundColor: Colors.red.shade600,
                ),
                onPressed: () {},
                icon: const Icon(Icons.podcasts_outlined, size: 18),
                label: Text(tr('Live')),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: tr('Refresh'),
              onPressed: () {},
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: tr('Favorites'),
              onPressed: () {},
              icon: const Icon(Icons.bookmark_border),
            ),
            const SizedBox(width: 8),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(
                child: _TabWithIcon(
                  icon: Icons.attach_money,
                  label: tr('Live Prices'),
                  color: Colors.green.shade400,
                ),
              ),
              Tab(
                child: _TabWithIcon(
                  icon: Icons.trending_up,
                  label: tr('Predictions'),
                  color: Colors.blue.shade400,
                ),
              ),
              Tab(
                child: _TabWithIcon(
                  icon: Icons.eco,
                  label: tr('Future Crops'),
                  color: Colors.lightGreen.shade400,
                ),
              ),
              Tab(
                child: _TabWithIcon(
                  icon: Icons.location_on,
                  label: tr('Mandis'),
                  color: Colors.orange.shade400,
                ),
              ),
              Tab(
                child: _TabWithIcon(
                  icon: Icons.analytics,
                  label: tr('Analytics'),
                  color: Colors.purple.shade400,
                ),
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _LivePricesTab(),
            _PredictionsTab(),
            _FutureCropsTab(),
            _MandiLocationsTab(),
            _AnalyticsTab(),
          ],
        ),
      ),
    );
  }
}

class _TabWithIcon extends StatefulWidget {
  const _TabWithIcon({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  State<_TabWithIcon> createState() => _TabWithIconState();
}

class _TabWithIconState extends State<_TabWithIcon> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(widget.icon, size: 16, color: widget.color),
        ),
        const SizedBox(width: 8),
        Text(tr(widget.label)),
      ],
    );
  }
}

// ————————————————————————————————————————————————
// Tab 1: Live Prices
// ————————————————————————————————————————————————

class _LivePricesTab extends StatefulWidget {
  const _LivePricesTab();

  @override
  State<_LivePricesTab> createState() => _LivePricesTabState();
}

class _LivePricesTabState extends State<_LivePricesTab> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return ListView(
      primary: true,
      padding: const EdgeInsets.all(12),
      children: const [
        _StatStrip(),
        SizedBox(height: 12),
        _SearchAndFilters(),
        SizedBox(height: 16),
        _QuickCategories(),
        SizedBox(height: 12),
        _ApiComparisonCard(
          initialCommodity: 'Tomato',
          state: 'Karnataka',
          market: 'Yeshwanthpur',
        ),
        SizedBox(height: 12),
        _LivePricesGrid(),
      ],
    );
  }
}

class _QuickCategories extends StatefulWidget {
  const _QuickCategories();

  @override
  State<_QuickCategories> createState() => _QuickCategoriesState();
}

class _QuickCategoriesState extends State<_QuickCategories>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text(
            tr('Quick Category Search'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _CategoryChip(
              emoji: '🌾',
              label: 'Grains',
              color: Color(0xFFFFF3CD),
            ),
            _CategoryChip(
              emoji: '🍅',
              label: 'Vegetables',
              color: Color(0xFFFFE5E5),
            ),
            _CategoryChip(
              emoji: '🍎',
              label: 'Fruits',
              color: Color(0xFFFFE8E8),
            ),
            _CategoryChip(
              emoji: '🌿',
              label: 'Herbs',
              color: Color(0xFFE8F5E9),
            ),
            _CategoryChip(
              emoji: '🥔',
              label: 'Tubers',
              color: Color(0xFFFFF8E1),
            ),
            _CategoryChip(
              emoji: '🌻',
              label: 'Oil Seeds',
              color: Color(0xFFFFF9C4),
            ),
            _CategoryChip(
              emoji: '🍋',
              label: 'Citrus',
              color: Color(0xFFFFFDE7),
            ),
            _CategoryChip(
              emoji: '🌶️',
              label: 'Spices',
              color: Color(0xFFFFEBEE),
            ),
            _CategoryChip(
              emoji: '🥜',
              label: 'Pulses',
              color: Color(0xFFEFEBE9),
            ),
            _CategoryChip(emoji: '🌽', label: 'Corn', color: Color(0xFFFFF8DC)),
            _CategoryChip(
              emoji: '🥕',
              label: 'Root Veg',
              color: Color(0xFFFFE0B2),
            ),
            _CategoryChip(
              emoji: '🍇',
              label: 'Grapes',
              color: Color(0xFFF3E5F5),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          tr('Select a category to find prices near your location'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatefulWidget {
  const _CategoryChip({
    required this.emoji,
    required this.label,
    required this.color,
  });

  final String emoji;
  final String label;
  final Color color;

  @override
  State<_CategoryChip> createState() => _CategoryChipState();
}

class _CategoryChipState extends State<_CategoryChip> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${tr('Searching for')} ${widget.label} ${tr('prices...')}',
            ),
            duration: const Duration(seconds: 1),
          ),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: widget.color.withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Text(
              widget.label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApiComparisonCard extends StatefulWidget {
  const _ApiComparisonCard({
    required this.initialCommodity,
    this.state,
    this.market,
  });
  final String initialCommodity;
  final String? state;
  final String? market;
  @override
  State<_ApiComparisonCard> createState() => _ApiComparisonCardState();
}

class _ApiComparisonCardState extends State<_ApiComparisonCard>
    with TranslationMixin {
  late final TextEditingController _controller;
  Future<PriceComparison>? _future;
  bool _showInrPerKg = true;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialCommodity);
    _future = MarketFacade.compareLocalVsInternational(
      commodity: widget.initialCommodity,
      state: widget.state,
      market: widget.market,
    );
    _preloadTranslations();
  }

  Future<void> _preloadTranslations() async {
    await preloadTranslations([
      'Market Comparison',
      'Local Price (Yeshwanthpur)',
      'International Price',
      'Commodity',
      'Unit Conversion',
      'Show INR/kg',
      'Show Original Units',
      'Fetch',
      'Loading prices...',
      'Failed to load price comparison',
      'Modal Price',
      'Min Price',
      'Max Price',
      'Reported On',
      'Market',
      'State',
      'Country',
      'District',
    ]);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _future = MarketFacade.compareLocalVsInternational(
        commodity: _controller.text.trim().isEmpty
            ? widget.initialCommodity
            : _controller.text.trim(),
        state: widget.state,
        market: widget.market,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primaryContainer,
                    theme.colorScheme.secondaryContainer,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.compare_arrows_rounded,
                      size: 20,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Local vs International Prices',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '₹/kg',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Switch(
                        value: _showInrPerKg,
                        onChanged: (v) => setState(() => _showInrPerKg = v),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      const Text(
                        'Raw',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 200,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'e.g., Tomato',
                      hintStyle: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.6,
                        ),
                        fontSize: 12,
                      ),
                      prefixIcon: const Icon(Icons.search, size: 18),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _refresh(),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Fetch', style: TextStyle(fontSize: 13)),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    backgroundColor: Colors.green.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<PriceComparison>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator(minHeight: 3);
                }
                if (snap.hasError) {
                  return Text(
                    'Could not fetch live prices. Ensure API keys are set.\n${snap.error}',
                    style: TextStyle(color: theme.colorScheme.error),
                  );
                }
                final cmp = snap.data!;
                return LayoutBuilder(
                  builder: (context, c) {
                    final vertical = c.maxWidth < 700;
                    final children = <Widget>[
                      Expanded(
                        child: _cmpTile(
                          context,
                          'Local (Mandi)',
                          cmp.local,
                          cmp: cmp,
                        ),
                      ),
                      const SizedBox(width: 12, height: 12),
                      Expanded(
                        child: _cmpTile(
                          context,
                          'International (FAO)',
                          cmp.international,
                          cmp: cmp,
                        ),
                      ),
                    ];
                    return vertical
                        ? Column(children: children)
                        : Row(children: children);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _cmpTile(
    BuildContext context,
    String label,
    CommodityPrice price, {
    PriceComparison? cmp,
  }) {
    final theme = Theme.of(context);
    final isLocal = label.contains('Local');
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isLocal
              ? [Colors.green.shade50, Colors.green.shade100]
              : [Colors.blue.shade50, Colors.blue.shade100],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLocal ? Colors.green.shade200 : Colors.blue.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isLocal ? Colors.green : Colors.blue).withValues(
              alpha: 0.1,
            ),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  isLocal ? Icons.storefront : Icons.public,
                  color: isLocal ? Colors.green.shade700 : Colors.blue.shade700,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isLocal
                        ? Colors.green.shade900
                        : Colors.blue.shade900,
                  ),
                ),
              ),
              _Badge(price.unit, color: Colors.white),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      price.commodity,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      price.market,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_showInrPerKg)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Price',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatInrPerKg(price),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.green.shade700,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Price',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatPrice(price),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.green.shade700,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Date',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 9,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      _fmtDate(price.date),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Source',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 9,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      price.source,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String _formatPrice(CommodityPrice p) {
    // No currency conversion here; simply show numeric value + unit
    if (p.price == 0) return '— (no data)';
    return '${p.price.toStringAsFixed(2)} ${p.unit}';
  }

  String _formatInrPerKg(CommodityPrice p) {
    final t = PriceConverter.toInrPerKg(p);
    final v = t.$1;
    if (v == 0) return '— (no data)';
    return '₹${v.toStringAsFixed(2)}/kg';
  }
}

class _LivePricesGrid extends StatefulWidget {
  const _LivePricesGrid();

  @override
  State<_LivePricesGrid> createState() => _LivePricesGridState();
}

class _LivePricesGridState extends State<_LivePricesGrid>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth >= 520;
        final three = c.maxWidth >= 900;
        final cross = three ? 3 : (two ? 2 : 1);
        return GridView.count(
          crossAxisCount: cross,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: three ? 1.40 : (two ? 1.35 : 1.30),
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          children: const [
            _PriceCard(
              name: 'Tomato',
              local: 'ಟೊಮಾಟೊ',
              grade: 'Grade A',
              price: '₹28',
              prevPrice: '₹22',
              changeLabel: '+27.3%',
              positive: true,
              volume: '450 tonnes',
              pred7d: '₹32',
              seasonHigh: '₹45',
              seasonLow: '₹15',
              mandis: [
                ('Yeshwanthpur', '₹28', 'Grade A'),
                ('Kolar', '₹32', 'Grade A'),
                ('Mysore', '₹30', 'Grade A'),
              ],
            ),
            _PriceCard(
              name: 'Onion',
              local: 'ಈರುಳ್ಳಿ',
              grade: 'Grade A',
              price: '₹18',
              prevPrice: '₹20',
              changeLabel: '-10.0%',
              positive: false,
              volume: '680 tonnes',
              pred7d: '₹16',
              seasonHigh: '₹35',
              seasonLow: '₹8',
              mandis: [
                ('Yeshwanthpur', '₹18', 'Grade A'),
                ('Kolar', '₹17', 'Grade A'),
                ('Mysore', '₹19', 'Grade A'),
              ],
            ),
            _PriceCard(
              name: 'Rice',
              local: 'ಅಕ್ಕಿ',
              grade: 'Grade A',
              price: '₹45',
              prevPrice: '₹42',
              changeLabel: '+7.1%',
              positive: true,
              volume: '1,250 tonnes',
              pred7d: '₹47',
              seasonHigh: '₹55',
              seasonLow: '₹38',
              mandis: [
                ('Yeshwanthpur', '₹45', 'Grade A'),
                ('Kolar', '₹47', 'Grade A'),
                ('Hassan', '₹46', 'Grade A'),
              ],
            ),
            _PriceCard(
              name: 'Sugarcane',
              local: 'ಕರಿಬೇವು',
              grade: 'Grade A',
              price: '₹3.2',
              prevPrice: '₹3.0',
              changeLabel: '+6.7%',
              positive: true,
              volume: '2,100 tonnes',
              pred7d: '₹3.3',
              seasonHigh: '₹4',
              seasonLow: '₹2.8',
              mandis: [
                ('Mysore', '₹3.1', 'Grade A'),
                ('Hassan', '₹3.2', 'Grade A'),
                ('Kolar', '₹3.3', 'Grade A'),
              ],
            ),
            _PriceCard(
              name: 'Cotton',
              local: 'ಹತ್ತಿ',
              grade: 'Grade A',
              price: '₹85',
              prevPrice: '₹88',
              changeLabel: '-3.4%',
              positive: false,
              volume: '560 tonnes',
              pred7d: '₹82',
              seasonHigh: '₹95',
              seasonLow: '₹70',
              mandis: [
                ('Hassan', '₹86', 'Grade A'),
                ('Mysore', '₹88', 'Grade A'),
                ('Kolar', '₹86', 'Grade A'),
              ],
            ),
            _PriceCard(
              name: 'Potato',
              local: 'ಅಲೂಗಡ್ಡೆ',
              grade: 'Grade A',
              price: '₹12',
              prevPrice: '₹12',
              changeLabel: '-0.0%',
              positive: false,
              volume: '890 tonnes',
              pred7d: '₹13',
              seasonHigh: '₹23',
              seasonLow: '₹8',
              mandis: [
                ('Yeshwanthpur', '₹12', 'Grade A'),
                ('Hassan', '₹14', 'Grade A'),
                ('Mysore', '₹13', 'Grade A'),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _StatStrip extends StatefulWidget {
  const _StatStrip();

  @override
  State<_StatStrip> createState() => _StatStripState();
}

class _StatStripState extends State<_StatStrip> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final items = [
      (
        Icons.currency_rupee,
        '₹2.45Cr',
        'Daily Trade Volume',
        Colors.green.shade400,
      ),
      (Icons.scale, '8,950', 'Tonnes Traded', Colors.blue.shade400),
      (Icons.people, '546', 'Active Traders', Colors.orange.shade400),
      (Icons.inventory_2, '25', 'Commodities', Colors.purple.shade400),
    ];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade700, Colors.green.shade500],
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
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, c) {
          final two = c.maxWidth > 680;
          final four = c.maxWidth > 1100;
          final cross = four ? 4 : (two ? 2 : 1);
          return GridView.count(
            crossAxisCount: cross,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            childAspectRatio: 4.5,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: items
                .map(
                  (e) => Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .25),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(e.$1, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                e.$2,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                e.$3,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .9),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }
}

class _SearchAndFilters extends StatefulWidget {
  const _SearchAndFilters();

  @override
  State<_SearchAndFilters> createState() => _SearchAndFiltersState();
}

class _SearchAndFiltersState extends State<_SearchAndFilters>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wrap = c.maxWidth < 720;
        final rowChildren = [
          Expanded(
            child: Container(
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
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search, color: Colors.green.shade600),
                  hintText: 'Search crops... (e.g., Tomato, ಟೊಮಾಟೊ)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.sort),
            label: const Text('Sort by Price'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.filter_list),
            label: const Text('Filters'),
          ),
          const SizedBox(width: 8),
          const _MandiDropdown(),
        ];
        if (!wrap) {
          return Row(children: rowChildren);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: rowChildren.sublist(0, 1)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: rowChildren
                  .sublist(2)
                  .map((w) => SizedBox(height: 40, child: w))
                  .toList(),
            ),
          ],
        );
      },
    );
  }
}

class _MandiDropdown extends StatefulWidget {
  const _MandiDropdown();
  @override
  State<_MandiDropdown> createState() => _MandiDropdownState();
}

class _MandiDropdownState extends State<_MandiDropdown> with TranslationMixin {
  String value = 'Yeshwanthpur Mandi';

  @override
  void initState() {
    super.initState();
    _preloadTranslations();
  }

  Future<void> _preloadTranslations() async {
    await preloadTranslations(['Yeshwanthpur Mandi', 'Kolar', 'Mysore']);
  }

  @override
  Widget build(BuildContext context) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: value,
        items: [
          DropdownMenuItem(
            value: 'Yeshwanthpur Mandi',
            child: Text(tr('Yeshwanthpur Mandi')),
          ),
          DropdownMenuItem(value: 'Kolar', child: Text(tr('Kolar'))),
          DropdownMenuItem(value: 'Mysore', child: Text(tr('Mysore'))),
        ],
        onChanged: (v) => setState(() => value = v ?? value),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}

class _PriceCard extends StatefulWidget {
  const _PriceCard({
    required this.name,
    required this.local,
    required this.grade,
    required this.price,
    required this.prevPrice,
    required this.changeLabel,
    required this.positive,
    required this.volume,
    required this.pred7d,
    required this.seasonHigh,
    required this.seasonLow,
    required this.mandis,
  });
  final String name, local, grade, price, prevPrice, changeLabel;
  final bool positive;
  final String volume, pred7d, seasonHigh, seasonLow;
  final List<(String, String, String)> mandis; // (mandi, price, grade)

  @override
  State<_PriceCard> createState() => _PriceCardState();
}

class _PriceCardState extends State<_PriceCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Get emoji and color based on crop name
    final categoryInfo = _getCategoryInfo(widget.name);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .3),
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: categoryInfo.$2,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: categoryInfo.$2.withValues(alpha: 0.3),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: categoryInfo.$2.withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      categoryInfo.$1,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(widget.name),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        tr(
                          TextNormalizer.cropName(
                            widget.name,
                            local: widget.local,
                          ),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tr(widget.grade),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: widget.positive
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: widget.positive
                          ? Colors.green.shade200
                          : Colors.red.shade200,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.positive
                            ? Icons.trending_up
                            : Icons.trending_down,
                        size: 12,
                        color: widget.positive
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        widget.changeLabel,
                        style: TextStyle(
                          color: widget.positive
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  widget.price,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Text(tr('per kg'), style: theme.textTheme.bodySmall),
                const Spacer(),
                Text(
                  tr('Prev: ${widget.prevPrice}'),
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _KeyValue('Volume', widget.volume)),
                Expanded(child: _KeyValue('7D Pred.', widget.pred7d)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        tr('High: '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        widget.seasonHigh,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.red,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        tr('Low: '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        widget.seasonLow,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.green,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Available at Mandis:',
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
            const SizedBox(height: 4),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(
                children: [
                  for (final m in widget.mandis) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            m.$1,
                            style: const TextStyle(fontSize: 11),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        _Badge(
                          m.$2,
                          color: theme.colorScheme.surfaceContainerHighest,
                        ),
                        const SizedBox(width: 4),
                        _Badge(
                          m.$3,
                          color: theme.colorScheme.surfaceContainerHighest,
                        ),
                      ],
                    ),
                    if (m != widget.mandis.last)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Divider(height: 1, color: theme.dividerColor),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.notifications_none, size: 16),
                    label: const Text('Alert', style: TextStyle(fontSize: 11)),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(8),
                    minimumSize: const Size(40, 36),
                  ),
                  child: const Icon(Icons.bookmark_border, size: 16),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to get emoji and color for crop category
  (String, Color) _getCategoryInfo(String cropName) {
    final name = cropName.toLowerCase();

    if (name.contains('tomato')) {
      return ('🍅', const Color(0xFFFFE5E5));
    } else if (name.contains('onion')) {
      return ('🧅', const Color(0xFFFFF8E1));
    } else if (name.contains('rice')) {
      return ('🌾', const Color(0xFFFFF3CD));
    } else if (name.contains('sugarcane')) {
      return ('🌿', const Color(0xFFE8F5E9));
    } else if (name.contains('cotton')) {
      return ('🌸', const Color(0xFFFFF0F5));
    } else if (name.contains('potato')) {
      return ('🥔', const Color(0xFFFFF8E1));
    } else if (name.contains('wheat')) {
      return ('🌾', const Color(0xFFFFECB3));
    } else if (name.contains('corn') || name.contains('maize')) {
      return ('🌽', const Color(0xFFFFF8DC));
    } else if (name.contains('pepper') || name.contains('chili')) {
      return ('🌶️', const Color(0xFFFFEBEE));
    } else if (name.contains('banana')) {
      return ('🍌', const Color(0xFFFFFDE7));
    } else if (name.contains('mango')) {
      return ('🥭', const Color(0xFFFFECB3));
    } else if (name.contains('apple')) {
      return ('🍎', const Color(0xFFFFE8E8));
    } else if (name.contains('grape')) {
      return ('🍇', const Color(0xFFF3E5F5));
    } else if (name.contains('orange')) {
      return ('🍊', const Color(0xFFFFE0B2));
    } else if (name.contains('carrot')) {
      return ('🥕', const Color(0xFFFFE0B2));
    } else if (name.contains('cabbage')) {
      return ('🥬', const Color(0xFFE8F5E9));
    } else if (name.contains('cauliflower')) {
      return ('🥦', const Color(0xFFF1F8E9));
    } else {
      return ('🌱', const Color(0xFFE8F5E9)); // Default
    }
  }
}

class _KeyValue extends StatefulWidget {
  const _KeyValue(this.label, this.value);
  final String label, value;

  @override
  State<_KeyValue> createState() => _KeyValueState();
}

class _KeyValueState extends State<_KeyValue> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(widget.label),
          style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
        ),
        const SizedBox(height: 1),
        Text(
          widget.value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

// _Pill widget was removed as it was unused.

// ————————————————————————————————————————————————
// Tab 2: Price Predictions
// ————————————————————————————————————————————————

class _PredictionsTab extends StatefulWidget {
  const _PredictionsTab();

  @override
  State<_PredictionsTab> createState() => _PredictionsTabState();
}

class _PredictionsTabState extends State<_PredictionsTab>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return ListView(
      primary: true,
      padding: const EdgeInsets.all(12),
      children: const [
        _GradientBanner(
          title: 'AI Price Predictions',
          subtitle:
              'Advanced machine learning models predict future crop prices based on historical data, weather patterns, and market trends',
          colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
        ),
        SizedBox(height: 12),
        _PredictionsGrid(),
        SizedBox(height: 16),
        _InsightsSection(),
      ],
    );
  }
}

class _PredictionsGrid extends StatefulWidget {
  const _PredictionsGrid();

  @override
  State<_PredictionsGrid> createState() => _PredictionsGridState();
}

class _PredictionsGridState extends State<_PredictionsGrid>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth > 720;
        return GridView.count(
          crossAxisCount: two ? 2 : 1,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: two ? 2.4 : 1.8,
          children: const [
            _ForecastCard(
              title: 'Tomato Price Forecast',
              current: '₹28',
              d7: '₹32',
              d30: '₹35',
              note:
                  'Prices expected to rise due to increased demand and supply constraints.',
            ),
            _ForecastCard(
              title: 'Onion Price Forecast',
              current: '₹18',
              d7: '₹16',
              d30: '₹14',
              note: 'Prices may decline due to oversupply and reduced demand.',
            ),
            _ForecastCard(
              title: 'Potato Price Forecast',
              current: '₹12',
              d7: '₹13',
              d30: '₹15',
              note: 'Prices expected to remain stable with minor fluctuations.',
            ),
            _ForecastCard(
              title: 'Rice Price Forecast',
              current: '₹45',
              d7: '₹47',
              d30: '₹50',
              note:
                  'Prices expected to rise due to demand and supply constraints.',
            ),
          ],
        );
      },
    );
  }
}

class _ForecastCard extends StatefulWidget {
  const _ForecastCard({
    required this.title,
    required this.current,
    required this.d7,
    required this.d30,
    required this.note,
  });
  final String title, current, d7, d30, note;

  @override
  State<_ForecastCard> createState() => _ForecastCardState();
}

class _ForecastCardState extends State<_ForecastCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.orange.shade50,
                  child: const Icon(Icons.local_florist),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr(widget.title),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _KeyValue('Current', widget.current)),
                Expanded(child: _KeyValue('7 Days', widget.d7)),
                Expanded(child: _KeyValue('30 Days', widget.d30)),
              ],
            ),
            const SizedBox(height: 8),
            _ProgressBar(value: 0.85, label: '7-Day Confidence  '),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(tr(widget.note))),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.notifications_none),
                  label: const Text('Price Alert'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.show_chart),
                  label: const Text('Detailed Chart'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GradientBanner extends StatefulWidget {
  const _GradientBanner({
    required this.title,
    required this.subtitle,
    required this.colors,
  });
  final String title, subtitle;
  final List<Color> colors;

  @override
  State<_GradientBanner> createState() => _GradientBannerState();
}

class _GradientBannerState extends State<_GradientBanner>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: widget.colors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(widget.title),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(widget.subtitle),
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatefulWidget {
  const _ProgressBar({required this.value, this.label});
  final double value; // 0..1
  final String? label;

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null)
          Text(tr(widget.label!), style: theme.textTheme.bodySmall),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: widget.value,
            minHeight: 8,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: const AlwaysStoppedAnimation(Color(0xFF1DB954)),
          ),
        ),
      ],
    );
  }
}

class _InsightsSection extends StatefulWidget {
  const _InsightsSection();

  @override
  State<_InsightsSection> createState() => _InsightsSectionState();
}

class _InsightsSectionState extends State<_InsightsSection>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Market Insights & Analysis',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        _InsightCard(
          title: 'Tomato Price Surge',
          body:
              'Tomato prices up 27% due to reduced supply from Andhra Pradesh',
          impact: 'Positive for Karnataka farmers',
          priority: _Badge('High Priority', color: Color(0xFFFFE5E3)),
          recommendation: 'Sell within next 3 days for maximum profit',
          sideColor: Colors.redAccent,
        ),
        const SizedBox(height: 8),
        _InsightCard(
          title: 'Festive Demand Expected',
          body: 'Upcoming festivals will increase vegetable demand by 35%',
          impact: 'Price increase expected',
          priority: _Badge('Medium Priority', color: Color(0xFFFFF1C2)),
          recommendation: 'Hold stock for better prices during festival season',
          sideColor: Colors.orangeAccent,
        ),
      ],
    );
  }
}

class _InsightCard extends StatefulWidget {
  const _InsightCard({
    required this.title,
    required this.body,
    required this.impact,
    required this.priority,
    required this.recommendation,
    required this.sideColor,
  });
  final String title, body, impact, recommendation;
  final Widget priority;
  final Color sideColor;

  @override
  State<_InsightCard> createState() => _InsightCardState();
}

class _InsightCardState extends State<_InsightCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: widget.sideColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(widget.title),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(tr(widget.body)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.info_outline, size: 16),
                        const SizedBox(width: 6),
                        Text(tr('Impact: ${widget.impact}')),
                        const Spacer(),
                        widget.priority,
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.recommend_outlined,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr('Recommendation: ${widget.recommendation}'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Tab 3: Future Crops
// ————————————————————————————————————————————————

class _FutureCropsTab extends StatefulWidget {
  const _FutureCropsTab();

  @override
  State<_FutureCropsTab> createState() => _FutureCropsTabState();
}

class _FutureCropsTabState extends State<_FutureCropsTab>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return ListView(
      primary: true,
      padding: const EdgeInsets.all(12),
      children: const [
        _GradientBanner(
          title: 'Future Crop Recommendations',
          subtitle:
              'AI-powered analysis of market trends, weather patterns, and demand forecasts to recommend the most profitable crops for future planting',
          colors: [Color(0xFF00C853), Color(0xFF2BB673)],
        ),
        SizedBox(height: 12),
        _FutureCropsGrid(),
        SizedBox(height: 16),
        _InvestmentCalculator(),
      ],
    );
  }
}

class _FutureCropsGrid extends StatefulWidget {
  const _FutureCropsGrid();

  @override
  State<_FutureCropsGrid> createState() => _FutureCropsGridState();
}

class _FutureCropsGridState extends State<_FutureCropsGrid>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final three = c.maxWidth > 1100;
        final two = c.maxWidth > 720;
        final cross = three ? 3 : (two ? 2 : 1);
        return GridView.count(
          crossAxisCount: cross,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: two ? 1.55 : 1.25,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: const [
            _FutureCropCard(
              title: 'Bell Pepper',
              local: 'ಬೆಲ್ ಮೆಣಸಿನಕಾಯಿ',
              currentPrice: '₹45',
              predictedPrice: '₹65',
              planting: 'Next 2 weeks',
              harvest: '120 days',
              investment: '₹25,000/acre',
              expectedRevenue: '₹85,000/acre',
              profit: 0.706,
              suitability: 0.92,
              factor: 'High export demand',
              risk: 'Medium Risk',
            ),
            _FutureCropCard(
              title: 'Cherry Tomato',
              local: 'ಚೆರ್ರಿ ಟೊಮೇಟೊ',
              currentPrice: '₹80',
              predictedPrice: '₹120',
              planting: 'Immediate',
              harvest: '90 days',
              investment: '₹30,000/acre',
              expectedRevenue: '₹95,000/acre',
              profit: 0.684,
              suitability: 0.88,
              factor: 'Urban market growth',
              risk: 'Low Risk',
            ),
            _FutureCropCard(
              title: 'Broccoli',
              local: 'ಬ್ರೋಕಲಿ',
              currentPrice: '₹55',
              predictedPrice: '₹75',
              planting: 'Post-monsoon',
              harvest: '80 days',
              investment: '₹35,000/acre',
              expectedRevenue: '₹78,000/acre',
              profit: 0.551,
              suitability: 0.85,
              factor: 'Health consciousness trend',
              risk: 'Medium Risk',
            ),
          ],
        );
      },
    );
  }
}

class _FutureCropCard extends StatefulWidget {
  const _FutureCropCard({
    required this.title,
    required this.local,
    required this.currentPrice,
    required this.predictedPrice,
    required this.planting,
    required this.harvest,
    required this.investment,
    required this.expectedRevenue,
    required this.profit,
    required this.suitability,
    required this.factor,
    required this.risk,
  });
  final String title,
      local,
      currentPrice,
      predictedPrice,
      planting,
      harvest,
      investment,
      expectedRevenue,
      factor,
      risk;
  final double profit, suitability;

  @override
  State<_FutureCropCard> createState() => _FutureCropCardState();
}

class _FutureCropCardState extends State<_FutureCropCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.green.shade50,
                  child: const Icon(Icons.local_florist, color: Colors.green),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(widget.title),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        tr(
                          TextNormalizer.cropName(
                            widget.title,
                            local: widget.local,
                          ),
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _Badge('+44.4%', color: Colors.green.shade50),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _KeyValue('Current Price', widget.currentPrice),
                ),
                Expanded(
                  child: _KeyValue('Predicted Price', widget.predictedPrice),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _KeyValue('Planting Time', widget.planting)),
                Expanded(child: _KeyValue('Harvest Time', widget.harvest)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _KeyValue('Investment', widget.investment)),
                Expanded(
                  child: _KeyValue('Expected Revenue', widget.expectedRevenue),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _ProgressBar(value: widget.profit, label: 'Profit Margin'),
            const SizedBox(height: 8),
            _ProgressBar(
              value: widget.suitability,
              label: 'Weather Suitability',
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.key, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(tr('Key Factor: ${widget.factor}'))),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _Badge(widget.risk, color: Colors.orange.shade50),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.play_circle_outline),
                  label: const Text('Start Planning'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InvestmentCalculator extends StatefulWidget {
  const _InvestmentCalculator();

  @override
  State<_InvestmentCalculator> createState() => _InvestmentCalculatorState();
}

class _InvestmentCalculatorState extends State<_InvestmentCalculator>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.attach_money, color: Colors.green),
                const SizedBox(width: 6),
                Text(
                  'Investment Calculator',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, c) {
                final two = c.maxWidth > 700;
                final cropField = DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Select Crop',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Tomato', child: Text('Tomato')),
                    DropdownMenuItem(value: 'Onion', child: Text('Onion')),
                    DropdownMenuItem(value: 'Rice', child: Text('Rice')),
                  ],
                  onChanged: (_) {},
                  borderRadius: BorderRadius.circular(12),
                );
                final sizeField = TextField(
                  decoration: const InputDecoration(
                    labelText: 'Farm Size (acres)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                );
                final calcBtn = FilledButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.calculate),
                  label: const Text('Calculate ROI'),
                );
                if (two) {
                  return Row(
                    children: [
                      Expanded(child: cropField),
                      const SizedBox(width: 8),
                      Expanded(child: sizeField),
                      const SizedBox(width: 8),
                      calcBtn,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cropField,
                    const SizedBox(height: 8),
                    sizeField,
                    const SizedBox(height: 8),
                    calcBtn,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Tab 4: Mandi Locations
// ————————————————————————————————————————————————

class _MandiLocationsTab extends StatelessWidget {
  const _MandiLocationsTab();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return ListView(
      primary: true,
      padding: const EdgeInsets.all(12),
      children: const [
        _GradientBanner(
          title: 'Nearby Mandi Locations',
          subtitle:
              'Find the best markets near you with real-time pricing and trade volume information',
          colors: [Color(0xFFFF6A00), Color(0xFFFFB347)],
        ),
        SizedBox(height: 12),
        _MandiHeader(),
        SizedBox(height: 12),
        _MandiGrid(),
      ],
    );
  }
}

class _MandiHeader extends StatelessWidget {
  const _MandiHeader();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 20,
          runSpacing: 10,
          children: const [
            _IconStat(
              icon: Icons.place_outlined,
              label: 'Bangalore\n5 km from you',
            ),
            _IconStat(
              icon: Icons.access_time,
              label: '6:00 AM - 2:00 PM\nOpen',
            ),
            _IconStat(
              icon: Icons.group_outlined,
              label: '156 Traders\nActive today',
            ),
            _IconStat(
              icon: Icons.inventory_2_outlined,
              label: '2,500 tonnes\nDaily volume',
            ),
          ],
        ),
      ),
    );
  }
}

class _MandiGrid extends StatelessWidget {
  const _MandiGrid();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth > 900;
        return GridView.count(
          crossAxisCount: two ? 2 : 1,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: two ? 2.5 : 2.3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: const [
            _MandiCard(
              name: 'Yeshwanthpur Mandi',
              city: 'Bangalore',
              distance: '5 km',
              volume: '2,500 tonnes',
              time: '6:00 AM - 2:00 PM',
              open: true,
            ),
            _MandiCard(
              name: 'Kolar Market Yard',
              city: 'Kolar',
              distance: '45 km',
              volume: '1,800 tonnes',
              time: '5:30 AM - 1:00 PM',
              open: true,
            ),
            _MandiCard(
              name: 'Mysore Wholesale Market',
              city: 'Mysore',
              distance: '120 km',
              volume: '3,200 tonnes',
              time: '6:00 AM - 1:30 PM',
              open: true,
            ),
            _MandiCard(
              name: 'Hassan APMC',
              city: 'Hassan',
              distance: '180 km',
              volume: '1,200 tonnes',
              time: '6:00 AM - 2:00 PM',
              open: false,
            ),
          ],
        );
      },
    );
  }
}

class _MandiCard extends StatelessWidget {
  const _MandiCard({
    required this.name,
    required this.city,
    required this.distance,
    required this.volume,
    required this.time,
    required this.open,
  });
  final String name, city, distance, volume, time;
  final bool open;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(city, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                _Badge(
                  open ? 'Open' : 'Closed',
                  color: open ? Colors.green.shade50 : Colors.red.shade50,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _KeyValue('Location', city)),
                Expanded(child: _KeyValue('Distance', distance)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _KeyValue('Daily Volume', volume)),
                Expanded(child: _KeyValue('Timing', time)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.directions),
                    label: const Text('Get Directions'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.call),
                  label: const Text('Contact'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Tab 5: Analytics
// ————————————————————————————————————————————————

class _AnalyticsTab extends StatelessWidget {
  const _AnalyticsTab();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return ListView(
      primary: true,
      padding: const EdgeInsets.all(12),
      children: const [
        _GradientBanner(
          title: 'Market Analytics & Insights',
          subtitle:
              'Comprehensive market analysis with advanced charts and predictive insights',
          colors: [Color(0xFF8A2387), Color(0xFFE94057)],
        ),
        SizedBox(height: 12),
        _AlertsSection(),
        SizedBox(height: 16),
        _TopListsSection(),
        SizedBox(height: 16),
        _SummaryCard(),
      ],
    );
  }
}

class _AlertsSection extends StatelessWidget {
  const _AlertsSection();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text('Active Price Alerts'),
        SizedBox(height: 8),
        _AlertItem(
          crop: 'Tomato',
          status: 'Approaching',
          target: '₹30',
          current: '₹28',
          color: Colors.green,
        ),
        SizedBox(height: 8),
        _AlertItem(
          crop: 'Cotton',
          status: 'Below Target',
          target: '₹90',
          current: '₹85',
          color: Colors.orange,
        ),
        SizedBox(height: 8),
        _AlertItem(
          crop: 'Rice',
          status: 'Above Target',
          target: '₹40',
          current: '₹45',
          color: Colors.blue,
        ),
      ],
    );
  }
}

class _AlertItem extends StatelessWidget {
  const _AlertItem({
    required this.crop,
    required this.status,
    required this.target,
    required this.current,
    required this.color,
  });
  final String crop, status, target, current;
  final Color color;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Badge(status, color: Colors.amber.shade50),
              const SizedBox(width: 8),
              Text(
                crop,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.visibility_off_outlined),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Target: $target  |  Current: $current',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
          const SizedBox(height: 6),
          _ProgressBar(value: 0.6, label: null),
        ],
      ),
    );
  }
}

class _TopListsSection extends StatelessWidget {
  const _TopListsSection();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth > 900;
        final ch = [
          _ListPanel(
            title: 'Top Performers (24h)',
            color: Colors.green.shade50,
            items: const [
              ('Tomato', '₹28/kg', '+27.3%'),
              ('Rice', '₹45/kg', '+7.1%'),
              ('Sugarcane', '₹3.2/kg', '+6.7%'),
            ],
          ),
          _ListPanel(
            title: 'Declining Prices (24h)',
            color: Colors.red.shade50,
            items: const [
              ('Onion', '₹18/kg', '-10.0%'),
              ('Cotton', '₹85/kg', '-3.4%'),
            ],
          ),
        ];
        if (two) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: ch[0]),
              const SizedBox(width: 12),
              Expanded(child: ch[1]),
            ],
          );
        }
        return Column(children: [ch[0], const SizedBox(height: 12), ch[1]]);
      },
    );
  }
}

class _ListPanel extends StatelessWidget {
  const _ListPanel({
    required this.title,
    required this.color,
    required this.items,
  });
  final String title;
  final Color color;
  final List<(String, String, String)> items;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.trending_up,
                  color: color.computeLuminance() > 0.5
                      ? Colors.green
                      : Colors.green,
                ),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...items.map(
              (e) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(e.$1)),
                    Text(e.$2),
                    const SizedBox(width: 8),
                    _Badge(e.$3, color: Colors.white),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 10,
          children: const [
            _SummaryMetric(label: 'Crops Rising', value: '67%'),
            _SummaryMetric(label: 'Crops Falling', value: '23%'),
            _SummaryMetric(label: 'Stable Prices', value: '10%'),
            _SummaryMetric(label: 'Total Volume', value: '₹2.45Cr'),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});
  final String label, value;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 160,
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(label, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Shared small widgets
// ————————————————————————————————————————————————

class _IconStat extends StatelessWidget {
  const _IconStat({required this.icon, required this.label});
  final IconData icon;
  final String label;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon),
        const SizedBox(width: 8),
        Text(label, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.color});
  final String text;
  final Color? color;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color ?? theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
      ),
    );
  }
}
