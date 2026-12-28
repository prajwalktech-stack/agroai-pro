// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import '../../../services/translation/translation_mixin.dart';

class FertilizerCalculatorScreen extends StatefulWidget {
  const FertilizerCalculatorScreen({super.key});

  @override
  State<FertilizerCalculatorScreen> createState() =>
      _FertilizerCalculatorScreenState();
}

class _FertilizerCalculatorScreenState extends State<FertilizerCalculatorScreen>
    with TranslationMixin {
  // Crop options with emojis (approx to screenshots)
  static const Map<String, String> _cropEmojis = {
    // Fruits
    'Apple': '🍎',
    'Banana': '🍌',
    'Peach': '🍑',
    'Pear': '🍐',
    'Citrus': '🍊',
    'Lemon': '🍋',
    'Sweet Orange': '🍊',
    'Mandarin Orange': '🍊',
    'Grape': '🍇',
    'Wine Grapes': '🍇',
    'Mango': '🥭',
    'Melon': '🍈',
    'Watermelon': '🍉',
    'Papaya': '🥭',
    'Dragon Fruit': '🐉',
    'Guava': '🥝',
    'Strawberry': '🍓',
    'Currant': '🫐',
    'Cherry': '🍒',
    'Apricot': '🍑',
    'Pineapple': '🍍',
    'Sapota': '🥝',
    'Custard Apple': '🍏',
    'Pomegranate': '❤️',

    // Vegetables
    'Brinjal': '🍆',
    'Cabbage': '🥬',
    'Carrot': '🥕',
    'Cauliflower': '🥦',
    'Cucumber': '🥒',
    'Zucchini': '🥒',
    'Tomato': '🍅',
    'Bitter Gourd': '🌶️',
    'Green Chilli': '🌶️',
    'Capsicum': '🫑',
    'Onion': '🧅',
    'Okra': '🥒',
    'Pumpkin': '🎃',
    'Sugar Beet': '🥬',

    // Cash Crops
    'Coffee': '☕',
    'Cotton': '🧶',
    'Tobacco': '🍂',
    'Sugarcane': '🎋',
    'Ratoon Sugarcane': '🎋',
    'Peanut (Groundnut)': '🥜',
    'Pistachio': '🌰',
    'Cashew': '🌰',
    'Olive': '🫒',

    // Spices
    'Ginger': '🫚',
    'Turmeric': '🟧',
    'Cumin': '🌿',
    'Coriander': '🌿',
    'Garlic': '🧄',
    'Dry Chilli': '🌶️',

    // Oil Seeds
    'Mustard': '🌱',
    'Groundnut': '🥜',
    'Sesame': '🌿',
    'Castor': '🪵',

    // Cereals
    'Barley': '🌾',
    'Wheat': '🌾',
    'Rice': '🌾',
    'Paddy': '🌾',
    'Maize': '🌽',
    'Millet': '🌾',
    'Bajra': '🌾',
    'Jowar': '🌾',
    'Sorghum': '🌾',
    'Potato': '🥔',
    'Sweet Potato': '🍠',

    // Pulses
    'Pea': '🫛',
    'Green Pea': '🫛',
    'Red Gram': '🫛',
    'Pigeon Pea': '🫛',
    'Black Gram': '⚫',
    'Green Gram': '🟢',
    'Bengal Gram': '🟡',
    'Chickpea & Gram': '🫘',
    'Soybean': '🫘',
    'Lentil': '🫘',

    // Plantation Crops
    'Tea': '🍵',

    // Fodder
    'Napier Hybrid': '🌱',

    // Flowers
    'Chrysanthemum': '🌸',
    'Rose': '🌹',
    'Marigold': '🌼',
  };
  final List<String> _crops = _cropEmojis.keys.toList(growable: false);
  String _crop = 'Bean';

  // Per-acre base recommendations (kg per acre) – defaults from screenshot example
  double _nPerAcre = 20;
  double _pPerAcre = 20;
  double _kPerAcre = 10;

  // Unit and plot size
  _Unit _unit = _Unit.acre;
  double _plotSize = 0.0; // in selected unit; default keeps Calculate disabled
  bool _calculated = false;

  @override
  void initState() {
    super.initState();
    _preloadFertilizerCalculatorTranslations();
  }

  void _preloadFertilizerCalculatorTranslations() {
    // Screen title and headers
    tr('Fertilizer Calculator');
    tr('Nutrient quantities');
    tr('Unit & Plot Size');
    tr('Unit');
    tr('Plot size');

    // Actions
    tr('Reset');
    tr('Save');
    tr('Edit');
    tr('Calculate');
    tr('Close');
    tr('Back');
    tr('Cancel');
    tr('Done');

    // Crop selection
    tr('Choose your crop');
    tr('Select your crop');
    tr('Search crops');
    tr('Search');
    tr('Your crops');
    tr('Other crops');
    tr('Change crop');

    // Units
    tr('Acre');
    tr('Hectare');
    tr('Gunta');
    tr('Bags');
    tr('kg');
    tr('g');
    tr('kg/ac');
    tr('kg/ha');
    tr('kg/gunta');

    // NPK labels
    tr('N');
    tr('P');
    tr('K');
    tr('N:');
    tr('P:');
    tr('K:');
    tr('Nitrogen');
    tr('Phosphorus');
    tr('Potassium');

    // Fertilizer types
    tr('MOP');
    tr('TSP');
    tr('SSP');
    tr('Urea');
    tr('MOP/TSP/Urea');
    tr('MOP/SSP/Urea');
    tr('DAP');
    tr('NPK');

    // Info messages
    tr(
      'Based on your field size and crop, we\'ve selected a nutrient ratio for you',
    );
    tr(
      'Sizes smaller than one unit are expressed as 0. Example: half acre = 0.5',
    );
    tr(
      'The amount of nutrients is based on your field size and assumes no existing nutrients. If you\'ve tested your field and found nutrient levels, please adjust the recommended amount accordingly',
    );
    tr(
      'Plan your fertilizer needs for your crops here. First, enter your field size and crop, then tap Calculate.',
    );
    tr('Plan your fertilizer needs with accurate totals.');
    tr('How are these calculated?');

    // Fertilizer combinations
    tr(
      'Choose your preferred fertilizer combination (recommended amount for one season):',
    );
    tr('Fertilizer combination');
    tr('Recommended amount');
    tr('For one season');

    // Product actions
    tr('Opening products soon');
    tr('Find Products');
    tr('View Products');
    tr('Buy Now');
    tr('Add to Cart');

    // Benefits section
    tr('Benefits of');
    tr('fertilizer');
    tr('Key advantages');
    tr('How TSP can boost your soil productivity?');
    tr('Soil productivity');
    tr('Root development');
    tr('Water-soluble properties');
    tr('Crop-friendly');
    tr('Environmental benefits');

    // Benefit descriptions for TSP
    tr(
      'Unlock the power of phosphorus to nourish your soil, strengthen plant health, and boost crop yields.',
    );
    tr('46% Phosphate: Delivers essential nutrients to the soil.');
    tr(
      '11–16% Calcium: Supports balanced growth, nutrition, and soil structure.',
    );
    tr('Crop development: Enhances growth and boosts yields.');
    tr('+90% water solubility: Ensures quick nutrient uptake.');
    tr('Ideal for a wide range of crops: Meets diverse agricultural needs.');
    tr(
      'High phosphate concentration: Tackles soil phosphorus deficiencies with precision fertilization.',
    );
    tr(
      'Nitrogen-free: Prevents leaching, ensuring balanced soil health and better N use efficiency.',
    );
    tr(
      'Soil fertility enhancement: Supports restoration of soil health and productivity.',
    );
    tr('High phosphorus availability: Crucial for early growth stages.');
    tr(
      'Strong root development: Builds robust root system for better uptake of water and nutrients.',
    );
    tr('Better root-to-shoot ratio: Supports balanced growth.');
    tr(
      'Easily absorbed by plants: Enhances performance even in low-moisture conditions.',
    );
    tr(
      'Vital nutrients retention: Helps needed nutrients stay available in the soil.',
    );
    tr('Suitable for diverse crops: Pulses, cereals, oilseeds, and more.');
    tr(
      'Good source of P for basal fertilization: Integrates easily into planting routines.',
    );
    tr('Healthy crops development: Supports strong and productive plants.');
    tr('Low‑carbon fertilizer: Environment‑friendly mineral solution.');
    tr('Phosphorus & calcium input: Supplies key nutrients for healthy crops.');
    tr(
      'Sustainable agriculture: Supports the 4R approach — right source, time, rate, and place.',
    );

    // Benefit descriptions for SSP
    tr('16% P₂O₅ with sulfur and calcium for balanced nutrition.');
    tr('Improves phosphorus availability in alkaline soils.');
    tr('Enhances root vigor and early growth.');

    // Benefit descriptions for MOP
    tr('60% K₂O for improved water regulation and stress tolerance.');
    tr('Improves crop quality, size, and disease resistance.');

    // Benefit descriptions for Urea
    tr('46% nitrogen for vigorous vegetative growth.');
    tr('Apply in split doses to reduce losses and improve efficiency.');

    // Additional benefit text
    tr('No benefits available.');
    tr('OCP | Nutricrops');

    // Crop categories (for display)
    tr('Fruits');
    tr('Vegetables');
    tr('Cash Crops');
    tr('Spices');
    tr('Oil Seeds');
    tr('Cereals');
    tr('Pulses');
    tr('Plantation Crops');
    tr('Fodder');
    tr('Flowers');

    // Common crop names (top selections)
    tr('Banana');
    tr('Capsicum & Chilli');
    tr('Rice');
    tr('Wheat');
    tr('Maize');
    tr('Tomato');
    tr('Potato');
    tr('Onion');
    tr('Sugarcane');
    tr('Cotton');

    // Loading and status
    tr('Loading...');
    tr('Please wait...');
    tr('Calculating...');
    tr('Processing...');

    // Empty states
    tr('No results found');
    tr('Try different search terms');
    tr('No crops available');

    // Tooltips
    tr('See relevant information on');
    tr('Tap to change');
    tr('Increase');
    tr('Decrease');
    tr('More info');

    // Step labels
    tr('Step 1');
    tr('Step 2');
    tr('Step 3');

    // Validation messages
    tr('Please enter plot size');
    tr('Plot size must be greater than 0');
    tr('Invalid input');

    // Success messages
    tr('Calculation complete');
    tr('Settings saved');
    tr('Crop selected');

    debugPrint('✅ Fertilizer Calculator Screen: All translations preloaded');
  }

  // Bottom sheet to edit nutrient quantities (per acre)
  void _editNpk() async {
    final nCtrl = TextEditingController(text: _nPerAcre.toStringAsFixed(0));
    final pCtrl = TextEditingController(text: _pPerAcre.toStringAsFixed(0));
    final kCtrl = TextEditingController(text: _kPerAcre.toStringAsFixed(0));
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final cs = Theme.of(context).colorScheme;
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Nutrient quantities'),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _numberField(label: 'N:', controller: nCtrl),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _numberField(label: 'P:', controller: pCtrl),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _numberField(label: 'K:', controller: kCtrl),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _nPerAcre = 20;
                        _pPerAcre = 20;
                        _kPerAcre = 10;
                      });
                      Navigator.pop(context);
                    },
                    child: Text(tr('Reset')),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _nPerAcre = double.tryParse(nCtrl.text) ?? _nPerAcre;
                        _pPerAcre = double.tryParse(pCtrl.text) ?? _pPerAcre;
                        _kPerAcre = double.tryParse(kCtrl.text) ?? _kPerAcre;
                      });
                      Navigator.pop(context);
                    },
                    style: TextButton.styleFrom(foregroundColor: cs.primary),
                    child: Text(tr('Save')),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(border: InputBorder.none),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  double _unitToAcres(double size, _Unit unit) {
    switch (unit) {
      case _Unit.acre:
        return size;
      case _Unit.hectare:
        return size * 2.47105; // 1 ha = 2.47105 acres
      case _Unit.gunta:
        return size * 0.025; // 1 gunta ≈ 0.025 acre (40 guntas in an acre)
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final acres = _unitToAcres(_plotSize, _unit);
    final displayAcres = acres == 0 ? 1.0 : acres;
    final nTotal = _nPerAcre * displayAcres;
    final pTotal = _pPerAcre * displayAcres;
    final kTotal = _kPerAcre * displayAcres;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Fertilizer Calculator'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header helper and crop chip on the right
          Row(
            children: [
              Expanded(
                child: Text(
                  'See relevant information on',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
              Tooltip(
                message: 'Change crop',
                child: _CropChip(
                  label: _crop,
                  emoji: _cropEmojis[_crop] ?? '🪴',
                  onTap: _showCropPicker,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Section header
          Row(
            children: [
              // Step 1 circle
              Material(
                elevation: 2,
                shape: const CircleBorder(),
                color: const Color(0xFFD6EAD7), // light green
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.transparent,
                  child: Text(
                    '1',
                    style: TextStyle(
                      color: const Color(0xFF388E3C), // medium green
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Nutrient quantities',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'How are these calculated?',
                child: InkWell(
                  onTap: _showInfo,
                  child: const Icon(Icons.info_outline, size: 20),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _editNpk,
                icon: const Icon(Icons.edit, size: 18),
                label: Text(tr('Edit')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              "Based on your field size and crop, we've selected a nutrient ratio for you",
            ),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 12),

          // N P K cards in a single row (always)
          Row(
            children: [
              Expanded(
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(16),
                  child: _NpkCard(
                    label: 'N',
                    total: nTotal,
                    perAcre: _nPerAcre,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(16),
                  child: _NpkCard(
                    label: 'P',
                    total: pTotal,
                    perAcre: _pPerAcre,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(16),
                  child: _NpkCard(
                    label: 'K',
                    total: kTotal,
                    perAcre: _kPerAcre,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          Row(
            children: [
              // Step 2 circle
              Material(
                elevation: 2,
                shape: const CircleBorder(),
                color: const Color(0xFFD6EAD7), // light green
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.transparent,
                  child: Text(
                    '2',
                    style: TextStyle(
                      color: const Color(0xFF388E3C), // medium green
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Unit & Plot Size',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(tr('Unit'), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              _UnitRadio(
                value: _Unit.acre,
                group: _unit,
                onChanged: (v) => setState(() {
                  _unit = v!;
                }),
              ),
              const SizedBox(width: 12),
              _UnitRadio(
                value: _Unit.hectare,
                group: _unit,
                onChanged: (v) => setState(() {
                  _unit = v!;
                }),
              ),
              const SizedBox(width: 12),
              _UnitRadio(
                value: _Unit.gunta,
                group: _unit,
                onChanged: (v) => setState(() {
                  _unit = v!;
                }),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(tr('Plot size'), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            tr(
              'Sizes smaller than one unit are expressed as 0. Example: half acre = 0.5',
            ),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              IconButton.filledTonal(
                onPressed: () => setState(() {
                  final step = _unit == _Unit.gunta ? 1.0 : 0.1;
                  _plotSize = (_plotSize - step).clamp(0.0, 1000.0);
                  _calculated = false;
                }),
                icon: const Icon(Icons.remove),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      border: Border.all(color: cs.outlineVariant),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _plotSize.toStringAsFixed(
                            _unit == _Unit.gunta ? 0 : 1,
                          ),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _unitLabel(_unit),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                onPressed: () => setState(() {
                  final step = _unit == _Unit.gunta ? 1.0 : 0.1;
                  _plotSize = (_plotSize + step).clamp(0.0, 1000.0);
                  _calculated = false;
                }),
                icon: const Icon(Icons.add),
              ),
            ],
          ),

          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _plotSize > 0
                ? () => setState(() => _calculated = true)
                : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.calculate_outlined),
            label: Text(tr('Calculate')),
          ),

          if (_calculated) ...[
            const SizedBox(height: 20),
            _FertilizerCombos(nTotal: nTotal, pTotal: pTotal, kTotal: kTotal),
          ] else ...[
            const SizedBox(height: 32),
            // Enhanced empty state illustration with icon
            Opacity(
              opacity: 0.7,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: cs.primary.withValues(alpha: 0.08),
                    child: Icon(Icons.eco_rounded, size: 56, color: cs.primary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('Plan your fertilizer needs with accurate totals.'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _unitLabel(_Unit u) => switch (u) {
    _Unit.acre => tr('Acre'),
    _Unit.hectare => tr('Hectare'),
    _Unit.gunta => tr('Gunta'),
  };

  // removed old totals bottom sheet (now part of results section)

  void _showCropPicker() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) =>
          _CropPickerSheet(crops: _crops, emojis: _cropEmojis, current: _crop),
    );
    if (selected != null && selected != _crop) {
      setState(() {
        _crop = selected;
        // Optionally tweak defaults per crop later
      });
    }
  }

  void _showInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          tr(
            'The amount of nutrients is based on your field size and assumes no existing nutrients. If you\'ve tested your field and found nutrient levels, please adjust the recommended amount accordingly',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close')),
          ),
        ],
      ),
    );
  }
}

enum _Unit { acre, hectare, gunta }

class _NpkCard extends StatelessWidget {
  final String label; // N, P, K
  final double total; // total for selected plot
  final double perAcre; // per acre
  const _NpkCard({
    required this.label,
    required this.total,
    required this.perAcre,
  });

  String tr(String text) => text;

  String _unitLabel(BuildContext context) {
    final parent = context
        .findAncestorStateOfType<_FertilizerCalculatorScreenState>();
    if (parent == null) return 'kg';
    switch (parent._unit) {
      case _Unit.acre:
        return 'kg';
      case _Unit.hectare:
        return 'kg';
      case _Unit.gunta:
        return total < 1.0 ? 'g' : 'kg';
    }
  }

  String _perUnitLabel(BuildContext context) {
    final parent = context
        .findAncestorStateOfType<_FertilizerCalculatorScreenState>();
    if (parent == null) return 'kg/ac';
    switch (parent._unit) {
      case _Unit.acre:
        return 'kg/ac';
      case _Unit.hectare:
        return 'kg/ha';
      case _Unit.gunta:
        return 'kg/gunta';
    }
  }

  String _formatValue(double value, String unit) {
    if (unit == 'g') {
      return '${(value * 1000).toStringAsFixed(0)} g';
    } else {
      return '${value.toStringAsFixed(0)} kg';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final unit = _unitLabel(context);
    final perUnit = _perUnitLabel(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label:',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            _formatValue(total, unit),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            '${_formatValue(perAcre, unit)} /${perUnit.replaceFirst('kg/', '')}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _UnitRadio extends StatelessWidget {
  final _Unit value;
  final _Unit group;
  final ValueChanged<_Unit?> onChanged;
  const _UnitRadio({
    required this.value,
    required this.group,
    required this.onChanged,
  });

  String tr(String text) => text;

  String _label(_Unit u) => switch (u) {
    _Unit.acre => 'Acre',
    _Unit.hectare => 'Hectare',
    _Unit.gunta => 'Gunta',
  };

  @override
  Widget build(BuildContext context) {
    final selected = value == group;
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => onChanged(value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? cs.primary : cs.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Text(_label(value)),
        ],
      ),
    );
  }
}

class _CropChip extends StatelessWidget {
  final String label;
  final String emoji;
  final VoidCallback onTap;
  const _CropChip({
    required this.label,
    required this.emoji,
    required this.onTap,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border.all(color: cs.outlineVariant),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(label),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

class _CropPickerSheet extends StatefulWidget {
  final List<String> crops;
  final Map<String, String> emojis;
  final String current;
  const _CropPickerSheet({
    required this.crops,
    required this.emojis,
    required this.current,
  });

  @override
  State<_CropPickerSheet> createState() => _CropPickerSheetState();
}

class _CropPickerSheetState extends State<_CropPickerSheet>
    with TranslationMixin {
  String _query = '';

  @override
  void initState() {
    super.initState();
    _preloadCropPickerTranslations();
  }

  void _preloadCropPickerTranslations() {
    // Sheet title and headers
    tr('Select your crop');
    tr('Choose your crop');
    tr('Your crops');
    tr('Other crops');
    tr('All crops');

    // Search
    tr('Search');
    tr('Search crops');
    tr('Search for crops...');
    tr('Type to search');

    // Actions
    tr('Close');
    tr('Cancel');
    tr('Done');
    tr('Select');

    // Status messages
    tr('No results found');
    tr('Try different search terms');
    tr('Loading crops...');

    debugPrint('✅ Crop Picker Sheet: All translations preloaded');
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.crops
        .where((c) => c.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    final yourCrops = ['Banana', 'Capsicum & Chilli'];
    final otherCrops = filtered.where((e) => !yourCrops.contains(e)).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Select your crop'),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: tr('Search'),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            if (_query.isEmpty) ...[
              Text(
                tr('Your crops'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              _CropGrid(
                items: yourCrops,
                emojis: widget.emojis,
                onTap: (c) => Navigator.pop(context, c),
              ),
              const SizedBox(height: 10),
              Text(
                tr('Other crops'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
            ],
            Expanded(
              child: _CropGrid(
                items: otherCrops,
                emojis: widget.emojis,
                onTap: (c) => Navigator.pop(context, c),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CropGrid extends StatelessWidget {
  final List<String> items;
  final Map<String, String> emojis;
  final ValueChanged<String> onTap;
  const _CropGrid({
    required this.items,
    required this.emojis,
    required this.onTap,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cross = width >= 600 ? 4 : 3;
    return GridView.builder(
      shrinkWrap: true,
      physics: const BouncingScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cross,
        // extra room so long labels like "Pigeon Pea & Red Gram" don't overflow
        mainAxisExtent: 124,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final label = items[i];
        final emoji = emojis[label] ?? '🪴';
        return InkWell(
          onTap: () => onTap(label),
          borderRadius: BorderRadius.circular(60),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 32,
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FertilizerCombos extends StatefulWidget {
  final double nTotal; // kg N (as N)
  final double pTotal; // kg P (as P2O5)
  final double kTotal; // kg K (as K2O)
  const _FertilizerCombos({
    required this.nTotal,
    required this.pTotal,
    required this.kTotal,
  });

  @override
  State<_FertilizerCombos> createState() => _FertilizerCombosState();
}

class _FertilizerCombosState extends State<_FertilizerCombos>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    _preloadFertilizerCombosTranslations();
  }

  void _preloadFertilizerCombosTranslations() {
    // Actions
    tr('Opening products soon');
    tr('Find Products');
    tr('Close');
    tr('View Details');
    tr('Buy Now');

    // Fertilizer combinations
    tr(
      'Choose your preferred fertilizer combination (recommended amount for one season):',
    );
    tr('MOP/TSP/Urea');
    tr('MOP/SSP/Urea');

    // Fertilizer names
    tr('MOP');
    tr('TSP');
    tr('SSP');
    tr('Urea');
    tr('DAP');

    // Units
    tr('kg');
    tr('Bags');
    tr('g');

    // Benefits section
    tr('Benefits of');
    tr('fertilizer');
    tr('Key advantages');
    tr('No benefits available.');

    // Benefit headers
    tr('How TSP can boost your soil productivity?');
    tr('Soil productivity');
    tr('Root development');
    tr('Water-soluble properties');
    tr('Crop-friendly');
    tr('Environmental benefits');

    // Company name
    tr('OCP | Nutricrops');

    debugPrint('✅ Fertilizer Combos: All translations preloaded');
  }

  // Assumptions: Urea(46% N), TSP(46% P2O5), SSP(16% P2O5), MOP(60% K2O)
  // Bags assumed 50kg except Urea 50kg as well. Fractions shown by quarters.
  String _bags(double kg, {double bagSize = 50}) {
    final bags = kg / bagSize;
    final quarter = (bags * 4).round() / 4.0; // nearest quarter
    final intPart = quarter.floor();
    final frac = quarter - intPart;
    String fracStr = '';
    if (frac == 0.25) {
      fracStr = ' 1/4';
    } else if (frac == 0.5) {
      fracStr = ' 1/2';
    } else if (frac == 0.75) {
      fracStr = ' 3/4';
    }
    return '${intPart == 0 && frac > 0 ? '' : intPart.toString()}${fracStr.isEmpty ? '' : ' ${fracStr.trim()}'} Bags';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mopKg = (widget.kTotal / 0.60);
    final tspKg = (widget.pTotal / 0.46);
    final sspKg = (widget.pTotal / 0.16);
    final ureaKg = (widget.nTotal / 0.46);

    Widget comboCard(
      String title,
      List<({String label, double kg, double bag})> items,
    ) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border.all(color: cs.outlineVariant),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final item in items) ...[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.label,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () => _showBenefits(context, item.label),
                              child: Icon(
                                Icons.info_outline,
                                size: 16,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${item.kg.toStringAsFixed(0)} kg',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _bags(item.kg, bagSize: item.bag),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(tr('Opening products soon'))),
                ),
                child: Text(tr('Find Products')),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(
            'Choose your preferred fertilizer combination (recommended amount for one season):',
          ),
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        comboCard('MOP/TSP/Urea', [
          (label: 'MOP', kg: mopKg, bag: 50),
          (label: 'TSP', kg: tspKg, bag: 48),
          (label: 'Urea', kg: ureaKg, bag: 48),
        ]),
        comboCard('MOP/SSP/Urea', [
          (label: 'MOP', kg: mopKg, bag: 50),
          (label: 'SSP', kg: sspKg, bag: 50),
          (label: 'Urea', kg: ureaKg, bag: 48),
        ]),
      ],
    );
  }

  void _showBenefits(BuildContext context, String fertilizer) {
    final title = 'Benefits of $fertilizer fertilizer';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final cs = Theme.of(context).colorScheme;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scroll) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: SingleChildScrollView(
              controller: scroll,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: cs.primary.withValues(alpha: 0.08),
                        child: const Icon(
                          Icons.eco_outlined,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'OCP | Nutricrops',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._benefitSections(context, fertilizer),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(tr('Close')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _benefitSections(BuildContext context, String fertilizer) {
    switch (fertilizer.toUpperCase()) {
      case 'TSP':
        return _tspBenefits(context);
      case 'SSP':
        return _sspBenefits(context);
      case 'MOP':
        return _mopBenefits(context);
      case 'UREA':
        return _ureaBenefits(context);
      default:
        return [
          Text(
            'No benefits available.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ];
    }
  }

  List<Widget> _tspBenefits(BuildContext context) => [
    Text(
      'Unlock the power of phosphorus to nourish your soil, strengthen plant health, and boost crop yields.',
      style: Theme.of(context).textTheme.bodyMedium,
    ),
    const SizedBox(height: 12),
    _SectionHeader(label: 'How TSP can boost your soil productivity?'),
    const _Bullet(
      icon: Icons.science_outlined,
      text: '46% Phosphate: Delivers essential nutrients to the soil.',
    ),
    const _Bullet(
      icon: Icons.bubble_chart_outlined,
      text:
          '11–16% Calcium: Supports balanced growth, nutrition, and soil structure.',
    ),
    const _Bullet(
      icon: Icons.spa_outlined,
      text: 'Crop development: Enhances growth and boosts yields.',
    ),
    const _Bullet(
      icon: Icons.opacity_outlined,
      text: '+90% water solubility: Ensures quick nutrient uptake.',
    ),
    const _Bullet(
      icon: Icons.agriculture_outlined,
      text:
          'Ideal for a wide range of crops: Meets diverse agricultural needs.',
    ),
    const SizedBox(height: 12),
    _SectionHeader(label: 'Soil productivity'),
    const _Bullet(
      icon: Icons.auto_graph_outlined,
      text:
          'High phosphate concentration: Tackles soil phosphorus deficiencies with precision fertilization.',
    ),
    const _Bullet(
      icon: Icons.clean_hands_outlined,
      text:
          'Nitrogen-free: Prevents leaching, ensuring balanced soil health and better N use efficiency.',
    ),
    const _Bullet(
      icon: Icons.grass_outlined,
      text:
          'Soil fertility enhancement: Supports restoration of soil health and productivity.',
    ),
    const SizedBox(height: 12),
    _SectionHeader(label: 'Root development'),
    const _Bullet(
      icon: Icons.nature_outlined,
      text: 'High phosphorus availability: Crucial for early growth stages.',
    ),
    const _Bullet(
      icon: Icons.forest_outlined,
      text:
          'Strong root development: Builds robust root system for better uptake of water and nutrients.',
    ),
    const _Bullet(
      icon: Icons.swap_vert_outlined,
      text: 'Better root-to-shoot ratio: Supports balanced growth.',
    ),
    const SizedBox(height: 12),
    _SectionHeader(label: 'Water-soluble properties'),
    const _Bullet(
      icon: Icons.water_drop_outlined,
      text:
          'Easily absorbed by plants: Enhances performance even in low-moisture conditions.',
    ),
    const _Bullet(
      icon: Icons.safety_divider,
      text:
          'Vital nutrients retention: Helps needed nutrients stay available in the soil.',
    ),
    const SizedBox(height: 12),
    _SectionHeader(label: 'Crop-friendly'),
    const _Bullet(
      icon: Icons.eco_outlined,
      text: 'Suitable for diverse crops: Pulses, cereals, oilseeds, and more.',
    ),
    const _Bullet(
      icon: Icons.local_florist_outlined,
      text:
          'Good source of P for basal fertilization: Integrates easily into planting routines.',
    ),
    const _Bullet(
      icon: Icons.grass_outlined,
      text: 'Healthy crops development: Supports strong and productive plants.',
    ),
    const SizedBox(height: 12),
    _SectionHeader(label: 'Environmental benefits'),
    const _Bullet(
      icon: Icons.energy_savings_leaf_outlined,
      text: 'Low‑carbon fertilizer: Environment‑friendly mineral solution.',
    ),
    const _Bullet(
      icon: Icons.balance_outlined,
      text:
          'Phosphorus & calcium input: Supplies key nutrients for healthy crops.',
    ),
    const _Bullet(
      icon: Icons.public_outlined,
      text:
          'Sustainable agriculture: Supports the 4R approach — right source, time, rate, and place.',
    ),
  ];

  List<Widget> _sspBenefits(BuildContext context) => const [
    _SectionHeader(label: 'Key advantages'),
    _Bullet(
      icon: Icons.science_outlined,
      text: '16% P₂O₅ with sulfur and calcium for balanced nutrition.',
    ),
    _Bullet(
      icon: Icons.water_drop_outlined,
      text: 'Improves phosphorus availability in alkaline soils.',
    ),
    _Bullet(
      icon: Icons.grass_outlined,
      text: 'Enhances root vigor and early growth.',
    ),
  ];

  List<Widget> _mopBenefits(BuildContext context) => const [
    _SectionHeader(label: 'Key advantages'),
    _Bullet(
      icon: Icons.science_outlined,
      text: '60% K₂O for improved water regulation and stress tolerance.',
    ),
    _Bullet(
      icon: Icons.spa_outlined,
      text: 'Improves crop quality, size, and disease resistance.',
    ),
  ];

  List<Widget> _ureaBenefits(BuildContext context) => const [
    _SectionHeader(label: 'Key advantages'),
    _Bullet(
      icon: Icons.science_outlined,
      text: '46% nitrogen for vigorous vegetative growth.',
    ),
    _Bullet(
      icon: Icons.tips_and_updates_outlined,
      text: 'Apply in split doses to reduce losses and improve efficiency.',
    ),
  ];
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Bullet({required this.icon, required this.text});

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
