import 'dart:math';

class FertilizerSolver {
  // Simple solver that tries to find combination of Urea, DAP, and MOP
  // to meet N,P,K totals (kg). Uses a bounded search/greedy approach.
  // Returns map of fertilizer name -> kg
  static Map<String, double> mixForTarget({
    required double targetN,
    required double targetP,
    required double targetK,
  }) {
    // nutrient fractions
    const urea = {'N': 0.46, 'P': 0.0, 'K': 0.0};
    const dap = {'N': 0.18, 'P': 0.20, 'K': 0.0};
    const mop = {'N': 0.0, 'P': 0.0, 'K': 0.50};

    // If all targets are zero, return zeros
    if (targetN <= 0 && targetP <= 0 && targetK <= 0) {
      return {'Urea': 0.0, 'DAP': 0.0, 'MOP': 0.0};
    }

    // We'll search for reasonable kg amounts by iterating over DAP and MOP
    // in coarse steps and compute required Urea to fill remaining N.
    double bestScore = double.infinity;
    Map<String, double> best = {'Urea': 0.0, 'DAP': 0.0, 'MOP': 0.0};

    // upper bounds (kg)
    final maxDAP = min(
      1000,
      (targetP > 0 ? (targetP / 0.1).ceil() + 200 : 200),
    );
    final maxMOP = min(
      1000,
      (targetK > 0 ? (targetK / 0.2).ceil() + 200 : 200),
    );

    for (int dapKg = 0; dapKg <= maxDAP; dapKg += 5) {
      for (int mopKg = 0; mopKg <= maxMOP; mopKg += 5) {
        final providedP = dapKg * dap['P']!;
        final providedK = mopKg * mop['K']!;
        // Estimate remaining N requirement after DAP contribution
        final providedNFromDAP = dapKg * dap['N']!;
        final remainingN = max(0.0, targetN - providedNFromDAP);

        // compute urea needed to cover remaining N
        final ureaKg = urea['N']! > 0 ? remainingN / urea['N']! : 0.0;

        // Compute overall delivered nutrients
        final finalN = providedNFromDAP + ureaKg * urea['N']!;
        final finalP = providedP;
        final finalK = providedK;

        // score by squared relative error
        double score = 0.0;
        if (targetN > 0) {
          score += pow((finalN - targetN) / targetN, 2).toDouble();
        }
        if (targetP > 0) {
          score += pow((finalP - targetP) / targetP, 2).toDouble();
        }
        if (targetK > 0) {
          score += pow((finalK - targetK) / targetK, 2).toDouble();
        }

        // penalize large total mass
        final totalMass = dapKg + mopKg + ureaKg;
        score += totalMass / 10000.0;

        if (score < bestScore) {
          bestScore = score;
          best['Urea'] = ureaKg;
          best['DAP'] = dapKg.toDouble();
          best['MOP'] = mopKg.toDouble();
        }
      }
    }

    return best;
  }
}
