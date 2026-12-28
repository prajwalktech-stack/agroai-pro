// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:convert';
import 'package:http/http.dart' as http;

class AgmarknetRecord {
  final String state;
  final String district;
  final String market;
  final String commodity;
  final String variety;
  final String arrivalDate;
  final double? minPrice;
  final double? maxPrice;
  final double? modalPrice;

  AgmarknetRecord({
    required this.state,
    required this.district,
    required this.market,
    required this.commodity,
    required this.variety,
    required this.arrivalDate,
    this.minPrice,
    this.maxPrice,
    this.modalPrice,
  });

  factory AgmarknetRecord.fromJson(Map<String, dynamic> j) {
    double? toD(v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      final s = v.toString().replaceAll(',', '');
      return double.tryParse(s);
    }

    String s(String key) => (j[key] ?? '').toString();

    return AgmarknetRecord(
      state: s('state'),
      district: s('district'),
      market: s('market'),
      commodity: s('commodity'),
      variety: s('variety'),
      arrivalDate: s('arrival_date'),
      minPrice: toD(j['min_price']),
      maxPrice: toD(j['max_price']),
      modalPrice: toD(j['modal_price']),
    );
  }

  Map<String, dynamic> toJson() => {
    'state': state,
    'district': district,
    'market': market,
    'commodity': commodity,
    'variety': variety,
    'arrival_date': arrivalDate,
    'min_price': minPrice,
    'max_price': maxPrice,
    'modal_price': modalPrice,
  };
}

class AgmarknetService {
  Future<List<AgmarknetRecord>> fetchPrices({
    required String resourceUrl,
    required String apiKey,
    String? state,
    String? commodity,
    int limit = 10,
  }) async {
    if (resourceUrl.isEmpty) {
      throw ArgumentError('Agmarknet resource URL is required');
    }
    if (apiKey.isEmpty) {
      throw ArgumentError('data.gov.in API key is required');
    }

    final base = Uri.parse(resourceUrl);
    final qp = <String, String>{
      'api-key': apiKey,
      'format': 'json',
      'limit': limit.toString(),
      'offset': '0',
    };
    if (state != null && state.isNotEmpty) {
      qp['filters[state]'] = state;
    }
    if (commodity != null && commodity.isNotEmpty) {
      qp['filters[commodity]'] = commodity;
    }
    final uri = base.replace(queryParameters: {...base.queryParameters, ...qp});

    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}: ${res.reasonPhrase ?? ''}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final records =
        (json['records'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    return records.map(AgmarknetRecord.fromJson).toList();
  }
}
