import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/app/local_store.dart';
import '/app/app_routes.dart';
import '/services/translation/translation_mixin.dart';
import '/services/user_type_service.dart';
import '../user_profiles/post_gardening_onboarding_screen.dart';

class GardeningCropsSelection extends StatefulWidget {
  final bool isFirstTimeSetup; // Track if this is first-time setup

  const GardeningCropsSelection({super.key, this.isFirstTimeSetup = false});

  @override
  State<GardeningCropsSelection> createState() =>
      _GardeningCropsSelectionState();
}

class _GardeningCropsSelectionState extends State<GardeningCropsSelection>
    with TranslationMixin {
  final Set<String> _selected = {};
  bool _loading = true;
  bool _saving = false;

  // Fallback translations for crops selection screen
  static const Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Select Your Plants': 'Select Your Plants',
      '{count} selected': '{count} selected',
      'Choose herbs and vegetables you want to grow in your kitchen garden':
          'Choose herbs and vegetables you want to grow in your kitchen garden',
      'Please select at least one plant to grow':
          'Please select at least one plant to grow',
      '{count} plants saved to your garden!':
          '{count} plants saved to your garden!',
      'Saving...': 'Saving...',
      'Select plants to continue': 'Select plants to continue',
      'Save {count} Plants': 'Save {count} Plants',
    },
    'hi': {
      'Select Your Plants': 'अपने पौधे चुनें',
      '{count} selected': '{count} चयनित',
      'Choose herbs and vegetables you want to grow in your kitchen garden':
          'अपने किचन गार्डन में उगाने के लिए जड़ी-बूटियां और सब्जियां चुनें',
      'Please select at least one plant to grow':
          'कृपया उगाने के लिए कम से कम एक पौधा चुनें',
      '{count} plants saved to your garden!':
          '{count} पौधे आपके बगीचे में सहेजे गए!',
      'Saving...': 'सहेजा जा रहा है...',
      'Select plants to continue': 'जारी रखने के लिए पौधे चुनें',
      'Save {count} Plants': '{count} पौधे सहेजें',
    },
    'kn': {
      'Select Your Plants': 'ನಿಮ್ಮ ಸಸ್ಯಗಳನ್ನು ಆರಿಸಿ',
      '{count} selected': '{count} ಆಯ್ಕೆ ಮಾಡಲಾಗಿದೆ',
      'Choose herbs and vegetables you want to grow in your kitchen garden':
          'ನಿಮ್ಮ ಅಡಿಗೆ ತೋಟದಲ್ಲಿ ಬೆಳೆಯಲು ಬಯಸುವ ಗಿಡಮೂಲಿಕೆಗಳು ಮತ್ತು ತರಕಾರಿಗಳನ್ನು ಆರಿಸಿ',
      'Please select at least one plant to grow':
          'ದಯವಿಟ್ಟು ಬೆಳೆಯಲು ಕನಿಷ್ಠ ಒಂದು ಸಸ್ಯವನ್ನು ಆರಿಸಿ',
      '{count} plants saved to your garden!':
          '{count} ಸಸ್ಯಗಳನ್ನು ನಿಮ್ಮ ತೋಟಕ್ಕೆ ಉಳಿಸಲಾಗಿದೆ!',
      'Saving...': 'ಉಳಿಸಲಾಗುತ್ತಿದೆ...',
      'Select plants to continue': 'ಮುಂದುವರಿಸಲು ಸಸ್ಯಗಳನ್ನು ಆರಿಸಿ',
      'Save {count} Plants': '{count} ಸಸ್ಯಗಳನ್ನು ಉಳಿಸಿ',
    },
    'te': {
      'Select Your Plants': 'మీ మొక్కలను ఎంచుకోండి',
      '{count} selected': '{count} ఎంపిక చేయబడింది',
      'Choose herbs and vegetables you want to grow in your kitchen garden':
          'మీ కిచెన్ గార్డెన్‌లో పెంచాలనుకునే మూలికలు మరియు కూరగాయలను ఎంచుకోండి',
      'Please select at least one plant to grow':
          'దయచేసి పెంచడానికి కనీసం ఒక మొక్కను ఎంచుకోండి',
      '{count} plants saved to your garden!':
          '{count} మొక్కలు మీ తోటకు సేవ్ చేయబడ్డాయి!',
      'Saving...': 'సేవ్ చేస్తోంది...',
      'Select plants to continue': 'కొనసాగించడానికి మొక్కలను ఎంచుకోండి',
      'Save {count} Plants': '{count} మొక్కలను సేవ్ చేయండి',
    },
    'ta': {
      'Select Your Plants': 'உங்கள் தாவரங்களை தேர்ந்தெடுக்கவும்',
      '{count} selected': '{count} தேர்ந்தெடுக்கப்பட்டது',
      'Choose herbs and vegetables you want to grow in your kitchen garden':
          'உங்கள் சமையலறை தோட்டத்தில் வளர்க்க விரும்பும் மூலிகைகள் மற்றும் காய்கறிகளை தேர்வு செய்யவும்',
      'Please select at least one plant to grow':
          'தயவுசெய்து வளர்ப்பதற்கு குறைந்தது ஒரு தாவரத்தையாவது தேர்ந்தெடுக்கவும்',
      '{count} plants saved to your garden!':
          '{count} தாவரங்கள் உங்கள் தோட்டத்தில் சேமிக்கப்பட்டன!',
      'Saving...': 'சேமிக்கப்படுகிறது...',
      'Select plants to continue': 'தொடர தாவரங்களை தேர்ந்தெடுக்கவும்',
      'Save {count} Plants': '{count} தாவரங்களை சேமிக்கவும்',
    },
  };

  String _translate(String text) {
    try {
      final locale = Localizations.maybeLocaleOf(context);
      final lang = locale?.languageCode ?? 'en';
      final fallback = _fallbackTranslations[lang]?[text];
      final apiTranslation = tr(text);
      if (apiTranslation != text) return apiTranslation;
      return fallback ?? text;
    } catch (_) {
      return text;
    }
  }

  // Common home gardening plants categorized
  static const Map<String, List<_PlantData>> _categories = {
    '🥕 Vegetables (Kitchen Garden)': [
      _PlantData('Tomato', '🍅', 'Medium'),
      _PlantData('Cucumber', '🥒', 'Easy'),
      _PlantData('Chilli / Capsicum', '🌶️', 'Medium'),
      _PlantData('Brinjal (Eggplant)', '🍆', 'Medium'),
      _PlantData('Carrot', '🥕', 'Easy'),
      _PlantData('Lettuce', '🥬', 'Easy'),
      _PlantData('Cauliflower', '🥦', 'Medium'),
      _PlantData('Cabbage', '🥬', 'Medium'),
      _PlantData('Peas', '🫛', 'Easy'),
      _PlantData('Onion', '🧅', 'Medium'),
      _PlantData('Potato', '🥔', 'Medium'),
      _PlantData('Okra (Lady Finger)', '🌿', 'Easy'),
      _PlantData('Pumpkin', '🎃', 'Hard'),
      _PlantData('Spinach (Palak)', '🥬', 'Easy'),
      _PlantData('Radish', '🌶️', 'Easy'),
      _PlantData('Bell Pepper', '🫑', 'Medium'),
      _PlantData('Beans', '🫘', 'Easy'),
      _PlantData('Broccoli', '🥦', 'Medium'),
      _PlantData('Kale', '🥬', 'Medium'),
      _PlantData('Zucchini', '🥒', 'Medium'),
    ],

    '🌿 Herbs (Cooking & Health)': [
      _PlantData('Coriander (Cilantro)', '🌿', 'Easy'),
      _PlantData('Mint', '🌱', 'Easy'),
      _PlantData('Tulsi (Holy Basil)', '🪴', 'Easy'),
      _PlantData('Curry Leaf', '🌿', 'Easy'),
      _PlantData('Fenugreek (Methi)', '🌿', 'Easy'),
      _PlantData('Garlic', '🧄', 'Easy'),
      _PlantData('Oregano', '🌿', 'Easy'),
      _PlantData('Rosemary', '🌿', 'Medium'),
      _PlantData('Thyme', '🌿', 'Easy'),
      _PlantData('Basil (Sweet Basil)', '🌿', 'Easy'),
      _PlantData('Parsley', '🌿', 'Easy'),
    ],

    '🍓 Fruits (Small Space)': [
      _PlantData('Strawberry', '🍓', 'Medium'),
      _PlantData('Lemon', '🍋', 'Medium'),
      _PlantData('Banana (Dwarf)', '🍌', 'Hard'),
      _PlantData('Orange (Mini)', '🍊', 'Hard'),
      _PlantData('Blueberry', '🫐', 'Hard'),
      _PlantData('Grapes', '🍇', 'Medium'),
      _PlantData('Mango (Dwarf)', '🥭', 'Hard'),
      _PlantData('Muskmelon', '🍈', 'Medium'),
    ],

    '🌸 Flowers (Beauty & Pollinators)': [
      _PlantData('Rose', '🌹', 'Medium'),
      _PlantData('Hibiscus', '🌺', 'Medium'),
      _PlantData('Marigold', '🌼', 'Easy'),
      _PlantData('Chrysanthemum', '🌸', 'Medium'),
      _PlantData('Tulip', '🌷', 'Medium'),
      _PlantData('Sunflower', '🌻', 'Easy'),
      _PlantData('Lavender', '💜', 'Medium'),
      _PlantData('Jasmine', '🌸', 'Medium'),
    ],

    '🏡 Indoor / Balcony Plants': [
      _PlantData('Aloe Vera', '🌵', 'Easy'),
      _PlantData('Money Plant (Pothos)', '🪴', 'Easy'),
      _PlantData('Areca Palm', '🌴', 'Easy'),
      _PlantData('Cactus / Succulents', '🌵', 'Easy'),
      _PlantData('Snake Plant', '🪴', 'Easy'),
      _PlantData('Monstera', '🌿', 'Medium'),
      _PlantData('Fern', '🌿', 'Easy'),
      _PlantData('Bamboo', '🎋', 'Easy'),
    ],

    '🌱 Microgreens (Fast Growing)': [
      _PlantData('Fenugreek Microgreens', '🌱', 'Easy'),
      _PlantData('Mustard Microgreens', '🌱', 'Easy'),
      _PlantData('Radish Microgreens', '🌱', 'Easy'),
      _PlantData('Wheatgrass', '🌾', 'Easy'),
    ],
  };

  @override
  void initState() {
    super.initState();
    _loadSavedSelection();
  }

  Future<void> _loadSavedSelection() async {
    setState(() => _loading = true);
    final profile = await LocalStore.loadProfile();
    final saved =
        (profile?['gardeningPlants'] as List?)?.whereType<String>().toList() ??
        [];
    if (!mounted) return;
    setState(() {
      _selected.addAll(saved);
      _loading = false;
    });
  }

  Future<void> _saveSelection() async {
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_translate('Please select at least one plant to grow')),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    // Save to local storage
    final profile = await LocalStore.loadProfile() ?? {};
    profile['gardeningPlants'] = _selected.toList();
    await LocalStore.saveProfile(profile);

    // Save to Firebase
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      await UserTypeService.saveUserProfile(
        userId: currentUser.uid,
        profileData: profile,
        userType: 'gardening',
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _translate(
            '{count} plants saved to your garden!',
          ).replaceAll('{count}', '${_selected.length}'),
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );

    // Navigate based on context
    if (!mounted) return;
    if (widget.isFirstTimeSetup) {
      // First-time setup: check if onboarding was seen
      final prefs = await SharedPreferences.getInstance();
      final seen = prefs.getBool(PostGardeningOnboardingPrefs.seenKey) ?? false;
      if (!mounted) return;

      // Use a short delay to allow the snackbar to be visible
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;

      final navigator = Navigator.of(context);
      if (seen) {
        // Already seen onboarding, go directly to home
        navigator.pushNamedAndRemoveUntil(
          AppRoutes.gardeningHome,
          (r) => false,
        );
      } else {
        // Show onboarding screens - clear all previous routes
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const PostGardeningOnboardingScreen(),
          ),
          (r) => false,
        );
      }
    } else {
      // Adding more plants: just go back to dashboard
      Navigator.of(context).pop(true); // true indicates plants were saved
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_translate('Select Your Plants')),
        actions: [
          if (_selected.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Chip(
                  label: Text(
                    _translate(
                      '{count} selected',
                    ).replaceAll('{count}', '${_selected.length}'),
                    style: TextStyle(
                      color: cs.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: cs.primaryContainer,
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Info banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: cs.primaryContainer.withValues(alpha: 0.3),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: cs.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _translate(
                            'Choose herbs and vegetables you want to grow in your kitchen garden',
                          ),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                // Plant list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _categories.length,
                    itemBuilder: (context, categoryIndex) {
                      final category = _categories.keys.elementAt(
                        categoryIndex,
                      );
                      final plants = _categories[category]!;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (categoryIndex > 0) const SizedBox(height: 24),
                          // Category header
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              category,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          // Plants grid
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: plants.map((plant) {
                              final isSelected = _selected.contains(plant.name);
                              return _PlantChip(
                                plant: plant,
                                isSelected: isSelected,
                                onTap: () {
                                  setState(() {
                                    if (isSelected) {
                                      _selected.remove(plant.name);
                                    } else {
                                      _selected.add(plant.name);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                // Save button at bottom
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _saveSelection,
                        icon: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check),
                        label: Text(
                          _saving
                              ? _translate('Saving...')
                              : _selected.isEmpty
                              ? _translate('Select plants to continue')
                              : _translate(
                                  'Save {count} Plants',
                                ).replaceAll('{count}', '${_selected.length}'),
                        ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// Plant data model
class _PlantData {
  final String name;
  final String emoji;
  final String difficulty; // 'Easy', 'Medium', 'Hard'

  const _PlantData(this.name, this.emoji, this.difficulty);
}

// Plant chip widget
class _PlantChip extends StatelessWidget {
  final _PlantData plant;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlantChip({
    required this.plant,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Color getDifficultyColor() {
      switch (plant.difficulty) {
        case 'Easy':
          return Colors.green;
        case 'Medium':
          return Colors.orange;
        case 'Hard':
          return Colors.red;
        default:
          return Colors.grey;
      }
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? cs.primaryContainer
              : cs.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? cs.primary : cs.outline.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(plant.emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  plant.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: getDifficultyColor(),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      plant.difficulty,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.grey[600],
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Icon(Icons.check_circle, color: cs.primary, size: 20),
            ],
          ],
        ),
      ),
    );
  }
}
