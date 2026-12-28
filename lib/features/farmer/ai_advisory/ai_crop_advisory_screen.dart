// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'services/crop_database.dart';
import 'services/crop_advisory_ai_service.dart';
import 'models/crop_data.dart';
import 'crop_detail_screen.dart';
import '/services/translation/translation_mixin.dart';
import '/widgets/translated_text.dart';

class AiCropAdvisoryScreen extends StatelessWidget {
  const AiCropAdvisoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        title: TranslatedText(
          'Crop Advisory',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: cs.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: false,
        actions: const [
          _LocationChip(label: 'India'),
          SizedBox(width: 8),
        ],
      ),
      body: const _Body(),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body();
  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> with TranslationMixin {
  String _seasonKey = 'all'; // one of: all|kharif|rabi|zaid
  final String _categoryKey = 'all'; // all or specific category
  String _query = '';
  bool _showAISearch = false; // Toggle between database and AI

  @override
  void initState() {
    super.initState();
    _preloadAICropAdvisoryTranslations();
  }

  /// Preload all translations for AI crop advisory screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadAICropAdvisoryTranslations() {
    // Screen title and navigation
    tr('Crop Advisory');
    tr('Back');
    tr('Home');
    tr('Close');
    tr('Return');

    // Mode tabs
    tr('Database Crops');
    tr('AI Search');
    tr('Database');
    tr('AI');
    tr('Search');
    tr('crops');
    tr('available');

    // Seasons
    tr('All Seasons');
    tr('Kharif (Monsoon Season)');
    tr('Rabi (Winter Season)');
    tr('Zaid (Summer Season)');
    tr('Summer');
    tr('Winter');
    tr('Monsoon');
    tr('Kharif');
    tr('Rabi');
    tr('Zaid');
    tr('Season');
    tr('All');

    // Search and filters
    tr('Search crops… (e.g., Rice, Wheat)');
    tr('Search any crop (e.g., Sunflower, Cabbage)');
    tr('Type crop name or question');
    tr('Search');
    tr('Filter');
    tr('Sort');
    tr('Category');

    // Crop selection
    tr('Select Your Crop');
    tr('crops available');
    tr('Select from');
    tr('Available Crops');
    tr('Hide Crop Selector');
    tr('Hide Crop List');
    tr('Selected');
    tr('Select crops');
    tr('Choose crop');

    // Natural farming techniques
    tr('Natural Farming Techniques');
    tr('Grow organically, sustainably');
    tr('Organic Fertilizers');
    tr('Boost soil health naturally');
    tr('Integrated Pest Management');
    tr('Eco-friendly pest control');
    tr('Water Conservation');
    tr('Save water, grow more');

    // AI features
    tr('Ask AI about any crop');
    tr('Get instant AI-powered guidance');
    tr('Ask AI About Any Crop');
    tr('Get instant AI-powered crop guidance');
    tr('Ask about cultivation');
    tr('AI Generated Crops');
    tr('Generate AI Info');
    tr('AI Assistant');
    tr('AI Recommendations');

    // Crop attributes
    tr('Duration');
    tr('Water Need');
    tr('Difficulty');
    tr('View Details');
    tr('View Full Details');
    tr('Full Details');
    tr('More Info');
    tr('Details');

    // Water requirements
    tr('Very High');
    tr('High');
    tr('Medium');
    tr('Low');
    tr('Very Low');
    tr('Minimal');

    // Difficulty levels
    tr('Easy');
    tr('Hard');
    tr('Moderate');
    tr('Expert');
    tr('Beginner');
    tr('Intermediate');
    tr('Advanced');

    // Categories
    tr('Fruits');
    tr('Vegetables');
    tr('Cereals');
    tr('Pulses');
    tr('Cash Crops');
    tr('Spices');
    tr('Oil Seeds');
    tr('Plantation Crops');
    tr('Flowers');
    tr('Herbs');
    tr('Medicinal');

    // Status messages
    tr('Loading...');
    tr('Please wait...');
    tr('Processing');
    tr('Generating AI information...');
    tr('Generating crop information...');
    tr('Processing crops');
    tr('Success');
    tr('Complete');
    tr('Ready');

    // Error messages
    tr('Error');
    tr('Try again');
    tr('Please enter a crop name');
    tr('Please select at least one crop');
    tr('Failed to generate information for selected crops');
    tr('Generation failed:');
    tr('Failed to generate:');
    tr('Failed');
    tr('No connection');
    tr('Retry');

    // Empty states
    tr('No crops generated yet');
    tr('Select crops from list or search to generate AI info');
    tr('No results');
    tr('No crops found');
    tr('Try different search');
    tr('No data');

    // Actions
    tr('Generate');
    tr('Clear');
    tr('Cancel');
    tr('Save');
    tr('Share');
    tr('Export');
    tr('Refresh');
    tr('Update');

    // Dialog and prompts
    tr('Enter Crop Name');
    tr('e.g., Sunflower, Cabbage, Cucumber...');
    tr('Tip: AI will generate comprehensive farming info');
    tr(
      'AI will generate comprehensive farming information including NPK requirements, growth stages, diseases, and tips.',
    );
    tr('Crop name');
    tr('Enter name');

    // Crop information labels
    tr('Duration:');
    tr('Water Need:');
    tr('Difficulty:');
    tr('Season:');
    tr('Category:');
    tr('Climate:');
    tr('Soil Type:');
    tr('NPK Requirements');
    tr('Growth Stages');
    tr('Diseases');
    tr('Pests');
    tr('Tips');
    tr('Best Practices');

    // Additional farming terms
    tr('Cultivation');
    tr('Harvesting');
    tr('Sowing');
    tr('Irrigation');
    tr('Fertilization');
    tr('Pest Control');
    tr('Disease Management');
    tr('Yield');
    tr('Profit');
    tr('Market');

    // Time periods
    tr('days');
    tr('weeks');
    tr('months');
    tr('year');
    tr('Daily');
    tr('Weekly');
    tr('Monthly');
    tr('Annual');

    // Quality indicators
    tr('Good');
    tr('Better');
    tr('Best');
    tr('Excellent');
    tr('Poor');
    tr('Fair');
    tr('Average');

    // Location
    tr('India');
    tr('Location');
    tr('Region');
    tr('State');
    tr('District');

    // Additional UI elements
    tr('Hide');
    tr('Show');
    tr('Expand');
    tr('Collapse');
    tr('More');
    tr('Less');
    tr('All');
    tr('None');

    // Crop count indicators
    tr('crops available');
    tr('Selected: ');
    tr('Total: ');

    // AI-specific terms
    tr('AI-powered');
    tr('AI Generated');
    tr('Machine Learning');
    tr('Intelligent');
    tr('Smart');
    tr('Automated');
    tr('Instant');
    tr('Real-time');

    // Technique-specific terms
    tr('Organic');
    tr('Natural');
    tr('Sustainable');
    tr('Eco-friendly');
    tr('Traditional');
    tr('Modern');
    tr('Scientific');
    tr('Innovative');

    // Advisory terms
    tr('Advisory');
    tr('Guidance');
    tr('Recommendations');
    tr('Suggestions');
    tr('Tips');
    tr('Help');
    tr('Support');
    tr('Assistance');

    debugPrint('✅ AI Crop Advisory Screen: All translations preloaded');
  }

