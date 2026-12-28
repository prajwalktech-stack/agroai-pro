import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class AdvisorySection {
  final String title;
  final List<String> items;
  const AdvisorySection(this.title, this.items);
}

class IrrigationSchedule {
  final String stage;
  final String frequency; // e.g., 'Once every 7 days'
  final String amount; // e.g., '20 mm' or 'Drip: 2 L/hr'
  const IrrigationSchedule(this.stage, this.frequency, this.amount);
}

class FertilizerRecommendation {
  final String stage;
  final String recommendation; // e.g., 'Apply 50 kg/ha of N'
  const FertilizerRecommendation(this.stage, this.recommendation);
}

class CropAdvisory {
  static Map<String, dynamic>? _localData;

  static Future<void> loadLocalData([
    String assetPath = 'assets/data/crop_guides.json',
  ]) async {
    if (_localData != null) return;
    try {
      final raw = await _loadAsset(assetPath);
      if (raw != null) _localData = raw;
    } catch (_) {
      _localData = null;
    }
  }

  static Future<Map<String, dynamic>?> _loadAsset(String path) async {
    try {
      final raw = await rootBundle.loadString(path);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return json;
    } catch (_) {
      return null;
    }
  }

  // Return region-and-season-aware advisory sections for a crop name
  static List<AdvisorySection> guidanceFor(
    String crop, {
    String region = '',
    String season = '',
  }) {
    final c = crop.toLowerCase();
    // Simple heuristic: tailor messages for a few crops, fallback to generic
    if (c.contains('tomato')) {
      return [
        const AdvisorySection('Soil Preparation', [
          'Ensure well-drained loamy soil. Add compost (20–30 t/ha) and well-rotted FYM.',
          'Raise beds to improve drainage in heavy soils.',
        ]),
        const AdvisorySection('Planting & Spacing', [
          'Transplant seedlings at 4–6 leaf stage, spacing 60cm x 45cm.',
          'Use healthy seedlings free from pests and diseases.',
        ]),
        const AdvisorySection('Fertilizer & Pesticide', [
          'Basal: Apply 50% of required N, full P and K at planting.',
          'Top dress N in splits at 30 and 60 days after transplanting.',
          'For early blight use copper-based fungicides; follow label rates.',
        ]),
        const AdvisorySection('Water & Irrigation', [
          'Use drip irrigation where possible; maintain soil moisture but avoid waterlogging.',
          'Increase irrigation during flowering and fruit set.',
        ]),
        const AdvisorySection('Harvesting', [
          'Harvest when fruits reach market size and color; handle gently to avoid bruising.',
        ]),
      ];
    }

    if (c.contains('paddy') || c.contains('rice')) {
      return [
        const AdvisorySection('Soil Preparation', [
          'Puddling recommended for lowland rice to reduce percolation losses.',
          'Use well-leveled fields for uniform water depth.',
        ]),
        const AdvisorySection('Planting', [
          'Use recommended varieties for your region and season.',
        ]),
        const AdvisorySection('Fertilizer & Pesticide', [
          'Apply basal N and split N applications at tillering and panicle initiation.',
          'Monitor for blast and sheath blight; follow integrated pest management.',
        ]),
        const AdvisorySection('Irrigation Scheduling', [
          'Maintain 2–5 cm standing water during active tillering.',
          'Drain field 1–2 weeks before harvest to aid drying.',
        ]),
      ];
    }

    // Generic fallback guidance
    return [
      const AdvisorySection('Soil Preparation', [
        'Incorporate compost and well-rotted FYM before sowing.',
        'Apply appropriate biofertilizers based on crop family.',
      ]),
      const AdvisorySection('Pest & Disease Management', [
        'Scout regularly; remove infected plants and practice crop rotation.',
        'Use recommended pesticides only when economic thresholds are crossed.',
      ]),
      const AdvisorySection('Irrigation', [
        'Irrigate based on crop growth stage and soil moisture monitoring.',
      ]),
      const AdvisorySection('Harvesting & Post-harvest', [
        'Harvest at the right maturity and follow proper handling to minimize losses.',
      ]),
    ];
  }

  static List<FertilizerRecommendation> fertilizerPlan(String crop) {
    final c = crop.toLowerCase();
    if (c.contains('tomato')) {
      return const [
        FertilizerRecommendation(
          'Basal',
          'Apply 25–50 kg N/ha, full P and K as per soil test',
        ),
        FertilizerRecommendation('30 DAT', 'Top-dress 25 kg N/ha'),
        FertilizerRecommendation('60 DAT', 'Top-dress 25 kg N/ha'),
      ];
    }
    if (c.contains('paddy') || c.contains('rice')) {
      return const [
        FertilizerRecommendation(
          'Basal',
          'Apply P and K as recommended; split N at tillering',
        ),
      ];
    }
    return const [
      FertilizerRecommendation(
        'General',
        'Follow soil test recommendations; use balanced NPK',
      ),
    ];
  }

  static List<IrrigationSchedule> irrigationPlan(String crop) {
    final c = crop.toLowerCase();
    if (c.contains('tomato')) {
      return const [
        IrrigationSchedule(
          'Vegetative',
          'Every 5–7 days',
          'Drip: 2–3 L/hr per emitter',
        ),
        IrrigationSchedule(
          'Flowering & Fruit set',
          'Every 2–4 days',
          'Increase to maintain soil moisture',
        ),
      ];
    }
    if (c.contains('paddy') || c.contains('rice')) {
      return const [
        IrrigationSchedule(
          'Tillering',
          'Maintain 2–5 cm water depth',
          'Flood irrigation',
        ),
        IrrigationSchedule(
          'Panicle initiation',
          'Maintain standing water',
          'Flood irrigation',
        ),
      ];
    }
    return const [
      IrrigationSchedule(
        'General',
        'Monitor soil moisture',
        'Apply as needed based on crop stage',
      ),
    ];
  }

  // Return simple NPK target values (kg/ha) if available from local data
  static Map<String, int>? npkTargets(String crop) {
    if (_localData == null) return null;
    final key = crop.toLowerCase();
    if (_localData!.containsKey(key)) {
      final map = _localData![key] as Map<String, dynamic>?;
      if (map != null && map.containsKey('npk')) {
        final npk = map['npk'] as Map<String, dynamic>;
        return {
          'N': (npk['N'] as num).toInt(),
          'P': (npk['P'] as num).toInt(),
          'K': (npk['K'] as num).toInt(),
        };
      }
    }
    return null;
  }
}
