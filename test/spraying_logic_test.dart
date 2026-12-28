import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/services/spraying_logic.dart';

void main() {
  test('computeDeltaT returns expected range', () {
    final d1 = computeDeltaT(25.0, 50.0);
    final d2 = computeDeltaT(30.0, 20.0);
    expect(d1, isA<double>());
    expect(d2, isA<double>());
    // DeltaT should be higher when humidity is lower (all else equal)
    expect(d2, greaterThan(d1));
  });

  test('rainPenalty', () {
    expect(rainPenalty(0, null), 0);
    expect(rainPenalty(0.05, null), 70);
    expect(rainPenalty(0.2, null), 100);
    expect(rainPenalty(null, 0.1), 0);
    expect(rainPenalty(null, 0.3), 70);
    expect(rainPenalty(null, 0.7), 100);
    expect(rainPenalty(null, null), 70);
  });

  test('windPenalty', () {
    expect(windPenalty(10), 0);
    expect(windPenalty(15), 60);
    expect(windPenalty(30), 100);
  });

  test('deltaTPenalty', () {
    expect(deltaTPenalty(5), 0);
    expect(deltaTPenalty(1), 40);
    expect(deltaTPenalty(9), 40);
    expect(deltaTPenalty(11), 100);
    expect(deltaTPenalty(-1), 20);
  });

  test('hourlyScore', () {
    // Optimal: temp=27, hum=80, wind=8, rain=0
    final score1 = hourlyScore(27, 80, 8, 0, null);
    expect(score1, 100);

    // Moderate: add light rain
    final score2 = hourlyScore(27, 80, 8, 0.05, null);
    expect(score2, lessThan(70));
    expect(score2, greaterThanOrEqualTo(40));
  });

  test('classifyByScore', () {
    expect(classifyByScore(80), SprayClass.optimal);
    expect(classifyByScore(50), SprayClass.moderate);
    expect(classifyByScore(30), SprayClass.unfavourable);
  });

  test('classifyByInputs', () {
    final c1 = classifyByInputs(
      tempC: 27,
      rhPercent: 80,
      windKmh: 8,
      rainMm: 0,
    );
    expect(c1, SprayClass.optimal);

    final c2 = classifyByInputs(
      tempC: 27,
      rhPercent: 80,
      windKmh: 8,
      rainMm: 0.05,
    );
    expect(c2, SprayClass.moderate);
  });

  test('classifyDeltaT', () {
    expect(classifyDeltaT(5), SprayClass.optimal);
    expect(classifyDeltaT(1), SprayClass.moderate);
    expect(classifyDeltaT(11), SprayClass.unfavourable);
  });

  test('classifyRain', () {
    expect(classifyRain(0), SprayClass.optimal);
    expect(classifyRain(0.05), SprayClass.moderate);
    expect(classifyRain(0.2), SprayClass.unfavourable);
  });

  test('classifyWind', () {
    expect(classifyWind(10), SprayClass.optimal);
    expect(classifyWind(15), SprayClass.moderate);
    expect(classifyWind(30), SprayClass.unfavourable);
  });

  test('aggregatePillStatus', () {
    final now = DateTime.now();
    final statuses = [
      (time: now, status: SprayClass.optimal),
      (time: now.add(Duration(hours: 1)), status: SprayClass.optimal),
      (time: now.add(Duration(hours: 2)), status: SprayClass.moderate),
    ];
    final result = aggregatePillStatus(statuses);
    expect(result.status, SprayClass.optimal);
    expect(result.untilTime, now.add(Duration(hours: 1)));
  });

  test('classifyByConditions respects precipitation and wind', () {
    // heavy rain -> unfavourable
    final c1 = classifyByConditions(
      deltaT: 4,
      windKmh: 5,
      precipitationMm: 1.0,
    );
    expect(c1, SprayClass.unfavourable);

    // high wind -> unfavourable
    final c2 = classifyByConditions(deltaT: 4, windKmh: 30, precipitationMm: 0);
    expect(c2, SprayClass.unfavourable);

    // deltaT too large -> unfavourable
    final c3 = classifyByConditions(deltaT: 11, windKmh: 5, precipitationMm: 0);
    expect(c3, SprayClass.unfavourable);

    // deltaT low -> moderate
    final c4 = classifyByConditions(
      deltaT: 1.0,
      windKmh: 5,
      precipitationMm: 0,
    );
    expect(c4, SprayClass.moderate);

    // nominal good values -> optimal
    final c5 = classifyByConditions(
      deltaT: 4.0,
      windKmh: 5,
      precipitationMm: 0,
    );
    expect(c5, SprayClass.optimal);

    // light drizzle should be moderate
    final c6 = classifyByConditions(
      deltaT: 4.0,
      windKmh: 5,
      precipitationMm: 0.05,
    );
    expect(c6, SprayClass.moderate);
  });
}
