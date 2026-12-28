import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'models.dart';

/// Simple Agmarknet client using data.gov.in API
/// Docs: https://data.gov.in/help/api-user-manual
class AgmarknetClient {
  static const _base = 'https://api.data.gov.in/resource';
  static const Map<String, String> _commodityMap = {
    // Common user inputs to Agmarknet commodity field
    'paddy': 'Paddy',
    'rice': 'Rice',
    'wheat': 'Wheat',
    'maize': 'Maize',
    'corn': 'Maize',
    'soy': 'Soyabean',
    'soybean': 'Soyabean',
    'sugarcane': 'Sugarcane',
    'tomato': 'Tomato',
    'onion': 'Onion',
    'potato': 'Potato',
  };

  static String normalizeCommodity(String name) {
    final key = name.trim().toLowerCase();
    return _commodityMap[key] ?? name;
  }

  // Simple in-memory cache for a short TTL
  static final Map<String, (DateTime, CommodityPrice)> _cache = {};
  static const Duration _cacheTtl = Duration(minutes: 3);

  /// Fetch latest wholesale price for a commodity and market (mandi)
  /// - commodity: like 'Tomato'
  /// - state/market optional filters (if both null, returns top record)
  /// Note: Agmarknet prices are often Rs/quintal. Convert as needed in UI.
  static Future<CommodityPrice> latestPrice({
    required String commodity,
    String? state,
    String? market,
  }) async {
    final normalized = normalizeCommodity(commodity);
    final cacheKey = [normalized, state ?? '', market ?? ''].join('|');
    final now = DateTime.now();
    final c = _cache[cacheKey];
    if (c != null && now.difference(c.$1) < _cacheTtl) {
      return c.$2;
    }
    final apiKey = AppConfig.dataGovInApiKey;
    if (apiKey.isEmpty) {
      throw Exception('DATA_GOV_IN_API_KEY missing');
    }
    final rid = AppConfig.agmarknetResourceId;
    final uri = Uri.parse('$_base/$rid').replace(
      queryParameters: {
        'api-key': apiKey,
        'format': 'json',
        'limit': '1',
        'sort': 'arrival_date desc',
        'filters[commodity]': normalized,
        if (state != null) 'filters[state]': state,
        if (market != null) 'filters[market]': market,
      },
    );

    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Agmarknet HTTP ${res.statusCode}');
    }
    final data = json.decode(res.body) as Map<String, dynamic>;
    final records = (data['records'] as List?) ?? const [];
    if (records.isEmpty) {
      throw Exception('No Agmarknet records');
    }
    final r = records.first as Map<String, dynamic>;
    // Common fields: commodity, variety, arrival_date, min_price, max_price, modal_price, state, district, market, unit_of_price
    final priceStr =
        (r['modal_price'] ?? r['max_price'] ?? r['min_price'] ?? '0')
            .toString();
    final price = double.tryParse(priceStr) ?? 0.0;
    final unit = (r['unit_of_price'] ?? 'Rs/quintal').toString();
    final dateStr =
        (r['arrival_date'] ??
                r['timestamp'] ??
                DateTime.now().toIso8601String())
            .toString();
    final date = DateTime.tryParse(dateStr) ?? DateTime.now();
    final marketName = (r['market'] ?? r['district'] ?? 'Mandi').toString();

    return CommodityPrice(
      commodity: (r['commodity'] ?? normalized).toString(),
      unit: unit,
      price: price,
      date: date,
      market: marketName,
      source: 'agmarknet',
    );
  }

  // Unit helper: Rs/quintal -> Rs/kg; returns null if unsupported
  static double? rsPerQuintalToKg(double value, String unit) {
    if (unit.toLowerCase().contains('rs') &&
        unit.toLowerCase().contains('quintal')) {
      return value / 100.0;
    }
    return null;
  }
}
