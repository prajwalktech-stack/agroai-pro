import 'package:agroai_pro/services/market/fao_fpma_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FAO FPMA parse', () {
    test('parses latest by date', () {
      final data = [
        {
          'date': '2024-07-01',
          'price': '410',
          'unit': 'USD/tonne',
          'market': 'International',
        },
        {
          'date': '2024-08-15',
          'price': '420',
          'unit': 'USD/tonne',
          'market': 'International',
        },
      ];
      final p = FaoFpmaClient.parseLatestInternationalPrice(
        data,
        commodity: 'Rice',
      );
      expect(p.price, 420);
      expect(p.unit, 'USD/tonne');
      expect(p.commodity, 'Rice');
    });

    test('throws on empty', () {
      expect(
        () =>
            FaoFpmaClient.parseLatestInternationalPrice([], commodity: 'Rice'),
        throwsA(isA<Exception>()),
      );
    });
  });
}