  List<CropData> get _all => CropDatabase.getAllCrops();

  List<CropData> get _filtered {
    final q = _query.trim().toLowerCase();
    return _all.where((c) {
      final categoryOk = _categoryKey == 'all' || c.category == _categoryKey;
      final seasonOk =
          _seasonKey == 'all' ||
          c.season.toLowerCase().contains(_seasonKey.toLowerCase());
      final queryOk = q.isEmpty || c.name.toLowerCase().contains(q);
      return categoryOk && seasonOk && queryOk;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // Mode Toggle Tabs
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    icon: Icons.storage,
                    label: 'Database Crops',
                    count: _all.length,
                    isSelected: !_showAISearch,
                    onTap: () => setState(() => _showAISearch = false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ModeTab(
                    icon: Icons.auto_awesome,
                    label: 'AI Search',
                    count: null,
                    isSelected: _showAISearch,
                    onTap: () => setState(() => _showAISearch = true),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Content based on selected mode
        if (!_showAISearch) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: _SearchRow(
                seasonOptions: [
                  (key: 'all', label: 'All Seasons'),
                  (key: 'kharif', label: 'Kharif (Monsoon Season)'),
                  (key: 'rabi', label: 'Rabi (Winter Season)'),
                  (key: 'zaid', label: 'Zaid (Summer Season)'),
                  (key: 'summer', label: 'Summer'),
                  (key: 'winter', label: 'Winter'),
                  (key: 'monsoon', label: 'Monsoon'),
                ],
                selectedSeasonKey: _seasonKey,
                onSeasonSelected: (s) => setState(() => _seasonKey = s),
                onQueryChanged: (q) => setState(() => _query = q),
                searchHint: 'Search crops… (e.g., Rice, Wheat)',
              ),
            ),
          ),
          const SliverToBoxAdapter(child: _HeroTechniques()),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: 'Select Your Crop',
              subtitle: '(${_filtered.length} crops available)',
            ),
          ),
          _CropGrid(items: _filtered),
        ] else ...[
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverToBoxAdapter(
            child: _AISearchSection(
              selectedCrops: _filtered,
              selectedSeason: _seasonKey,
              searchQuery: _query,
            ),
          ),
        ],

        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }
}

