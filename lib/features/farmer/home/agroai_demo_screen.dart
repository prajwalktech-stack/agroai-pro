import 'package:flutter/material.dart';

import '/app/app_routes.dart';

class AgroAIDemoScreen extends StatefulWidget {
  const AgroAIDemoScreen({super.key});

  @override
  State<AgroAIDemoScreen> createState() => _AgroAIDemoScreenState();
}

class _AgroAIDemoScreenState extends State<AgroAIDemoScreen> {
  static const _categories = [
    'All tools',
    'Crop care',
    'Farm planning',
    'Market & support',
  ];

  static const _features = [
    _DemoFeature(
      title: 'Plant diagnosis',
      description: 'Check a crop photo for pests and disease.',
      category: 'Crop care',
      route: AppRoutes.aiDiseaseDetection,
      icon: Icons.document_scanner_outlined,
      color: Color(0xFF28734A),
    ),
    _DemoFeature(
      title: 'Crop advisory',
      description: 'Explore crop guides and growing advice.',
      category: 'Crop care',
      route: AppRoutes.aiCropAdvisory,
      icon: Icons.menu_book_outlined,
      color: Color(0xFF267C78),
    ),
    _DemoFeature(
      title: 'Soil health',
      description: 'Review soil insights and improvement tools.',
      category: 'Crop care',
      route: AppRoutes.soilHealth,
      icon: Icons.grass_outlined,
      color: Color(0xFF92701D),
    ),
    _DemoFeature(
      title: 'Weather',
      description: 'Check conditions for farm decisions.',
      category: 'Crop care',
      route: AppRoutes.weatherIntelligence,
      icon: Icons.wb_cloudy_outlined,
      color: Color(0xFF39769A),
    ),
    _DemoFeature(
      title: 'Pest alerts',
      description: 'Browse alerts and treatment guidance.',
      category: 'Crop care',
      route: AppRoutes.pestsDiseasesAlerts,
      icon: Icons.notifications_active_outlined,
      color: Color(0xFFB05D3B),
    ),
    _DemoFeature(
      title: 'Pest forecasting',
      description: 'Explore regional pest risk information.',
      category: 'Crop care',
      route: AppRoutes.pestForecasting,
      icon: Icons.bug_report_outlined,
      color: Color(0xFF9B6242),
    ),
    _DemoFeature(
      title: 'Manage fields',
      description: 'Map a field and build your farm record.',
      category: 'Farm planning',
      route: AppRoutes.addField,
      icon: Icons.map_outlined,
      color: Color(0xFF28734A),
    ),
    _DemoFeature(
      title: 'Growth dashboard',
      description: 'Track crop growth and field progress.',
      category: 'Farm planning',
      route: AppRoutes.aiGrowthDashboard,
      icon: Icons.trending_up,
      color: Color(0xFF267C78),
    ),
    _DemoFeature(
      title: 'Fertilizer calculator',
      description: 'Estimate fertilizer needs for your field.',
      category: 'Farm planning',
      route: AppRoutes.fertilizerCalculator,
      icon: Icons.calculate_outlined,
      color: Color(0xFF92701D),
    ),
    _DemoFeature(
      title: 'Crop suggestions',
      description: 'Compare crops for your growing plans.',
      category: 'Farm planning',
      route: AppRoutes.cropRecommendations,
      icon: Icons.spa_outlined,
      color: Color(0xFF39769A),
    ),
    _DemoFeature(
      title: 'Cultivation tips',
      description: 'Find practical, seasonal growing guidance.',
      category: 'Farm planning',
      route: AppRoutes.cultivationTips,
      icon: Icons.lightbulb_outline,
      color: Color(0xFFB05D3B),
    ),
    _DemoFeature(
      title: 'Marketplace',
      description: 'Browse agricultural products and services.',
      category: 'Market & support',
      route: AppRoutes.marketplace,
      icon: Icons.storefront_outlined,
      color: Color(0xFF28734A),
    ),
    _DemoFeature(
      title: 'Nearby markets',
      description: 'Explore market locations on the map.',
      category: 'Market & support',
      route: '/market-map',
      icon: Icons.location_on_outlined,
      color: Color(0xFF267C78),
    ),
    _DemoFeature(
      title: 'Farmer community',
      description: 'Connect with farmers and share questions.',
      category: 'Market & support',
      route: AppRoutes.community,
      icon: Icons.forum_outlined,
      color: Color(0xFF92701D),
    ),
    _DemoFeature(
      title: 'AI assistant',
      description: 'Ask questions and explore farming support.',
      category: 'Market & support',
      route: AppRoutes.aiChatbot,
      icon: Icons.auto_awesome_outlined,
      color: Color(0xFF39769A),
    ),
    _DemoFeature(
      title: 'Government schemes',
      description: 'Browse schemes and support information.',
      category: 'Market & support',
      route: AppRoutes.govtSchemes,
      icon: Icons.account_balance_outlined,
      color: Color(0xFFB05D3B),
    ),
    _DemoFeature(
      title: 'Farm finance',
      description: 'Explore finance and insurance resources.',
      category: 'Market & support',
      route: AppRoutes.financeInsurance,
      icon: Icons.account_balance_wallet_outlined,
      color: Color(0xFF28734A),
    ),
    _DemoFeature(
      title: 'Learning library',
      description: 'Watch agricultural learning videos.',
      category: 'Market & support',
      route: AppRoutes.videoLibrary,
      icon: Icons.play_circle_outline,
      color: Color(0xFF267C78),
    ),
  ];

