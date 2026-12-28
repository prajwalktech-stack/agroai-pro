import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'models.dart';

/// FAO FPMA international price client (public JSON endpoints)
/// Docs are not formally published, but endpoints like
///  - /InternationalPrices?commodity=Rice
///  - /commodities
/// are commonly used by the FPMA tool.
class FaoFpmaClient {
  // Map common commodity names to FPMA expected identifiers
  static const Map<String, String> _commodityMap = {
    'paddy': 'Rice',
    'rice': 'Rice',
    'wheat': 'Wheat',
    'maize': 'Maize',
    'corn': 'Maize',
    'soy': 'Soybean',
    'soybean': 'Soybean',
    'sugar': 'Sugar',
    'sugarcane': 'Sugar',
    'cotton': 'Cotton',
    'tomato': 'Tomatoes',
    'onion': 'Onions',
    'potato': 'Potatoes',
  };

  // Simple in-memory cache (commodity -> (ts, price))
  static final Map<String, (DateTime, CommodityPrice)> _cache = {};
  static const Duration _cacheTtl = Duration(minutes: 5);

  static String normalizeCommodity(String name) {
    final key = name.trim().toLowerCase();
    return _commodityMap[key] ?? name;
  }

  static Future<CommodityPrice> latestInternationalPrice({
    required String commodity,
    String currency = 'USD',
  }) async {
    final normalized = normalizeCommodity(commodity);
    final now = DateTime.now();
    final c = _cache[normalized];
    if (c != null && now.difference(c.$1) < _cacheTtl) {
      return c.$2;
    }
    final base = AppConfig.faoFpmaBaseUrl;
    final uri = Uri.parse(
      '$base/InternationalPrices',
    ).replace(queryParameters: {'commodity': normalized});
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('FAO FPMA HTTP ${res.statusCode}');
    }
    final data = json.decode(res.body);
    final result = parseLatestInternationalPrice(data, commodity: normalized);
    _cache[normalized] = (now, result);
    return result;
  }

  /// Parse the latest record from a FPMA InternationalPrices JSON list.
  /// Exposed for unit testing without network.
  static CommodityPrice parseLatestInternationalPrice(
    Object? data, {
    required String commodity,
  }) {
    if (data is! List || data.isEmpty) {
      throw Exception('No FPMA data');
    }
    Map<String, dynamic> latest = data.first as Map<String, dynamic>;
    DateTime best =
        DateTime.tryParse(
          (latest['date'] ?? latest['Date'] ?? '').toString(),
        ) ??
        DateTime.fromMillisecondsSinceEpoch(0);
    for (final item in data) {
      final m = item as Map<String, dynamic>;
      final dt = DateTime.tryParse((m['date'] ?? m['Date'] ?? '').toString());
      if (dt != null && dt.isAfter(best)) {
        best = dt;
        latest = m;
      }
    }
    final price =
        double.tryParse(
          (latest['price'] ?? latest['Price'] ?? '0').toString(),
        ) ??
        0.0;
    final unit = (latest['unit'] ?? latest['Unit'] ?? 'USD/tonne').toString();
    final market =
        (latest['market'] ??
                latest['Market'] ??
                latest['country'] ??
                'International')
            .toString();
    return CommodityPrice(
      commodity: commodity,
      unit: unit,
      price: price,
      date: best == DateTime.fromMillisecondsSinceEpoch(0)
          ? DateTime.now()
          : best,
      market: market,
      source: 'fao-fpma',
    );
  }
}