class _SearchRow extends StatelessWidget {
  final String selectedSeasonKey; // one of all|kharif|rabi|zaid
  final List<({String key, String label})> seasonOptions;
  final void Function(String) onSeasonSelected;
  final void Function(String) onQueryChanged;
  final String searchHint;
  const _SearchRow({
    required this.selectedSeasonKey,
    required this.seasonOptions,
    required this.onSeasonSelected,
    required this.onQueryChanged,
    required this.searchHint,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 400;
        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: TextField(
                  onChanged: onQueryChanged,
                  decoration: InputDecoration(
                    hintText: searchHint,
                    prefixIcon: const Icon(Icons.search),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _SquareButton(icon: Icons.tune, onPressed: null),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SeasonDropdown(
                      selectedKey: selectedSeasonKey,
                      options: seasonOptions,
                      onSelected: onSeasonSelected,
                    ),
                  ),
                ],
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: TextField(
                  onChanged: onQueryChanged,
                  decoration: InputDecoration(
                    hintText: searchHint,
                    prefixIcon: const Icon(Icons.search),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _SquareButton(icon: Icons.tune, onPressed: null),
            const SizedBox(width: 8),
            _SeasonDropdown(
              selectedKey: selectedSeasonKey,
              options: seasonOptions,
              onSelected: onSeasonSelected,
            ),
          ],
        );
      },
    );
  }
}

class _SquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  const _SquareButton({required this.icon, this.onPressed});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        onTap: onPressed ?? () {},
        borderRadius: BorderRadius.circular(12),
        child: const SizedBox(width: 44, height: 44, child: Icon(Icons.tune)),
      ),
    );
  }
}

