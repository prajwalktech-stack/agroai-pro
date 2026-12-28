import 'package:shared_preferences/shared_preferences.dart';

class FarmLocation {
  final double lat;
  final double lon;
  const FarmLocation(this.lat, this.lon);
}

class FarmLocationService {
  static const _kLat = 'farm_lat';
  static const _kLon = 'farm_lon';

  static Future<FarmLocation?> getFarmLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(_kLat);
    final lon = prefs.getDouble(_kLon);
    if (lat == null || lon == null) return null;
    return FarmLocation(lat, lon);
  }

  static Future<void> setFarmLocation(double lat, double lon) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kLat, lat);
    await prefs.setDouble(_kLon, lon);
  }

  static Future<void> clearFarmLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLat);
    await prefs.remove(_kLon);
  }
}
