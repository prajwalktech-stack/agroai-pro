import 'package:flutter/material.dart';

// Delta T index (°C): simple approximation for evaporation indicator
// deltaT_index = temp * (1 - humidity / 100)
double computeDeltaT(double tempC, double rhPercent) {
  final rh = (rhPercent.clamp(0, 100)) / 100.0;
  return tempC * (1 - rh);
}

enum SprayClass { optimal, moderate, unfavourable }

/// Penalty for rain (0-100)
double rainPenalty(double? rainMm, double? rainProb) {
  if (rainMm != null) {
    if (rainMm == 0) return 0;
    if (rainMm <= 0.1) return 70;
    return 100;
  }
  if (rainProb != null) {
    if (rainProb < 0.2) return 0;
    if (rainProb < 0.6) return 70;
    return 100;
  }
  return 70; // conservative fallback
}

/// Penalty for wind (0-100)
double windPenalty(double windKmh) {
  if (windKmh < 12) return 0;
  if (windKmh <= 25) return 60;
  return 100;
}

/// Penalty for deltaT (0-100)
double deltaTPenalty(double deltaT) {
  if (2 <= deltaT && deltaT <= 8) return 0;
  if ((0 <= deltaT && deltaT < 2) || (8 < deltaT && deltaT <= 10)) return 40;
  if (deltaT > 10) return 100;
  return 20; // <0
}

/// Compute hourly score (0-100)
double hourlyScore(
  double tempC,
  double rhPercent,
  double windKmh,
  double? rainMm,
  double? rainProb,
) {
  final d = computeDeltaT(tempC, rhPercent);
  final rr = rainPenalty(rainMm, rainProb);
  final wp = windPenalty(windKmh);
  final dp = deltaTPenalty(d);
  final score = 100 - (0.45 * rr + 0.30 * wp + 0.25 * dp);
  return score.clamp(0, 100);
}

/// Classify by score
SprayClass classifyByScore(double score) {
  if (score >= 70) return SprayClass.optimal;
  if (score >= 40) return SprayClass.moderate;
  return SprayClass.unfavourable;
}

/// Classify by inputs (new primary function)
/// Now includes time of day check - spraying is NOT recommended at night
SprayClass classifyByInputs({
  required double tempC,
  required double rhPercent,
  required double windKmh,
  double? rainMm,
  double? rainProb,
  DateTime? time,
}) {
  // Check if it's night time (before 6 AM or after 6 PM)
  if (time != null) {
    final hour = time.hour;
    if (hour < 6 || hour >= 18) {
      // Night time - spraying is NOT recommended
      return SprayClass.unfavourable;
    }
  }

  final score = hourlyScore(tempC, rhPercent, windKmh, rainMm, rainProb);
  return classifyByScore(score);
}

// Legacy function - updated to use new logic if possible, but keep signature
SprayClass classifyByConditions({
  required double deltaT,
  required double windKmh,
  required double precipitationMm,
}) {
  // Approximate temp and humidity from deltaT
  // deltaT = temp * (1 - rh/100)
  // But we can't reverse easily, so use old logic as fallback
  // For now, keep old logic but note it's deprecated
  if (precipitationMm > 0.1) return SprayClass.unfavourable;
  if (precipitationMm > 0 && precipitationMm <= 0.1) return SprayClass.moderate;
  if (windKmh > 25) return SprayClass.unfavourable;
  if (deltaT > 10) return SprayClass.unfavourable;

  if (deltaT < 2) return SprayClass.moderate;
  if (deltaT > 8 && deltaT <= 10) return SprayClass.moderate;
  if (windKmh >= 12 && windKmh <= 25) return SprayClass.moderate;

  return SprayClass.optimal;
}

/// Classify DeltaT for badge
SprayClass classifyDeltaT(double deltaT) {
  if (2 <= deltaT && deltaT <= 8) return SprayClass.optimal;
  if ((0 <= deltaT && deltaT < 2) || (8 < deltaT && deltaT <= 10)) {
    return SprayClass.moderate;
  }
  if (deltaT > 10) return SprayClass.unfavourable;
  return SprayClass.moderate; // <0
}

/// Classify rain for badge
SprayClass classifyRain(double? rainMm) {
  if (rainMm == null || rainMm == 0) return SprayClass.optimal;
  if (rainMm <= 0.1) return SprayClass.moderate;
  return SprayClass.unfavourable;
}

/// Classify wind for badge
SprayClass classifyWind(double windKmh) {
  if (windKmh < 12) return SprayClass.optimal;
  if (windKmh <= 25) return SprayClass.moderate;
  return SprayClass.unfavourable;
}

/// Aggregate statuses for dashboard pill
/// Returns (status, untilTime) where untilTime is the end of contiguous block or null for rest of day
({SprayClass status, DateTime? untilTime}) aggregatePillStatus(
  List<({DateTime time, SprayClass status})> hourlyStatuses,
) {
  if (hourlyStatuses.isEmpty) {
    return (status: SprayClass.unfavourable, untilTime: null);
  }

  final current = hourlyStatuses.first;
  final currentStatus = current.status;

  // Find contiguous block of current status starting from now
  int endIndex = 0;
  for (int i = 0; i < hourlyStatuses.length; i++) {
    if (hourlyStatuses[i].status == currentStatus) {
      endIndex = i;
    } else {
      break;
    }
  }

  final blockLength = endIndex + 1;
  if (blockLength > 6) {
    // Show rest of day
    return (status: currentStatus, untilTime: null);
  }

  final untilTime = hourlyStatuses[endIndex].time;
  return (status: currentStatus, untilTime: untilTime);
}

Color sprayColor(SprayClass c) {
  switch (c) {
    case SprayClass.optimal:
      return Colors.green;
    case SprayClass.moderate:
      return Colors.amber[800]!;
    case SprayClass.unfavourable:
      return Colors.pink[400]!;
  }
}

// Simple painter for a Delta T band chart (green 2-8, amber 0-2 & 8-10, red >10)
class DeltaTChart extends StatelessWidget {
  final List<Offset>
  samples; // tempC vs rh% lines for several deltaTs (optional)
  const DeltaTChart({super.key, this.samples = const []});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _DeltaTPainter(cs),
      size: const Size(double.infinity, 180),
    );
  }
}

class _DeltaTPainter extends CustomPainter {
  final ColorScheme cs;
  _DeltaTPainter(this.cs);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // background bands: roughly split to mimic the reference graphic
    final green = Paint()..color = Colors.green.withValues(alpha: 0.25);
    final amber = Paint()..color = Colors.amber.withValues(alpha: 0.25);
    final red = Paint()..color = Colors.pink.withValues(alpha: 0.25);

    // Bottom red (>10)
    canvas.drawRect(Rect.fromLTWH(0, h * 0.55, w, h * 0.45), red);
    // Center green (2-8)
    canvas.drawRect(Rect.fromLTWH(0, h * 0.18, w, h * 0.37), green);
    // Top amber (0-2) and bottom amber (8-10)
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.18), amber);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.50, w, h * 0.05), amber);

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..color = cs.outlineVariant
      ..strokeWidth = 1;
    canvas.drawRect(Offset.zero & size, border);

    // axes labels (minimal)
    // Skipped drawing text to keep painter simple.
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
