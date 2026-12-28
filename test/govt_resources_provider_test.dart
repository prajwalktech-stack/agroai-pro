import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/features/farmer/govt_schemes/data/govt_resources.dart';

void main() {
  group('GovtResourcesProvider', () {
    const provider = GovtResourcesProvider();

    test('schemes returns non-empty curated list with expected items', () {
      final items = provider.schemes();
      expect(items, isNotEmpty);
      expect(items.any((e) => e.id == 'https://pmkisan.gov.in'), isTrue);
      expect(items.any((e) => e.id == 'https://pmfby.gov.in'), isTrue);
    });

    test('machinery includes PM-KUSUM solar pumps', () {
      final items = provider.machinery();
      expect(items.any((e) => e.id == 'https://mnre.gov.in'), isTrue);
    });

    test('technologies includes drones and weather services', () {
      final items = provider.technologies();
      expect(
        items.any((e) => e.id == 'https://digitalsky.dgca.gov.in'),
        isTrue,
      );
      expect(items.any((e) => e.id == 'https://mausam.imd.gov.in'), isTrue);
    });

    test('central links include agricoop and e-NAM', () {
      final items = provider.centralLinks();
      expect(items.any((e) => e.id == 'https://agricoop.gov.in'), isTrue);
      expect(items.any((e) => e.id == 'https://enam.gov.in'), isTrue);
    });

    test('state portals contain several known states', () {
      final portals = provider.statePortals();
      expect(
        portals.keys,
        containsAll(<String>[
          'Maharashtra',
          'Karnataka',
          'Tamil Nadu',
          'Telangana',
        ]),
      );
      final mh = portals['Maharashtra']!;
      expect(
        mh.any((e) => e.id == 'https://krishi.maharashtra.gov.in'),
        isTrue,
      );
    });

    test('filter helper matches tags and query', () {
      final src = provider.schemes();
      final filtered = provider.filter(src, query: 'soil', tags: {'soil'});
      expect(
        filtered.every(
          (e) =>
              e.title.toLowerCase().contains('soil') ||
              e.description.toLowerCase().contains('soil'),
        ),
        isTrue,
      );
    });
  });
}