  String _selectedCategory = 'All tools';

  @override
  Widget build(BuildContext context) {
    final visibleFeatures = _selectedCategory == 'All tools'
        ? _features
        : _features
              .where((feature) => feature.category == _selectedCategory)
              .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F0),
      appBar: AppBar(
        title: const Text('AgroAI Pro demo'),
        backgroundColor: const Color(0xFFF5F6F0),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHero(context)),
          SliverToBoxAdapter(child: _buildSnapshot(context)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Explore the toolkit',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFF21382A),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Choose a feature to open its full app experience.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF66736A),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((category) {
                        final selected = category == _selectedCategory;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = category),
                            selectedColor: const Color(0xFFDCEBDD),
                            backgroundColor: Colors.white,
                            side: BorderSide(
                              color: selected
                                  ? const Color(0xFF28734A)
                                  : const Color(0xFFE0E5DE),
                            ),
                            labelStyle: TextStyle(
                              color: selected
                                  ? const Color(0xFF205839)
                                  : const Color(0xFF59665D),
                              fontWeight: FontWeight.w600,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.crossAxisExtent;
                final columns = width >= 980 ? 3 : (width >= 560 ? 2 : 1);
                return SliverGrid.builder(
                  itemCount: visibleFeatures.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 118,
                  ),
                  itemBuilder: (context, index) => _FeatureTile(
                    feature: visibleFeatures[index],
                    onTap: () => Navigator.of(
                      context,
                    ).pushNamed(visibleFeatures[index].route),
                  ),
                );
              },
            ),
          ),
          SliverToBoxAdapter(child: _buildFooter(context)),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF173F2C), Color(0xFF2C6945)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'INTERACTIVE PRODUCT TOUR',
                      style: TextStyle(
                        color: Color(0xFFD7E9D7),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'A clearer view of\nyour growing season.',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Explore the tools farmers use to plan, protect, and grow.',
                    style: TextStyle(
                      color: Color(0xFFE2ECE2),
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.aiDiseaseDetection),
                    icon: const Icon(Icons.document_scanner_outlined, size: 19),
                    label: const Text('Try plant diagnosis'),
                    style: FilledButton.styleFrom(
                      foregroundColor: const Color(0xFF1E4F34),
                      backgroundColor: const Color(0xFFE6F0D8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: -40,
              top: 24,
              child: IgnorePointer(
                child: Icon(
                  Icons.eco_outlined,
                  size: 190,
                  color: Colors.white.withValues(alpha: 0.055),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSnapshot(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'FARM SNAPSHOT',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: const Color(0xFF526157),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.science_outlined,
                size: 15,
                color: Color(0xFF7C887F),
              ),
              const SizedBox(width: 5),
              Text(
                'Sample data',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: const Color(0xFF7C887F),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE5E9E2)),
            ),
            child: Row(
              children: const [
                Expanded(
                  child: _SnapshotMetric(
                    icon: Icons.thermostat_outlined,
                    label: 'Weather',
                    value: '29°',
                    detail: 'Partly cloudy',
                    color: Color(0xFF39769A),
                  ),
                ),
                SizedBox(height: 66, child: VerticalDivider(width: 1)),
                Expanded(
                  child: _SnapshotMetric(
                    icon: Icons.grass_outlined,
                    label: 'Soil score',
                    value: '78 / 100',
                    detail: 'Good condition',
                    color: Color(0xFF28734A),
                  ),
                ),
                SizedBox(height: 66, child: VerticalDivider(width: 1)),
                Expanded(
                  child: _SnapshotMetric(
                    icon: Icons.map_outlined,
                    label: 'Farm',
                    value: '3 fields',
                    detail: 'Demo profile',
                    color: Color(0xFF92701D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFE9EEE6),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.tune, color: Color(0xFF28734A)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Built around your farm',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: const Color(0xFF21382A),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Open a tool to explore its real screen. Some features may ask for location, a photo, or sign-in.',
                    style: TextStyle(
                      color: Color(0xFF59665D),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SnapshotMetric extends StatelessWidget {
  const _SnapshotMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF66736A),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF21382A),
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF7C887F), fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.feature, required this.onTap});

  final _DemoFeature feature;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: const BorderSide(color: Color(0xFFE5E9E2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: feature.color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(feature.icon, color: feature.color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feature.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF21382A),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      feature.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF66736A),
                        fontSize: 11,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: Color(0xFF7C887F),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoFeature {
  const _DemoFeature({
    required this.title,
    required this.description,
    required this.category,
    required this.route,
    required this.icon,
    required this.color,
  });

  final String title;
  final String description;
  final String category;
  final String route;
  final IconData icon;
  final Color color;
}
