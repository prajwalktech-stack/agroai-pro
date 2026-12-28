import 'soil_models.dart';

class FertilizerAdvice {
  final String summary;
  final Map<String, String>
  recommendations; // e.g., {'N':'medium', 'P':'low', 'K':'high'}
  FertilizerAdvice(this.summary, this.recommendations);
}

class FertilizerAdvisor {
  // Simple heuristic: pH and N inform N/P/K emphasis.
  static FertilizerAdvice advise(SoilProperties s) {
    final rec = <String, String>{'N': 'medium', 'P': 'medium', 'K': 'medium'};
    final lines = <String>[];

    if (s.ph != null) {
      if (s.ph! < 5.5) {
        lines.add(
          'Soil is acidic (pH ${s.ph!.toStringAsFixed(1)}). Consider liming and avoid excessive ammonium forms.',
        );
        rec['P'] = 'high';
      } else if (s.ph! > 7.5) {
        lines.add(
          'Soil is alkaline (pH ${s.ph!.toStringAsFixed(1)}). Prefer nitrate-based N and consider chelated micronutrients.',
        );
        rec['P'] = 'low';
      }
    }

    if (s.nitrogen != null) {
      if (s.nitrogen! < 1.0) {
        rec['N'] = 'high';
        lines.add('Total nitrogen is low; prioritize N in the basal dose.');
      } else if (s.nitrogen! > 2.5) {
        rec['N'] = 'low';
        lines.add('Nitrogen is relatively sufficient; avoid over-application.');
      }
    }

    if (s.clay != null && s.clay! > 40) {
      lines.add(
        'High clay content; split N applications to improve efficiency.',
      );
    }

    final summary = lines.isEmpty
        ? 'Balanced NPK is recommended based on available soil indicators.'
        : lines.join(' ');

    return FertilizerAdvice(summary, rec);
  }
}
