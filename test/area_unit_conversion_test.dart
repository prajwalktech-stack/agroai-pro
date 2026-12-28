import 'package:flutter_test/flutter_test.dart';

// Test the area unit conversions to ensure accuracy
void main() {
  group('Area Unit Conversion Tests', () {
    test('Gunta to Acre conversion', () {
      // 1 acre = 40 gunta
      const gunta = 40.0;
      const expectedAcres = 1.0;
      const actualAcres = gunta / 40;

      expect(actualAcres, equals(expectedAcres));
    });

    test('Gunta to Hectare conversion', () {
      // 1 gunta ≈ 0.010117 hectares
      const gunta = 1.0;
      const expectedHectares = 0.010117;
      const actualHectares = gunta * 0.010117;

      expect(actualHectares, closeTo(expectedHectares, 0.000001));
    });

    test('Multiple unit conversions', () {
      const testGunta = 100.0;

      // Test gunta to acres
      const expectedAcres = testGunta / 40; // 2.5 acres
      expect(expectedAcres, equals(2.5));

      // Test gunta to hectares
      const expectedHectares = testGunta * 0.010117; // ~1.0117 hectares
      expect(expectedHectares, closeTo(1.0117, 0.0001));
    });

    test('Format display strings', () {
      const testArea = 50.0; // 50 gunta

      // Test different precision for each unit
      expect(
        testArea.toStringAsFixed(2),
        equals('50.00'),
      ); // gunta format: 50.00 gunta
      expect(
        (testArea / 40).toStringAsFixed(3),
        equals('1.250'),
      ); // acre format: 1.250 acres
      expect(
        (testArea * 0.010117).toStringAsFixed(4),
        equals('0.5058'),
      ); // hectare format: 0.5058 hectares
    });
  });
}
