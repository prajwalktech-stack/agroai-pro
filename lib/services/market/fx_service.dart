import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class FxService {
  static const _kFxValue = 'fx_usd_inr_cached_value';
  static const _kFxTs = 'fx_usd_inr_cached_ts';
  static const Duration _ttl = Duration(hours: 12);

  static Future<double> usdToInrOrFallback() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final ts = prefs.getInt(_kFxTs);
      if (ts != null) {
        final when = DateTime.fromMillisecondsSinceEpoch(ts);
        if (now.difference(when) < _ttl) {
          final v = prefs.getDouble(_kFxValue);
          if (v != null && v > 0) return v;
        }
      }

      final rate = await _fetchUsdToInr();
      if (rate != null && rate > 0) {
        await prefs.setDouble(_kFxValue, rate);
        await prefs.setInt(_kFxTs, now.millisecondsSinceEpoch);
        return rate;
      }
    } catch (_) {}
    return double.tryParse(AppConfig.fxUsdInrRate) ?? 83.0;
  }

  static Future<double?> _fetchUsdToInr() async {
    final uri = Uri.parse(
      'https://api.exchangerate.host/latest?base=USD&symbols=INR',
    );
    final res = await http.get(uri);
    if (res.statusCode != 200) return null;
    final jsonMap = json.decode(res.body) as Map<String, dynamic>;
    final rates = jsonMap['rates'] as Map<String, dynamic>?;
    if (rates == null) return null;
    final v = rates['INR'];
    return (v is num) ? v.toDouble() : double.tryParse(v.toString());
  }
}
