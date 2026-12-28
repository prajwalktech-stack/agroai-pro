/// Crop Selection Screen with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This screen uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Local fallback translations provide instant UI
/// rendering for 100+ crop names and categories across all 5 languages.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '/app/app_routes.dart';
import '/services/translation/translation_mixin.dart';
import '/app/local_store.dart';
import '/services/user_type_service.dart';
import 'post_crop_onboarding_screen.dart';
import '/services/voice_assistant.dart';

class CropSelectionScreen extends StatefulWidget {
  const CropSelectionScreen({super.key});

  @override
  State<CropSelectionScreen> createState() => _CropSelectionScreenState();
}

class _CropSelectionScreenState extends State<CropSelectionScreen>
    with TranslationMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  // Track which categories are expanded
  final Map<String, bool> _expandedCategories = {
    'Fruits': false,
    'Vegetables': false,
    'Cash Crops': false,
    'Spices': false,
    'Oil Seeds': false,
    'Cereals': false,
    'Pulses': false,
    'Plantation Crops': false,
    'Fodder': false,
    'Flowers': false,
  };

  // Categorized crops data structure
  final Map<String, List<(String, String)>> categorizedCrops = {
    'Fruits': [
      ('Apple', '🍎'),
      ('Banana', '🍌'),
      ('Peach', '🍑'),
      ('Pear', '🍐'),
      ('Citrus', '🍊'),
      ('Lemon', '🍋'),
      ('Sweet Orange', '🍊'),
      ('Mandarin Orange', '🍊'),
      ('Grape', '🍇'),
      ('Wine Grapes', '🍇'),
      ('Mango', '🥭'),
      ('Melon', '🍈'),
      ('Watermelon', '🍉'),
      ('Papaya', '🥭'),
      ('Dragon Fruit', '🐉'),
      ('Guava', '🥝'),
      ('Strawberry', '🍓'),
      ('Currant', '🫐'),
      ('Cherry', '🍒'),
      ('Apricot', '🍑'),
      ('Pineapple', '🍍'),
      ('Sapota', '🥝'),
      ('Custard Apple', '🍏'),
      ('Pomegranate', '❤️'),
    ],
    'Vegetables': [
      ('Brinjal', '🍆'),
      ('Cabbage', '🥬'),
      ('Carrot', '🥕'),
      ('Cauliflower', '🥦'),
      ('Cucumber', '🥒'),
      ('Zucchini', '🥒'),
      ('Tomato', '🍅'),
      ('Bitter Gourd', '🌶️'),
      ('Green Chilli', '🌶️'),
      ('Capsicum', '🫑'),
      ('Onion', '🧅'),
      ('Okra', '🥒'),
      ('Pumpkin', '🎃'),
      ('Sugar Beet', '🥬'),
    ],
    'Cash Crops': [
      ('Coffee', '☕'),
      ('Cotton', '🧶'),
      ('Tobacco', '🍂'),
      ('Sugarcane', '🎋'),
      ('Ratoon Sugarcane', '🎋'),
      ('Peanut (Groundnut)', '🥜'),
      ('Pistachio', '🌰'),
      ('Cashew', '🌰'),
      ('Olive', '🫒'),
    ],
    'Spices': [
      ('Ginger', '🫚'),
      ('Turmeric', '🟧'),
      ('Cumin', '🌿'),
      ('Coriander', '🌿'),
      ('Garlic', '🧄'),
      ('Dry Chilli', '🌶️'),
    ],
    'Oil Seeds': [
      ('Mustard', '🌱'),
      ('Groundnut', '🥜'),
      ('Sesame', '🌿'),
      ('Castor', '🪵'),
    ],
    'Cereals': [
      ('Barley', '🌾'),
      ('Wheat', '🌾'),
      ('Rice', '🌾'),
      ('Paddy', '🌾'),
      ('Maize', '🌽'),
      ('Millet', '🌾'),
      ('Bajra', '🌾'),
      ('Jowar', '🌾'),
      ('Sorghum', '🌾'),
      ('Potato', '🥔'),
      ('Sweet Potato', '🍠'),
    ],
    'Pulses': [
      ('Pea', '🫛'),
      ('Green Pea', '🫛'),
      ('Red Gram', '🫛'),
      ('Pigeon Pea', '🫛'),
      ('Black Gram', '⚫'),
      ('Green Gram', '🟢'),
      ('Bengal Gram', '🟡'),
      ('Chickpea & Gram', '🫘'),
      ('Soybean', '🫘'),
      ('Lentil', '🫘'),
    ],
    'Plantation Crops': [('Tea', '🍵')],
    'Fodder': [('Napier Hybrid', '🌱')],
    'Flowers': [('Chrysanthemum', '🌸'), ('Rose', '🌹'), ('Marigold', '🌼')],
  };

  final Set<String> _selected = {};

  // Flattened crops list for backward compatibility
  late final List<(String, String)> crops;

  @override
  void initState() {
    super.initState();
    // Initialize flattened crops list from categorized data
    crops = [];
    for (final category in categorizedCrops.values) {
      crops.addAll(category);
    }
    _restore();
    _preloadTranslations();
  }

  Future<void> _preloadTranslations() async {
    await preloadTranslations([
      // UI Labels
      'Select your crop.', 'Select up to 10 crops you are interested in.',
      'All Crops', 'Search crop', 'Clear', 'No crops found', 'Save',

      // Categories
      'Fruits', 'Vegetables', 'Cash Crops', 'Spices', 'Oil Seeds',
      'Cereals', 'Pulses', 'Plantation Crops', 'Fodder', 'Flowers',

      // All crop names (100+ crops)
      'Apple', 'Banana', 'Peach', 'Pear', 'Citrus', 'Lemon', 'Sweet Orange',
      'Mandarin Orange', 'Grape', 'Wine Grapes', 'Mango', 'Melon', 'Watermelon',
      'Papaya', 'Dragon Fruit', 'Guava', 'Strawberry', 'Currant', 'Cherry',
      'Apricot', 'Pineapple', 'Sapota', 'Custard Apple', 'Pomegranate',
      'Brinjal', 'Cabbage', 'Carrot', 'Cauliflower', 'Cucumber', 'Zucchini',
      'Tomato', 'Bitter Gourd', 'Green Chilli', 'Capsicum', 'Onion', 'Okra',
      'Pumpkin', 'Sugar Beet', 'Coffee', 'Cotton', 'Tobacco', 'Sugarcane',
      'Ratoon Sugarcane', 'Peanut (Groundnut)', 'Pistachio', 'Cashew', 'Olive',
      'Ginger', 'Turmeric', 'Cumin', 'Coriander', 'Garlic', 'Dry Chilli',
      'Mustard', 'Groundnut', 'Sesame', 'Castor', 'Barley', 'Wheat', 'Rice',
      'Paddy', 'Maize', 'Millet', 'Bajra', 'Jowar', 'Sorghum', 'Potato',
      'Sweet Potato', 'Pea', 'Green Pea', 'Red Gram', 'Pigeon Pea',
      'Black Gram', 'Green Gram', 'Bengal Gram', 'Chickpea & Gram', 'Soybean',
      'Lentil', 'Tea', 'Napier Hybrid', 'Chrysanthemum', 'Rose', 'Marigold',
    ]);
  }

  Future<void> _restore() async {
    final j = await LocalStore.loadProfile();
    final list = (j?['crops'] as List?)?.whereType<String>().toList() ?? [];
    if (!mounted) return;
    setState(() => _selected.addAll(list));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ignore: unused_element
  void _handleSelectAll() {
    // ignore: unused_element
    setState(() {
      _selected
        ..clear()
        ..addAll(crops.map((e) => e.$1));
    });
  }

  // ignore: unused_element
  void _handleClearAll() {
    setState(() => _selected.clear());
  }

  Widget _buildCategorizedList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
      itemCount: categorizedCrops.length,
      itemBuilder: (context, index) {
        final category = categorizedCrops.keys.elementAt(index);
        final cropsInCategory = categorizedCrops[category]!;
        final isExpanded = _expandedCategories[category] ?? false;

        return Column(
          children: [
            _CategoryTile(
              title: category,
              isExpanded: isExpanded,
              onTap: () {
                setState(() {
                  _expandedCategories[category] = !isExpanded;
                });
              },
            ),
            if (isExpanded)
              Padding(
                padding: const EdgeInsets.only(left: 16, bottom: 16),
                child: _buildCropGrid(cropsInCategory),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSearchResults() {
    final filteredCrops = crops
        .where((crop) => crop.$1.toLowerCase().contains(_query))
        .toList();

    if (filteredCrops.isEmpty) {
      return Center(child: Text(tr('No crops found')));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
      children: [_buildCropGrid(filteredCrops)],
    );
  }

  Widget _buildCropGrid(List<(String, String)> cropsList) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 1,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: cropsList.length,
      itemBuilder: (context, index) {
        final (name, emoji) = cropsList[index];
        final isSelected = _selected.contains(name);

        return _CropItem(
          name: name,
          emoji: emoji,
          isSelected: isSelected,
          onTap: () {
            setState(() {
              if (isSelected) {
                _selected.remove(name);
              } else {
                if (_selected.length < 10) {
                  _selected.add(name);
                }
              }
            });
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Voice hint for crop selection: ensure TTS locale is initialized for selected app language
    final localeCode = Localizations.localeOf(context).languageCode;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await VoiceAssistant.instance.init(locale: localeCode);
      VoiceAssistant.instance.speakKey(
        'crop_selection_hint',
        locale: localeCode,
      );
    });

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Select your crop.'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 28,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('Select up to 10 crops you are interested in.'),
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            // All Crops section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('All Crops'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Search field
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: TextField(
                      key: const Key('crop_search_field'),
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: tr('Search crop'),
                        hintStyle: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 16,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: cs.onSurfaceVariant,
                          size: 24,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: tr('Clear'),
                                icon: Icon(
                                  Icons.clear,
                                  color: cs.onSurfaceVariant,
                                ),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                      onChanged: (v) =>
                          setState(() => _query = v.trim().toLowerCase()),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Categories list
            Expanded(
              child: _query.isNotEmpty
                  ? _buildSearchResults()
                  : _buildCategorizedList(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: Container(
          height: 56,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF4CAF50),
            borderRadius: BorderRadius.circular(28),
          ),
          child: FilledButton(
            onPressed: _selected.isEmpty
                ? null
                : () async {
                    final navigator = Navigator.of(context);

                    // Save to local storage
                    final prev = await LocalStore.loadProfile() ?? {};
                    final updatedProfile = {
                      ...prev,
                      'crops': _selected.toList(),
                    };
                    await LocalStore.saveProfile(updatedProfile);

                    // Save to Firebase
                    final currentUser = FirebaseAuth.instance.currentUser;
                    if (currentUser != null) {
                      await UserTypeService.saveUserProfile(
                        userId: currentUser.uid,
                        profileData: updatedProfile,
                        userType: 'farmer',
                      );
                    }

                    if (!mounted) return;
                    final prefs = await SharedPreferences.getInstance();
                    final seen =
                        prefs.getBool(PostCropOnboardingPrefs.seenKey) ?? false;
                    if (seen) {
                      navigator.pushNamedAndRemoveUntil(
                        AppRoutes.home,
                        (r) => false,
                      );
                    } else {
                      navigator.push(
                        MaterialPageRoute(
                          builder: (_) => const PostCropOnboardingScreen(),
                        ),
                      );
                    }
                  },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              elevation: 0,
            ),
            child: Text(
              tr('Save'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

// Category header tile with expansion
class _CategoryTile extends StatefulWidget {
  final String title;
  final bool isExpanded;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.title,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Text(
              tr(widget.title),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            Icon(
              widget.isExpanded
                  ? Icons.keyboard_arrow_up
                  : Icons.keyboard_arrow_down,
              color: const Color(0xFF4CAF50),
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}

// Individual crop item
class _CropItem extends StatefulWidget {
  final String name;
  final String emoji;
  final bool isSelected;
  final VoidCallback onTap;

  const _CropItem({
    required this.name,
    required this.emoji,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_CropItem> createState() => _CropItemState();
}

class _CropItemState extends State<_CropItem> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: widget.isSelected
                  ? const Color(0xFF4CAF50).withValues(alpha: 0.1)
                  : Colors.grey.shade100,
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.isSelected
                    ? const Color(0xFF4CAF50)
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: Center(
              child: Text(widget.emoji, style: const TextStyle(fontSize: 28)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr(widget.name),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.normal,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
