class TextNormalizer {
  static final RegExp _asciiOnly = RegExp(r'^[\x00-\x7F]+$');

  // Known local-language crop names mapped to English.
  // Covers Kannada (kn), plus some Tamil (ta) and Telugu (te) basics.
  static const Map<String, String> _cropMap = {
    // Kannada
    'ಅಕ್ಕಿ': 'Paddy Rice',
    'ಕಬ್ಬು': 'Sugarcane',
    'ಕರಿಬೇಲು': 'Sugarcane',
    'ಹತ್ತಿ': 'Cotton',
    'ಬಾಳೆ': 'Banana',
    'ತೆಂಗು': 'Coconut',
    'ಜೋಳ': 'Sorghum',
    'ರಾಗಿ': 'Finger Millet',
    'ಟೊಮಾಟೊ': 'Tomato',
    'ಟೊಮ್ಯಾಟೋ': 'Tomato',
    'ಟೊಮೇಟೊ': 'Tomato',
    'ಚೆರ್ರಿ ಟೊಮೇಟೊ': 'Cherry Tomato',
    'ಈರುಳ್ಳಿ': 'Onion',
    'ಅಲೂಗಡ್ಡೆ': 'Potato',
    'ಬೆಲ್ ಮೆಣಸಿನಕಾಯಿ': 'Bell Pepper',
    'ಬ್ರೋಕಲಿ': 'Broccoli',
    'ನಿಂಬೆ': 'Lemon',
    'ಕರಿಬೇವು': 'Curry Leaves',
    'ಬ್ರಾಹ್ಮಿ': 'Brahmi',
    'ಅರಿಶಿನ': 'Turmeric',
    'ಅಶ್ವಗಂಧ': 'Ashwagandha',
    'ಘೃತಕುಮಾರಿ, ಗಿಡ': 'Aloe Vera',

    // Tamil (subset)
    'அரிசி': 'Rice',
    'தக்காளி': 'Tomato',
    'வெங்காயம்': 'Onion',
    'வாழை': 'Banana',
    'தேங்காய்': 'Coconut',
    'மஞ்சள்': 'Turmeric',
    'வேப்பம்': 'Neem',

    // Telugu (subset)
    'బియ్యం': 'Rice',
    'టమాటా': 'Tomato',
    'టమాటో': 'Tomato',
    'ఉల్లిపాయ': 'Onion',
    'అరటి': 'Banana',
    'కొబ్బరి': 'Coconut',
    'పసుపు': 'Turmeric',
    'పత్తి': 'Cotton',
    'చెరకు': 'Sugarcane',
    'బంగాళాదుంప': 'Potato',
  };

  // Returns an English name given possibly-localized inputs.
  static String cropName(
    String name, {
    String? local,
    String fallback = 'Crop',
  }) {
    final n = name.trim();
    final l = (local ?? '').trim();

    if (_isAscii(n) && n.isNotEmpty) return n;

    final byLocal = _map(l);
    if (byLocal.isNotEmpty && _isAscii(byLocal)) return byLocal;

    final byName = _map(n);
    if (byName.isNotEmpty && _isAscii(byName)) return byName;

    if (_isAscii(l) && l.isNotEmpty) return l;
    return fallback;
  }

  static bool _isAscii(String s) => _asciiOnly.hasMatch(s);

  static String _map(String s) {
    if (s.isEmpty) return '';
    final key = s.trim();
    return _cropMap[key] ?? '';
  }
}
