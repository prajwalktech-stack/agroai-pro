import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:agroai_pro/services/identification/plant_id_models.dart';
import 'package:agroai_pro/services/identification/inaturalist_models.dart';

void main() {
  test('PlantIdResponse parsing includes disease details and taxonomy', () {
    final body = jsonEncode({
      'request_id': 'req123',
      'suggestions': [
        {
          'name': 'Solanum lycopersicum',
          'probability': 0.92,
          'details': {
            'common_names': ['Tomato'],
            'url': 'https://en.wikipedia.org/wiki/Tomato',
            'wiki_description': {'value': 'Tomato is a plant...'},
            'taxonomy': {'kingdom': 'Plantae', 'family': 'Solanaceae'},
          },
          'similar_images': [
            {'url': 'https://img/1.jpg'},
          ],
        },
      ],
      'health_assessment': {
        'is_healthy': false,
        'diseases': [
          {
            'name': 'Early Blight',
            'probability': 0.77,
            'details': {
              'url': 'https://example.com/eb',
              'description': 'Fungal disease',
            },
          },
        ],
      },
    });
    final parsed = PlantIdResponse.decode(body);
    expect(parsed.id, 'req123');
    expect(parsed.suggestions.first.commonName, 'Tomato');
    expect(parsed.suggestions.first.taxonomy?['family'], 'Solanaceae');
    expect(parsed.diseaseDetails.first.name, 'Early Blight');
    expect(parsed.diseaseDetails.first.probability, closeTo(0.77, 1e-6));
  });

  test('INatObservation parsing extracts basic fields', () {
    final raw = {
      'id': 101,
      'taxon': {
        'id': 202,
        'name': 'Helicoverpa armigera',
        'preferred_common_name': 'Cotton bollworm',
        'iconic_taxon_name': 'Insecta',
        'default_photo': {'medium_url': 'https://img/inat.jpg'},
      },
      'observed_on': '2024-06-01T00:00:00+00:00',
      'geojson': {
        'coordinates': [77.5946, 12.9716],
      },
    };
    final ob = INatObservation.fromJson(raw);
    expect(ob.id, 101);
    expect(ob.taxon?.id, 202);
    expect(ob.latitude, closeTo(12.9716, 1e-6));
    expect(ob.longitude, closeTo(77.5946, 1e-6));
  });
}
