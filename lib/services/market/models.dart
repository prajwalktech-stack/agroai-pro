import 'package:agroai_pro/services/config.dart';
import 'fx_service.dart';

/// Shared models for market price data across providers (Agmarknet, FAO FPMA)
class CommodityPrice {
  final String commodity; // e.g., Tomato, Rice
  final String unit; // e.g., Rs/quintal, USD/tonne
  final double price; // numeric price in given unit
  final DateTime date;
  final String market; // mandi/country/market name
  final String source; // 'agmarknet' | 'fao-fpma'

  CommodityPrice({
    required this.commodity,
    required this.unit,
    required this.price,
    required this.date,
    required this.market,
    required this.source,
  });
}

class PriceComparison {
  final CommodityPrice local;
  final CommodityPrice international;

  PriceComparison({required this.local, required this.international});
}

/// Conversion helpers for unit and currency normalization
class PriceConverter {
  // Normalize local and intl to per-kg in INR for easier comparison
  // Returns tuple (value, unitLabel)
  static (double, String) toInrPerKg(CommodityPrice p, {double? usdInr}) {
    final u = p.unit.toLowerCase();
    double value = p.price;
    String unitLabel = '₹/kg';
    // Convert quantity unit first
    if (u.contains('quintal')) {
      value = value / 100.0; // per kg
    } else if (u.contains('tonne') || u.contains('ton')) {
      value = value / 1000.0; // per kg
    } else if (u.contains('/kg') || u.endsWith('kg')) {
      // already per kg
    } else {
      // unknown quantity, leave as-is and adjust unit label
      unitLabel = p.unit;
    }
    // Currency conversion
    if (u.contains('usd')) {
      final rate = usdInr ?? (double.tryParse(AppConfig.fxUsdInrRate) ?? 83.0);
      value = value * rate;
    } else if (u.contains('rs') || u.contains('inr') || p.unit.contains('₹')) {
      // already INR
    } else {
      // unknown currency; keep unit label as-is
      unitLabel = p.unit;
    }
    return (value, unitLabel);
  }

  // Async variant that can fetch FX rate
  static Future<(double, String)> toInrPerKgAsync(CommodityPrice p) async {
    final u = p.unit.toLowerCase();
    if (u.contains('usd')) {
      final rate = await FxService.usdToInrOrFallback();
      return toInrPerKg(p, usdInr: rate);
    }
    return toInrPerKg(p);
  }
}