// Mode Tab Widget for switching between Database and AI
class _ModeTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final int? count;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.icon,
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: isSelected ? cs.primaryContainer : cs.surface,
      borderRadius: BorderRadius.circular(12),
      elevation: isSelected ? 2 : 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? cs.primary : cs.outlineVariant,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? cs.primary : cs.onSurface,
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TranslatedText(
                      label,
                      style: TextStyle(
                        color: isSelected ? cs.primary : cs.onSurface,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (count != null)
                      TranslatedText(
                        '$count crops',
                        style: TextStyle(
                          color: isSelected
                              ? cs.primary.withValues(alpha: 0.7)
                              : cs.onSurface.withValues(alpha: 0.5),
                          fontSize: 11,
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
}

// AI Search Section Widget
class _AISearchSection extends StatefulWidget {
  final List<CropData> selectedCrops;
  final String selectedSeason;
  final String searchQuery;

  const _AISearchSection({
    required this.selectedCrops,
    required this.selectedSeason,
    required this.searchQuery,
  });

  @override
  State<_AISearchSection> createState() => _AISearchSectionState();
}

class _AISearchSectionState extends State<_AISearchSection>
    with TranslationMixin {
  final _controller = TextEditingController();
  final _service = CropAdvisoryAIService();
  bool _isLoading = false;
  String? _error;
  final List<CropData> _generatedCrops = [];
  final Set<String> _selectedCropNames = {}; // User selected crops
  bool _showCropSelector = false;

  // Get all available crops from database
  List<CropData> get _allAvailableCrops => CropDatabase.getAllCrops();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Generate AI info for selected crops
  Future<void> _generateForSelectedCrops() async {
    if (_selectedCropNames.isEmpty) {
      setState(() => _error = 'Please select at least one crop');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final List<CropData> generated = [];

      for (final cropName in _selectedCropNames) {
        try {
          final aiCrop = await _service.generateCropInfo(cropName);
          generated.add(aiCrop);
        } catch (e) {
          // Skip failed crops but continue with others
          continue;
        }
      }

      if (mounted) {
        setState(() {
          _generatedCrops.clear();
          _generatedCrops.addAll(generated);
          _isLoading = false;
          if (generated.isEmpty) {
            _error = 'Failed to generate information for selected crops';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Generation failed: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _generateCropInfo() async {
    final cropName = _controller.text.trim();
    if (cropName.isEmpty) {
      setState(() => _error = 'Please enter a crop name');
      return;
    }

    // Check if already generated
    final existing = _generatedCrops
        .where((c) => c.name.toLowerCase() == cropName.toLowerCase())
        .firstOrNull;

    if (existing != null) {
      _navigateToCropDetail(existing);
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final cropData = await _service.generateCropInfo(cropName);
      if (mounted) {
        setState(() {
          _generatedCrops.insert(0, cropData);
          _isLoading = false;
          _controller.clear();
        });
        _navigateToCropDetail(cropData);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to generate: ${e.toString()}';
        });
      }
    }
  }

  void _navigateToCropDetail(CropData crop) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CropDetailScreen(cropData: crop)),
    );
  }

  void _toggleCropSelection(String cropName) {
    setState(() {
      if (_selectedCropNames.contains(cropName)) {
        _selectedCropNames.remove(cropName);
      } else {
        _selectedCropNames.add(cropName);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // AI Search Input Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [cs.primaryContainer, cs.secondaryContainer],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: cs.primary.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TranslatedText(
                            'AI Crop Advisory',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: cs.onPrimaryContainer,
                                ),
                          ),
                          const SizedBox(height: 2),
                          TranslatedText(
                            _isLoading
                                ? 'Generating AI info...'
                                : _selectedCropNames.isNotEmpty
                                ? '${_selectedCropNames.length} crops selected'
                                : 'Select crops or search any crop worldwide',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: cs.onPrimaryContainer.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search Input
                TextField(
                  controller: _controller,
                  enabled: !_isLoading,
                  decoration: InputDecoration(
                    hintText: tr('Search any crop (e.g., Sunflower, Cabbage)'),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _isLoading
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            icon: const Icon(Icons.send),
                            onPressed: _generateCropInfo,
                          ),
                    filled: true,
                    fillColor: cs.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  textCapitalization: TextCapitalization.words,
                  onSubmitted: _isLoading ? null : (_) => _generateCropInfo(),
                ),

                const SizedBox(height: 12),

                // Crop Selector Toggle Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isLoading
                        ? null
                        : () => setState(
                            () => _showCropSelector = !_showCropSelector,
                          ),
                    icon: Icon(
                      _showCropSelector ? Icons.expand_less : Icons.expand_more,
                    ),
                    label: Text(
                      _showCropSelector
                          ? 'Hide Crop List (${_allAvailableCrops.length} crops)'
                          : 'Select from ${_allAvailableCrops.length} Available Crops',
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: cs.primary),
                      foregroundColor: cs.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cs.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: cs.error, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: cs.onErrorContainer,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 14,
                      color: cs.onPrimaryContainer.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TranslatedText(
                        'Select crops from list or search any crop · AI generates complete farming info',
                        style: TextStyle(
                          fontSize: 11,
                          color: cs.onPrimaryContainer.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Crop Selector
          if (_showCropSelector) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.checklist, color: cs.primary, size: 20),
                      const SizedBox(width: 8),
                      TranslatedText(
                        'Select Crops',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (_selectedCropNames.isNotEmpty)
                        TextButton(
                          onPressed: () =>
                              setState(() => _selectedCropNames.clear()),
                          child: TranslatedText('Clear All'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Crops Grid
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _allAvailableCrops.map((crop) {
                      final isSelected = _selectedCropNames.contains(crop.name);
                      return FilterChip(
                        selected: isSelected,
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(crop.emoji),
                            const SizedBox(width: 6),
                            Text(crop.name),
                          ],
                        ),
                        onSelected: _isLoading
                            ? null
                            : (_) => _toggleCropSelection(crop.name),
                        selectedColor: cs.primaryContainer,
                        checkmarkColor: cs.primary,
                        side: BorderSide(
                          color: isSelected ? cs.primary : cs.outlineVariant,
                        ),
                      );
                    }).toList(),
                  ),

                  if (_selectedCropNames.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading
                            ? null
                            : _generateForSelectedCrops,
                        icon: const Icon(Icons.auto_awesome),
                        label: TranslatedText(
                          'Generate AI Info for ${_selectedCropNames.length} Selected Crops',
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: cs.primary,
                          foregroundColor: cs.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Recently Generated Crops
          if (_generatedCrops.isNotEmpty) ...[
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, size: 18, color: cs.primary),
                  const SizedBox(width: 8),
                  TranslatedText(
                    'AI Generated Crops',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: cs.primary,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => setState(() => _generatedCrops.clear()),
                    icon: const Icon(Icons.clear_all, size: 16),
                    label: TranslatedText('Clear'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Generated Crops List (vertical scrolling cards)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: _generatedCrops.length,
              itemBuilder: (context, index) {
                final crop = _generatedCrops[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AIGeneratedCropCard(
                    info: crop,
                    onTap: () => _navigateToCropDetail(crop),
                  ),
                );
              },
            ),
          ] else if (_isLoading) ...[
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  TranslatedText(
                    'Generating AI information...',
                    style: TextStyle(
                      color: cs.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TranslatedText(
                    _selectedCropNames.isNotEmpty
                        ? 'Processing ${_selectedCropNames.length} crops'
                        : 'Please wait...',
                    style: TextStyle(
                      color: cs.onSurface.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.explore,
                    size: 48,
                    color: cs.onSurface.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 12),
                  TranslatedText(
                    'No crops generated yet',
                    style: TextStyle(
                      color: cs.onSurface.withValues(alpha: 0.5),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TranslatedText(
                    'Select crops from list or search to generate AI info',
                    style: TextStyle(
                      color: cs.onSurface.withValues(alpha: 0.4),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SeasonDropdown extends StatelessWidget {
  final String selectedKey;
  final List<({String key, String label})> options;
  final void Function(String) onSelected;
  const _SeasonDropdown({
    required this.selectedKey,
    required this.options,
    required this.onSelected,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    String selectedLabel = options
        .firstWhere(
          (o) => o.key == selectedKey,
          orElse: () => (key: 'all', label: 'All Seasons'),
        )
        .label;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: PopupMenuButton<String>(
        itemBuilder: (context) => [
          for (final o in options)
            PopupMenuItem(value: o.key, child: TranslatedText(o.label)),
        ],
        onSelected: onSelected,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              TranslatedText(selectedLabel),
              const SizedBox(width: 6),
              const Icon(Icons.expand_more),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroTechniques extends StatelessWidget {
  const _HeroTechniques();
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 700;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF81C784), // green 300
              Color(0xFF66BB6A), // green 400
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TranslatedText(
              'Natural Farming Techniques',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: isMobile ? 132 : 136,
              child: isMobile
                  ? ShaderMask(
                      shaderCallback: (Rect rect) {
                        return const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.transparent,
                            Colors.black,
                            Colors.black,
                            Colors.transparent,
                          ],
                          stops: [0.0, 0.06, 0.94, 1.0],
                        ).createShader(rect);
                      },
                      blendMode: BlendMode.dstIn,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: const [
                            SizedBox(width: 8),
                            SizedBox(
                              width: 256,
                              child: _TechniqueCard(
                                icon: Icons.autorenew,
                                title: 'Composting',
                                subtitle:
                                    'Make nutrient-rich compost from kitchen\nwaste and farm residue',
                                footer: 'Improves soil health naturally',
                                dark: true,
                              ),
                            ),
                            SizedBox(width: 12),
                            SizedBox(
                              width: 256,
                              child: _TechniqueCard(
                                icon: Icons.change_circle_outlined,
                                title: 'Crop Rotation',
                                subtitle:
                                    'Alternate different crops to maintain\nsoil fertility',
                                footer: 'Prevents soil depletion',
                                dark: true,
                              ),
                            ),
                            SizedBox(width: 12),
                            SizedBox(
                              width: 256,
                              child: _TechniqueCard(
                                icon: Icons.grass,
                                title: 'Green Manuring',
                                subtitle:
                                    'Use leguminous plants to fix\nnitrogen naturally',
                                footer: 'Reduces fertilizer costs',
                                dark: true,
                              ),
                            ),
                            SizedBox(width: 12),
                            SizedBox(
                              width: 256,
                              child: _TechniqueCard(
                                icon: Icons.pest_control,
                                title: 'Integrated Pest Management',
                                subtitle:
                                    'Natural pest control using\nbeneficial insects',
                                footer: 'Eco-friendly pest control',
                                dark: true,
                              ),
                            ),
                            SizedBox(width: 8),
                          ],
                        ),
                      ),
                    )
                  : Row(
                      children: const [
                        Expanded(
                          child: _TechniqueCard(
                            icon: Icons.autorenew,
                            title: 'Composting',
                            subtitle:
                                'Make nutrient-rich compost from kitchen\nwaste and farm residue',
                            footer: 'Improves soil health naturally',
                            dark: true,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _TechniqueCard(
                            icon: Icons.change_circle_outlined,
                            title: 'Crop Rotation',
                            subtitle:
                                'Alternate different crops to maintain\nsoil fertility',
                            footer: 'Prevents soil depletion',
                            dark: true,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _TechniqueCard(
                            icon: Icons.grass,
                            title: 'Green Manuring',
                            subtitle:
                                'Use leguminous plants to fix\nnitrogen naturally',
                            footer: 'Reduces fertilizer costs',
                            dark: true,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _TechniqueCard(
                            icon: Icons.pest_control,
                            title: 'Integrated Pest Management',
                            subtitle:
                                'Natural pest control using\nbeneficial insects',
                            footer: 'Eco-friendly pest control',
                            dark: true,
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

class _TechniqueCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String footer;
  final bool dark;
  const _TechniqueCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.footer,
    this.dark = false,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(right: 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark
            ? const Color(0xFF2E7D32).withValues(alpha: 0.25)
            : cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: dark
              ? const Color(0xFF2E7D32).withValues(alpha: 0.40)
              : cs.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.20)
                      : cs.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: dark ? Colors.white : cs.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TranslatedText(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: dark ? Colors.white : null,
                  ),
                ),
              ),
            ],
          ),
          TranslatedText(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: dark
                ? Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.95),
                  )
                : null,
          ),
          TranslatedText(
            footer,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: dark ? Colors.white70 : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionHeader({required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        children: [
          TranslatedText(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 8),
          TranslatedText(
            subtitle,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CropGrid extends StatelessWidget {
  final List<CropData> items;
  const _CropGrid({required this.items});
  @override
  Widget build(BuildContext context) {
    int columnsForWidth(double w) {
      if (w < 700) return 1;
      if (w < 1100) return 2;
      return 3;
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      sliver: SliverLayoutBuilder(
        builder: (context, c) {
          final cols = columnsForWidth(c.crossAxisExtent);
          double cardHeight;
          if (cols == 1) {
            cardHeight = 280;
          } else if (cols == 2) {
            cardHeight = 268;
          } else {
            cardHeight = 236;
          }
          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              mainAxisExtent: cardHeight,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final crop = items[index];
              return _CropCard(info: crop);
            }, childCount: items.length),
          );
        },
      ),
    );
  }
}

class _CropCard extends StatelessWidget {
  final CropData info;
  const _CropCard({required this.info});

  Color _badgeColor(BuildContext context, String label) {
    switch (label.toLowerCase()) {
      case 'very high':
        return Colors.red.withValues(alpha: 0.15);
      case 'high':
        return Colors.orange.withValues(alpha: 0.15);
      case 'medium':
        return Colors.blue.withValues(alpha: 0.15);
      case 'easy':
      case 'low':
        return Colors.green.withValues(alpha: 0.15);
      default:
        return Theme.of(context).colorScheme.surfaceContainerHighest;
    }
  }

  Color _badgeText(BuildContext context, String label) {
    switch (label.toLowerCase()) {
      case 'very high':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.blue;
      case 'easy':
      case 'low':
        return Colors.green;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.primary.withValues(alpha: 0.03),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: cs.primary.withValues(alpha: 0.12),
                    child: Text(
                      info.emoji,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  const Spacer(),
                  _Pill(text: info.category),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                info.name,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '${info.season} · ${info.duration}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              _InfoRow(label: 'Duration:', value: info.duration),
              const SizedBox(height: 6),
              _InfoRow(
                label: 'Water Need:',
                valueWidget: _Badge(
                  text: info.waterRequirement,
                  bg: _badgeColor(context, info.waterRequirement),
                  fg: _badgeText(context, info.waterRequirement),
                ),
              ),
              const SizedBox(height: 6),
              _InfoRow(
                label: 'Difficulty:',
                valueWidget: _Badge(
                  text: info.difficulty,
                  bg: _badgeColor(context, info.difficulty),
                  fg: _badgeText(context, info.difficulty),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CropDetailScreen(cropData: info),
                      ),
                    );
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TranslatedText('View Details'),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// AI Generated Crop Card - Flexible height, handles long content
class _AIGeneratedCropCard extends StatelessWidget {
  final CropData info;
  final VoidCallback onTap;
  const _AIGeneratedCropCard({required this.info, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cs.primaryContainer.withValues(alpha: 0.3),
            cs.secondaryContainer.withValues(alpha: 0.3),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.primary.withValues(alpha: 0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with emoji and category
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: cs.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        info.emoji,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            info.name,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: cs.primary,
                                ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: cs.primary),
                            ),
                            child: Text(
                              info.category,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: cs.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // AI Badge
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [cs.primary, cs.secondary],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),

                // Key Information (compact, 2-3 lines max each)
                _buildCompactInfo(
                  context,
                  Icons.wb_sunny,
                  'Season',
                  info.season,
                  Colors.orange,
                ),
                const SizedBox(height: 8),
                _buildCompactInfo(
                  context,
                  Icons.timer,
                  'Duration',
                  info.duration,
                  Colors.purple,
                ),

                const SizedBox(height: 12),

                // View Details Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.visibility, size: 18),
                    label: const TranslatedText('View Full Details'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cs.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactInfo(
    BuildContext context,
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.black87,
                  height: 1.3,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  const _Pill({required this.text});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.primary),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: cs.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const _Badge({required this.text, required this.bg, required this.fg});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? valueWidget;
  const _InfoRow({required this.label, this.value, this.valueWidget})
    : assert(value != null || valueWidget != null);
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: TranslatedText(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: 8),
        valueWidget ??
            Text(value!, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _LocationChip extends StatelessWidget {
  final String label;
  const _LocationChip({required this.label});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.outlineVariant),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            const Icon(Icons.place_outlined, size: 16),
            const SizedBox(width: 6),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class _AICropDialog extends StatefulWidget {
  const _AICropDialog();

  @override
  State<_AICropDialog> createState() => _AICropDialogState();
}

class _AICropDialogState extends State<_AICropDialog> with TranslationMixin {
  final _controller = TextEditingController();
  final _service = CropAdvisoryAIService();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generateCropInfo() async {
    final cropName = _controller.text.trim();
    if (cropName.isEmpty) {
      setState(() => _error = 'Please enter a crop name');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final cropData = await _service.generateCropInfo(cropName);
      if (mounted) {
        Navigator.of(context).pop();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CropDetailScreen(cropData: cropData),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to generate crop info: ${e.toString()}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [cs.primary, cs.secondary],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TranslatedText(
                        'AI Crop Advisory',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TranslatedText(
                        'Generate farming info for any crop',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Input Field
            TextField(
              controller: _controller,
              enabled: !_isLoading,
              decoration: InputDecoration(
                labelText: tr('Enter Crop Name'),
                hintText: tr('e.g., Sunflower, Cabbage, Cucumber...'),
                prefixIcon: const Icon(Icons.grass),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.3),
              ),
              textCapitalization: TextCapitalization.words,
              onSubmitted: _isLoading ? null : (_) => _generateCropInfo(),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: cs.error, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TranslatedText(
                        _error!,
                        style: TextStyle(
                          color: cs.onErrorContainer,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Action Buttons
            if (_isLoading)
              Column(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  TranslatedText(
                    'Generating crop information...',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: cs.primary),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(tr('Cancel')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _generateCropInfo,
                      icon: const Icon(Icons.auto_awesome),
                      label: Text(tr('Generate')),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: cs.primary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 8),

            // Info Text
            if (!_isLoading)
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: cs.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TranslatedText(
                      'AI will generate comprehensive farming information including NPK requirements, growth stages, diseases, and tips.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.5),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
