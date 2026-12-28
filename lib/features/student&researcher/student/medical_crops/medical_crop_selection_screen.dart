// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '/app/app_routes.dart';
import '/app/local_store.dart';
import '/services/voice_assistant.dart';
import '/services/translation/translation_mixin.dart';
import '/services/user_type_service.dart';
import '../user_profiles/post_student_onboarding_screen.dart';

class MedicalCropSelectionScreen extends StatefulWidget {
  const MedicalCropSelectionScreen({super.key});

  @override
  State<MedicalCropSelectionScreen> createState() =>
      _MedicalCropSelectionScreenState();
}

class _MedicalCropSelectionScreenState extends State<MedicalCropSelectionScreen>
    with TranslationMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  late String _selectedCategory; // Default category

  // Fallback translations for medical crop selection screen
  static final Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Select medicinal plants': 'Select medicinal plants',
      'Select all': 'Select all',
      'Clear all': 'Clear all',
      'Choose medicinal or research plants you work with. You can always change this later.':
          'Choose medicinal or research plants you work with. You can always change this later.',
      '{count} selected': '{count} selected',
      'Selected ({count})': 'Selected ({count})',
      'Search plants': 'Search plants',
      'Clear': 'Clear',
      'Save': 'Save',
      'All': 'All',
      'Roots & Rhizomes': 'Roots & Rhizomes',
      'Leaves': 'Leaves',
      'Flowers': 'Flowers',
      'Fruits & Seeds': 'Fruits & Seeds',
      'Tree-based': 'Tree-based',
      'Plantation/Herbal': 'Plantation/Herbal',
      // Roots & Rhizomes
      'Ashwagandha': 'Ashwagandha',
      'Shatavari': 'Shatavari',
      'Aloe Vera': 'Aloe Vera',
      'Ginger': 'Ginger',
      'Turmeric': 'Turmeric',
      'Garlic': 'Garlic',
      'Onion': 'Onion',
      'Liquorice': 'Liquorice',
      // Leaves
      'Tulsi': 'Tulsi',
      'Mint': 'Mint',
      'Neem': 'Neem',
      'Eucalyptus': 'Eucalyptus',
      'Coriander': 'Coriander',
      'Curry Leaf': 'Curry Leaf',
      // Flowers
      'Chamomile': 'Chamomile',
      'Hibiscus': 'Hibiscus',
      'Marigold': 'Marigold',
      'Rose': 'Rose',
      'Chrysanthemum': 'Chrysanthemum',
      // Fruits & Seeds
      'Amla': 'Amla',
      'Bael': 'Bael',
      'Fenugreek': 'Fenugreek',
      'Black Pepper': 'Black Pepper',
      'Cardamom': 'Cardamom',
      'Cinnamon': 'Cinnamon',
      'Clove': 'Clove',
      'Nutmeg': 'Nutmeg',
      // Tree-based
      'Arjuna': 'Arjuna',
      'Sandalwood': 'Sandalwood',
      'Teak': 'Teak',
      'Moringa': 'Moringa',
      'Indian Kino': 'Indian Kino',
      // Plantation/Herbal
      'Tea': 'Tea',
      'Coffee': 'Coffee',
      'Cocoa': 'Cocoa',
      'Stevia': 'Stevia',
    },
    'hi': {
      'Select medicinal plants': 'औषधीय पौधे चुनें',
      'Select all': 'सभी चुनें',
      'Clear all': 'सभी साफ करें',
      'Choose medicinal or research plants you work with. You can always change this later.':
          'औषधीय या अनुसंधान पौधे चुनें जिनके साथ आप काम करते हैं। आप इसे बाद में बदल सकते हैं।',
      '{count} selected': '{count} चयनित',
      'Selected ({count})': 'चयनित ({count})',
      'Search plants': 'पौधे खोजें',
      'Clear': 'साफ करें',
      'Save': 'सहेजें',
      'All': 'सभी',
      'Roots & Rhizomes': 'जड़ें और प्रकंद',
      'Leaves': 'पत्तियां',
      'Flowers': 'फूल',
      'Fruits & Seeds': 'फल और बीज',
      'Tree-based': 'वृक्ष आधारित',
      'Plantation/Herbal': 'बागान/जड़ी बूटी',
      // Roots & Rhizomes
      'Ashwagandha': 'अश्वगंधा',
      'Shatavari': 'शतावरी',
      'Aloe Vera': 'एलोवेरा',
      'Ginger': 'अदरक',
      'Turmeric': 'हल्दी',
      'Garlic': 'लहसुन',
      'Onion': 'प्याज',
      'Liquorice': 'मुलेठी',
      // Leaves
      'Tulsi': 'तुलसी',
      'Mint': 'पुदीना',
      'Neem': 'नीम',
      'Eucalyptus': 'नीलगिरी',
      'Coriander': 'धनिया',
      'Curry Leaf': 'करी पत्ता',
      // Flowers
      'Chamomile': 'कैमोमाइल',
      'Hibiscus': 'गुड़हल',
      'Marigold': 'गेंदा',
      'Rose': 'गुलाब',
      'Chrysanthemum': 'गुलदाउदी',
      // Fruits & Seeds
      'Amla': 'आंवला',
      'Bael': 'बेल',
      'Fenugreek': 'मेथी',
      'Black Pepper': 'काली मिर्च',
      'Cardamom': 'इलायची',
      'Cinnamon': 'दालचीनी',
      'Clove': 'लौंग',
      'Nutmeg': 'जायफल',
      // Tree-based
      'Arjuna': 'अर्जुन',
      'Sandalwood': 'चंदन',
      'Teak': 'सागौन',
      'Moringa': 'सहजन',
      'Indian Kino': 'बीजासार',
      // Plantation/Herbal
      'Tea': 'चाय',
      'Coffee': 'कॉफी',
      'Cocoa': 'कोको',
      'Stevia': 'स्टीविया',
    },
    'kn': {
      'Select medicinal plants': 'ಔಷಧೀಯ ಸಸ್ಯಗಳನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Select all': 'ಎಲ್ಲವನ್ನೂ ಆಯ್ಕೆಮಾಡಿ',
      'Clear all': 'ಎಲ್ಲವನ್ನೂ ತೆರವುಗೊಳಿಸಿ',
      'Choose medicinal or research plants you work with. You can always change this later.':
          'ನೀವು ಕೆಲಸ ಮಾಡುವ ಔಷಧೀಯ ಅಥವಾ ಸಂಶೋಧನಾ ಸಸ್ಯಗಳನ್ನು ಆಯ್ಕೆಮಾಡಿ. ನೀವು ಇದನ್ನು ನಂತರ ಬದಲಾಯಿಸಬಹುದು.',
      '{count} selected': '{count} ಆಯ್ಕೆ ಮಾಡಲಾಗಿದೆ',
      'Selected ({count})': 'ಆಯ್ಕೆ ಮಾಡಲಾಗಿದೆ ({count})',
      'Search plants': 'ಸಸ್ಯಗಳನ್ನು ಹುಡುಕಿ',
      'Clear': 'ತೆರವುಗೊಳಿಸಿ',
      'Save': 'ಉಳಿಸಿ',
      'All': 'ಎಲ್ಲಾ',
      'Roots & Rhizomes': 'ಬೇರುಗಳು ಮತ್ತು ಬೇರುಕಾಂಡಗಳು',
      'Leaves': 'ಎಲೆಗಳು',
      'Flowers': 'ಹೂಗಳು',
      'Fruits & Seeds': 'ಹಣ್ಣುಗಳು ಮತ್ತು ಬೀಜಗಳು',
      'Tree-based': 'ಮರ ಆಧಾರಿತ',
      'Plantation/Herbal': 'ತೋಟ/ಔಷಧೀಯ',
      // Roots & Rhizomes
      'Ashwagandha': 'ಅಶ್ವಗಂಧ',
      'Shatavari': 'ಶತಾವರಿ',
      'Aloe Vera': 'ಅಲೋವೆರಾ',
      'Ginger': 'ಶುಂಠಿ',
      'Turmeric': 'ಅರಿಶಿನ',
      'Garlic': 'ಬೆಳ್ಳುಳ್ಳಿ',
      'Onion': 'ಈರುಳ್ಳಿ',
      'Liquorice': 'ಯಷ್ಟಿಮಧು',
      // Leaves
      'Tulsi': 'ತುಳಸಿ',
      'Mint': 'ಪುದೀನ',
      'Neem': 'ಬೇವು',
      'Eucalyptus': 'ನೀಲಗಿರಿ',
      'Coriander': 'ಕೊತ್ತಂಬರಿ',
      'Curry Leaf': 'ಕರಿಬೇವು',
      // Flowers
      'Chamomile': 'ಕ್ಯಾಮೊಮೈಲ್',
      'Hibiscus': 'ದಾಸವಾಳ',
      'Marigold': 'ಚೆಂಡು ಹೂವು',
      'Rose': 'ಗುಲಾಬಿ',
      'Chrysanthemum': 'ಸೇವಂತಿಗೆ',
      // Fruits & Seeds
      'Amla': 'ನೆಲ್ಲಿಕಾಯಿ',
      'Bael': 'ಬೇಲ',
      'Fenugreek': 'ಮೆಂತ್ಯ',
      'Black Pepper': 'ಕರಿಮೆಣಸು',
      'Cardamom': 'ಏಲಕ್ಕಿ',
      'Cinnamon': 'ದಾಲ್ಚಿನ್ನಿ',
      'Clove': 'ಲವಂಗ',
      'Nutmeg': 'ಜಾಯಿಕಾಯಿ',
      // Tree-based
      'Arjuna': 'ಅರ್ಜುನ',
      'Sandalwood': 'ಶ್ರೀಗಂಧ',
      'Teak': 'ತೇಗು',
      'Moringa': 'ನುಗ್ಗೆ',
      'Indian Kino': 'ಬೀಜಾಸಾರ',
      // Plantation/Herbal
      'Tea': 'ಚಹಾ',
      'Coffee': 'ಕಾಫಿ',
      'Cocoa': 'ಕೋಕೋ',
      'Stevia': 'ಸ್ಟೀವಿಯಾ',
    },
    'te': {
      'Select medicinal plants': 'ఔషధ మొక్కలను ఎంచుకోండి',
      'Select all': 'అన్నింటినీ ఎంచుకోండి',
      'Clear all': 'అన్నింటినీ క్లియర్ చేయండి',
      'Choose medicinal or research plants you work with. You can always change this later.':
          'మీరు పనిచేసే ఔషధ లేదా పరిశోధన మొక్కలను ఎంచుకోండి. మీరు దీన్ని తర్వాత మార్చవచ్చు.',
      '{count} selected': '{count} ఎంచుకోబడింది',
      'Selected ({count})': 'ఎంచుకోబడింది ({count})',
      'Search plants': 'మొక్కలను వెతకండి',
      'Clear': 'క్లియర్',
      'Save': 'సేవ్ చేయండి',
      'All': 'అన్ని',
      'Roots & Rhizomes': 'వేర్లు మరియు కంద వ్యవస్థలు',
      'Leaves': 'ఆకులు',
      'Flowers': 'పూలు',
      'Fruits & Seeds': 'పండ్లు మరియు విత్తనాలు',
      'Tree-based': 'చెట్టు ఆధారిత',
      'Plantation/Herbal': 'తోటలు/మూలికా',
      // Roots & Rhizomes
      'Ashwagandha': 'అశ్వగంధ',
      'Shatavari': 'శతావరి',
      'Aloe Vera': 'అలోవెరా',
      'Ginger': 'అల్లం',
      'Turmeric': 'పసుపు',
      'Garlic': 'వెల్లుల్లి',
      'Onion': 'ఉల్లిపాయ',
      'Liquorice': 'యష్టిమధు',
      // Leaves
      'Tulsi': 'తులసి',
      'Mint': 'పుదీనా',
      'Neem': 'వేప',
      'Eucalyptus': 'యూకలిప్టస్',
      'Coriander': 'కొత్తిమీర',
      'Curry Leaf': 'కరివేపాకు',
      // Flowers
      'Chamomile': 'క్యామోమైల్',
      'Hibiscus': 'మందార',
      'Marigold': 'బంతిపువ్వు',
      'Rose': 'గులాబీ',
      'Chrysanthemum': 'చంద్రమల్లి',
      // Fruits & Seeds
      'Amla': 'ఉసిరికాయ',
      'Bael': 'బిల్వం',
      'Fenugreek': 'మెంతులు',
      'Black Pepper': 'నల్ల మిరియాలు',
      'Cardamom': 'ఏలకులు',
      'Cinnamon': 'దాల్చిన చెక్క',
      'Clove': 'లవంగాలు',
      'Nutmeg': 'జాజికాయ',
      // Tree-based
      'Arjuna': 'అర్జున',
      'Sandalwood': 'చందనం',
      'Teak': 'తేకు',
      'Moringa': 'మునగ',
      'Indian Kino': 'బీజసారం',
      // Plantation/Herbal
      'Tea': 'టీ',
      'Coffee': 'కాఫీ',
      'Cocoa': 'కోకో',
      'Stevia': 'స్టీవియా',
    },
    'ta': {
      'Select medicinal plants': 'மருத்துவ தாவரங்களைத் தேர்ந்தெடுக்கவும்',
      'Select all': 'அனைத்தையும் தேர்ந்தெடு',
      'Clear all': 'அனைத்தையும் அழி',
      'Choose medicinal or research plants you work with. You can always change this later.':
          'நீங்கள் பணிபுரியும் மருத்துவ அல்லது ஆராய்ச்சி தாவரங்களைத் தேர்ந்தெடுக்கவும். இதை பின்னர் மாற்றலாம்.',
      '{count} selected': '{count} தேர்ந்தெடுக்கப்பட்டது',
      'Selected ({count})': 'தேர்ந்தெடுக்கப்பட்டது ({count})',
      'Search plants': 'தாவரங்களைத் தேடுங்கள்',
      'Clear': 'அழி',
      'Save': 'சேமி',
      'All': 'அனைத்தும்',
      'Roots & Rhizomes': 'வேர்கள் மற்றும் கிழங்குகள்',
      'Leaves': 'இலைகள்',
      'Flowers': 'மலர்கள்',
      'Fruits & Seeds': 'பழங்கள் மற்றும் விதைகள்',
      'Tree-based': 'மரம் சார்ந்த',
      'Plantation/Herbal': 'தோட்டம்/மூலிகை',
      // Roots & Rhizomes
      'Ashwagandha': 'அஸ்வகந்தா',
      'Shatavari': 'சதாவரி',
      'Aloe Vera': 'அலோவேரா',
      'Ginger': 'இஞ்சி',
      'Turmeric': 'மஞ்சள்',
      'Garlic': 'பூண்டு',
      'Onion': 'வெங்காயம்',
      'Liquorice': 'அதிமதுரம்',
      // Leaves
      'Tulsi': 'துளசி',
      'Mint': 'புதினா',
      'Neem': 'வேம்பு',
      'Eucalyptus': 'யூகலிப்டஸ்',
      'Coriander': 'கொத்தமல்லி',
      'Curry Leaf': 'கறிவேப்பிலை',
      // Flowers
      'Chamomile': 'காமோமைல்',
      'Hibiscus': 'செம்பருத்தி',
      'Marigold': 'செண்டுமல்லி',
      'Rose': 'ரோஜா',
      'Chrysanthemum': 'சாமந்தி',
      // Fruits & Seeds
      'Amla': 'நெல்லிக்காய்',
      'Bael': 'வில்வம்',
      'Fenugreek': 'வெந்தயம்',
      'Black Pepper': 'கருப்பு மிளகு',
      'Cardamom': 'ஏலக்காய்',
      'Cinnamon': 'இலவங்கப்பட்டை',
      'Clove': 'கிராம்பு',
      'Nutmeg': 'ஜாதிக்காய்',
      // Tree-based
      'Arjuna': 'அர்ஜுனா',
      'Sandalwood': 'சந்தனம்',
      'Teak': 'தேக்கு',
      'Moringa': 'முருங்கை',
      'Indian Kino': 'வேங்கை',
      // Plantation/Herbal
      'Tea': 'தேயிலை',
      'Coffee': 'காபி',
      'Cocoa': 'கோகோ',
      'Stevia': 'ஸ்டீவியா',
    },
  };

  @override
  String tr(String text) {
    // Three-tier translation implementation:
    // 1. Try Google Translation API (via UnifiedTranslationService)
    // 2. Try Azure Translation API (via UnifiedTranslationService fallback)
    // 3. Use offline static translations from _fallbackTranslations map
    final apiTranslation = super.tr(text); // Calls UnifiedTranslationService
    if (apiTranslation != text) return apiTranslation;

    // Fallback to offline static translations
    final locale = Localizations.maybeLocaleOf(context);
    final lang = locale?.languageCode ?? 'en';
    return _fallbackTranslations[lang]?[text] ?? text;
  }

  @override
  void initState() {
    super.initState();
    _selectedCategory = 'All'; // Keep as English key, translate in build
    _restore();
    // Defer translation preloading until after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _preloadMedicalCropTranslations();
      }
    });
  }

  void _preloadMedicalCropTranslations() {
    // Preload all translation phrases to warm up the three-tier translation cache
    // This ensures smooth UI experience by loading translations in advance

    // Screen title and actions
    tr('Select medicinal plants');
    tr('Select all');
    tr('Clear all');
    tr(
      'Choose medicinal or research plants you work with. You can always change this later.',
    );
    tr('{count} selected');
    tr('Selected ({count})');
    tr('Search plants');
    tr('Clear');
    tr('Save');

    // Categories
    tr('All');
    tr('Roots & Rhizomes');
    tr('Leaves');
    tr('Flowers');
    tr('Fruits & Seeds');
    tr('Tree-based');
    tr('Plantation/Herbal');

    // Roots & Rhizomes plants
    tr('Ashwagandha');
    tr('Shatavari');
    tr('Aloe Vera');
    tr('Ginger');
    tr('Turmeric');
    tr('Garlic');
    tr('Onion');
    tr('Liquorice');

    // Leaves plants
    tr('Tulsi');
    tr('Mint');
    tr('Neem');
    tr('Eucalyptus');
    tr('Coriander');
    tr('Curry Leaf');

    // Flowers plants
    tr('Chamomile');
    tr('Hibiscus');
    tr('Marigold');
    tr('Rose');
    tr('Chrysanthemum');

    // Fruits & Seeds plants
    tr('Amla');
    tr('Bael');
    tr('Fenugreek');
    tr('Black Pepper');
    tr('Cardamom');
    tr('Cinnamon');
    tr('Clove');
    tr('Nutmeg');

    // Tree-based plants
    tr('Arjuna');
    tr('Sandalwood');
    tr('Teak');
    tr('Moringa');
    tr('Indian Kino');

    // Plantation/Herbal plants
    tr('Tea');
    tr('Coffee');
    tr('Cocoa');
    tr('Stevia');

    debugPrint(
      '✅ Medical Crop Selection Screen: All translations preloaded for three-tier system',
    );
  }

  // Categorized medicinal crops with (category, [(name, emoji)])
  // Use English keys internally, translate when displaying
  Map<String, List<(String, String)>> get cropsByCategory => {
    'Roots & Rhizomes': [
      ('Ashwagandha', '🌱'),
      ('Shatavari', '🌿'),
      ('Aloe Vera', '🌵'),
      ('Ginger', '🫚'),
      ('Turmeric', '🟧'),
      ('Garlic', '🧄'),
      ('Onion', '🧅'),
      ('Liquorice', '🍬'),
    ],
    'Leaves': [
      ('Tulsi', '🌿'),
      ('Mint', '🌱'),
      ('Neem', '🍃'),
      ('Eucalyptus', '🌿'),
      ('Coriander', '🌿'),
      ('Curry Leaf', '🌿'),
    ],
    'Flowers': [
      ('Chamomile', '🌼'),
      ('Hibiscus', '🌺'),
      ('Marigold', '🌼'),
      ('Rose', '🌹'),
      ('Chrysanthemum', '🌸'),
    ],
    'Fruits & Seeds': [
      ('Amla', '🍏'),
      ('Bael', '🍊'),
      ('Fenugreek', '🟡'),
      ('Black Pepper', '⚫'),
      ('Cardamom', '🟢'),
      ('Cinnamon', '🌿'),
      ('Clove', '🌸'),
      ('Nutmeg', '🌰'),
    ],
    'Tree-based': [
      ('Arjuna', '🌳'),
      ('Sandalwood', '🌲'),
      ('Teak', '🌳'),
      ('Moringa', '🌿'),
      ('Indian Kino', '🌲'),
    ],
    'Plantation/Herbal': [
      ('Tea', '🍵'),
      ('Coffee', '☕'),
      ('Cocoa', '🍫'),
      ('Stevia', '🍃'),
    ],
  };

  final Set<String> _selected = {};

  // Get all crops flattened from categories
  List<(String, String)> get allCrops {
    return cropsByCategory.values.expand((list) => list).toList();
  }

  // Get crops for current selected category
  List<(String, String)> get currentCrops {
    if (_selectedCategory == 'All') {
      return allCrops;
    }
    return cropsByCategory[_selectedCategory] ?? [];
  }

  // Get category list with 'All' option (English keys)
  List<String> get categories {
    return ['All', ...cropsByCategory.keys];
  }

  // Get translated category for display
  String getCategoryDisplay(String category) {
    return tr(category);
  }

  Future<void> _restore() async {
    final j = await LocalStore.loadProfile();
    final list =
        (j?['medicalCrops'] as List?)?.whereType<String>().toList() ?? [];
    if (!mounted) return;
    setState(() => _selected.addAll(list));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _handleSelectAll() {
    setState(() {
      _selected
        ..clear()
        ..addAll(allCrops.map((e) => e.$1));
    });
  }

  void _handleClearAll() {
    setState(() => _selected.clear());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final localeCode = Localizations.localeOf(context).languageCode;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await VoiceAssistant.instance.init(locale: localeCode);
      VoiceAssistant.instance.speakKey(
        'crop_selection_hint',
        locale: localeCode,
      );
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Select medicinal plants')),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'select_all') _handleSelectAll();
              if (v == 'clear_all') _handleClearAll();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'select_all', child: Text(tr('Select all'))),
              PopupMenuItem(value: 'clear_all', child: Text(tr('Clear all'))),
            ],
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Select medicinal plants'),
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 200),
                      child: Text(
                        tr(
                          'Choose medicinal or research plants you work with. You can always change this later.',
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      tr(
                        '{count} selected',
                      ).replaceAll('{count}', '${_selected.length}'),
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    final ordered = allCrops
                        .map((e) => e.$1)
                        .where((name) => _selected.contains(name))
                        .toList();
                    if (ordered.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(
                            'Selected ({count})',
                          ).replaceAll('{count}', '${ordered.length}'),
                          style: textTheme.labelMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        LayoutBuilder(
                          builder: (context, c) => SizedBox(
                            height: c.maxWidth < 340 ? 56 : 64,
                            child: ListView.separated(
                              key: const Key('selected_medical_strip'),
                              scrollDirection: Axis.horizontal,
                              itemBuilder: (context, i) {
                                final name = ordered[i];
                                final emoji = allCrops
                                    .firstWhere((e) => e.$1 == name)
                                    .$2;
                                return _SelectedCircleChip(
                                  name: name,
                                  emoji: emoji,
                                  onRemove: () =>
                                      setState(() => _selected.remove(name)),
                                );
                              },
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemCount: ordered.length,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                // Category chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: categories.map((category) {
                      final isSelected = _selectedCategory == category;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(getCategoryDisplay(category)),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = category;
                            });
                          },
                          selectedColor: cs.primaryContainer,
                          checkmarkColor: cs.onPrimaryContainer,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('medical_crop_search_field'),
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: tr('Search plants'),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: tr('Clear'),
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 140,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                mainAxisExtent: 140,
              ),
              itemCount: currentCrops
                  .where(
                    (e) => _query.isEmpty
                        ? true
                        : e.$1.toLowerCase().contains(_query),
                  )
                  .length,
              itemBuilder: (context, index) {
                final visible = currentCrops
                    .where(
                      (e) => _query.isEmpty
                          ? true
                          : e.$1.toLowerCase().contains(_query),
                    )
                    .toList();
                final (name, emoji) = visible[index];
                final selected = _selected.contains(name);
                return _CropTile(
                  name: name,
                  emoji: emoji,
                  selected: selected,
                  onTap: () => setState(() {
                    if (selected) {
                      _selected.remove(name);
                    } else {
                      _selected.add(name);
                    }
                  }),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          height: 56,
          child: FilledButton(
            onPressed: _selected.isEmpty
                ? null
                : () async {
                    // Capture context and navigator before any async operations
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(context);

                    // Save to local storage first
                    final prev = await LocalStore.loadProfile() ?? {};
                    final updatedProfile = {
                      ...prev,
                      'medicalCrops': _selected.toList(),
                    };
                    await LocalStore.saveProfile(updatedProfile);

                    // Save to Firebase
                    final currentUser = FirebaseAuth.instance.currentUser;
                    final role = await LocalStore.getUserRole();
                    if (currentUser != null && role != null) {
                      await UserTypeService.saveUserProfile(
                        userId: currentUser.uid,
                        profileData: updatedProfile,
                        userType: role,
                      );
                    }

                    debugPrint(
                      '✅ Saved ${_selected.length} medical crops to profile',
                    );

                    if (!mounted) return; // Show success message
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          '${_selected.length} plants saved successfully!',
                        ),
                        backgroundColor: Colors.green,
                        duration: const Duration(milliseconds: 800),
                      ),
                    );

                    // Add a small delay to allow save to complete and snackbar to show
                    await Future.delayed(const Duration(milliseconds: 500));
                    if (!mounted) return;

                    // Check if onboarding was already seen
                    final prefs = await SharedPreferences.getInstance();
                    final seen =
                        prefs.getBool(PostStudentOnboardingPrefs.seenKey) ??
                        false;

                    debugPrint('📱 Student onboarding seen: $seen');

                    if (seen) {
                      // Already seen onboarding, go directly to home
                      debugPrint(
                        '🏠 Navigating to student home (onboarding already seen)',
                      );
                      navigator.pushNamedAndRemoveUntil(
                        AppRoutes.studentHome,
                        (r) => false,
                      );
                    } else {
                      // Show onboarding screens - clear all previous routes
                      debugPrint('📖 Navigating to student onboarding screens');
                      navigator.pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const PostStudentOnboardingScreen(),
                        ),
                        (r) => false,
                      );
                    }
                  },
            child: Text(tr('Save')),
          ),
        ),
      ),
    );
  }
}

class _SelectedCircleChip extends StatelessWidget {
  final String name;
  final String emoji;
  final VoidCallback onRemove;
  const _SelectedCircleChip({
    required this.name,
    required this.emoji,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: name,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: cs.surface,
              shape: BoxShape.circle,
              border: Border.all(color: cs.outlineVariant, width: 1.5),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 26)),
            ),
          ),
          Positioned(
            right: -4,
            top: -4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                width: 22,
                height: 22,
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CropTile extends StatelessWidget {
  final String name;
  final String emoji;
  final bool selected;
  final VoidCallback onTap;
  const _CropTile({
    required this.name,
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Material(
            color: selected
                ? cs.primaryContainer.withValues(alpha: 0.7)
                : cs.surface,
            shape: CircleBorder(
              side: BorderSide(
                color: selected ? cs.primary : cs.outlineVariant,
                width: selected ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: LayoutBuilder(
                builder: (context, c) {
                  final double d = c.maxWidth.clamp(56.0, 80.0);
                  final double fz = (d * 0.42).clamp(20.0, 34.0);
                  return SizedBox(
                    width: d,
                    height: d,
                    child: Center(
                      child: Text(emoji, style: TextStyle(fontSize: fz)),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
