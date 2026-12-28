import 'package:flutter/material.dart';
import '/services/weather/models.dart';
import '/services/translation/unified_translation_service.dart';

/// Service class for calculating weather-based farming recommendations
/// Used by both Home Dashboard and Weather Intelligence Screen
class WeatherRecommendations {
  static final _translateService = UnifiedTranslationService();
  static final _translationCache = <String, String>{};

  /// Translate a string synchronously (uses cache if available)
  static String _tr(String text) {
    if (_translationCache.containsKey(text)) {
      return _translationCache[text]!;
    }
    // Fetch translation in background and cache it
    _translateService
        .translate(text)
        .then((translated) {
          _translationCache[text] = translated;
        })
        .catchError((_) {});
    return text; // Return original while translation is pending
  }
  // ============================================================================
  // SMART ALERTS LOGIC
  // ============================================================================

  /// Check for frost warning (temperature below 5°C)
  static Map<String, dynamic>? getFrostWarning(double temp) {
    if (temp < 5) {
      return {
        'title': _tr('Frost Warning'),
        'message': _tr('Temperature below 5°C. Protect sensitive crops!'),
        'icon': Icons.ac_unit,
        'color': Colors.blue.shade700,
      };
    }
    return null;
  }

  /// Check for heat alert (temperature above 35°C)
  static Map<String, dynamic>? getHeatAlert(double temp) {
    if (temp > 35) {
      return {
        'title': _tr('Heat Alert'),
        'message': _tr(
          'Extreme heat. Increase irrigation and monitor crop stress.',
        ),
        'icon': Icons.whatshot,
        'color': Colors.red.shade700,
      };
    }
    return null;
  }

  /// Check for heavy rain alert
  static Map<String, dynamic>? getRainAlert(double rain) {
    if (rain > 10) {
      return {
        'title': _tr('Heavy Rain Alert'),
        'message': _tr('Postpone field work. Risk of waterlogging.'),
        'icon': Icons.thunderstorm,
        'color': Colors.indigo.shade700,
      };
    } else if (rain > 2) {
      return {
        'title': _tr('Rain Expected'),
        'message': _tr('Light rain forecasted. Plan indoor activities.'),
        'icon': Icons.grain,
        'color': Colors.blue.shade600,
      };
    }
    return null;
  }

  /// Check for high wind warning
  static Map<String, dynamic>? getWindWarning(double wind) {
    if (wind > 15) {
      return {
        'title': _tr('High Wind Warning'),
        'message':
            '${_tr('Avoid spraying pesticides. Wind speed:')} ${wind.round()} km/h',
        'icon': Icons.air,
        'color': Colors.orange.shade700,
      };
    }
    return null;
  }

  /// Check for disease risk based on humidity and temperature
  static Map<String, dynamic>? getDiseaseRiskAlert(
    double humidity,
    double temp,
  ) {
    if (humidity > 85 && temp > 20 && temp < 30) {
      return {
        'title': _tr('Disease Risk High'),
        'message': _tr(
          'Warm & humid conditions favor fungal diseases. Monitor crops.',
        ),
        'icon': Icons.bug_report,
        'color': Colors.red.shade600,
      };
    }
    return null;
  }

  /// Check for ideal farming day
  static Map<String, dynamic>? getIdealFarmingDay(
    double temp,
    double rain,
    double wind,
  ) {
    if (temp >= 15 && temp <= 28 && rain < 0.5 && wind < 10) {
      return {
        'title': _tr('Ideal Farming Day'),
        'message': _tr('Perfect conditions for field work and spraying!'),
        'icon': Icons.check_circle,
        'color': Colors.green.shade700,
      };
    }
    return null;
  }

  /// Get all smart alerts for current conditions
  static List<Map<String, dynamic>> getAllAlerts({
    required double temp,
    required double rain,
    required double wind,
    required double humidity,
  }) {
    final alerts = <Map<String, dynamic>>[];

    final frost = getFrostWarning(temp);
    if (frost != null) alerts.add(frost);

    final heat = getHeatAlert(temp);
    if (heat != null) alerts.add(heat);

    final rainAlert = getRainAlert(rain);
    if (rainAlert != null) alerts.add(rainAlert);

    final windAlert = getWindWarning(wind);
    if (windAlert != null) alerts.add(windAlert);

    final diseaseAlert = getDiseaseRiskAlert(humidity, temp);
    if (diseaseAlert != null) alerts.add(diseaseAlert);

    final idealDay = getIdealFarmingDay(temp, rain, wind);
    if (idealDay != null) alerts.add(idealDay);

    return alerts;
  }

  // ============================================================================
  // IRRIGATION RECOMMENDATIONS
  // ============================================================================

  static String getIrrigationAdvice(double temp, double humidity, double rain) {
    if (rain > 5) {
      return _tr('❌ Skip irrigation today - adequate rainfall expected');
    }
    if (temp > 30 && humidity < 40) {
      return _tr(
        '✅ High evaporation conditions - irrigate in early morning (5-7 AM)',
      );
    }
    if (humidity > 70) {
      return _tr('⚠️ High humidity - reduce irrigation frequency');
    }
    return _tr('✅ Normal conditions - irrigate as per schedule');
  }

  static String getIrrigationStatus(double rain) {
    if (rain > 5) return _tr('Not Needed');
    return _tr('Recommended');
  }

  static String getIrrigationCondition(
    double temp,
    double rain,
    double humidity,
  ) {
    if (rain > 5) return _tr('Not Needed');
    if (temp > 35 || (temp > 30 && humidity < 40)) return _tr('Urgent');
    if (humidity > 70) return _tr('Reduced');
    return _tr('Normal');
  }

  static Color getIrrigationColor(String condition) {
    switch (condition) {
      case 'Urgent':
        return Colors.red;
      case 'Normal':
        return Colors.green;
      case 'Reduced':
        return Colors.orange;
      case 'Not Needed':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  // ============================================================================
  // SPRAYING RECOMMENDATIONS
  // ============================================================================

  static String getSprayingAdvice(double temp, double humidity, double rain) {
    final hour = DateTime.now().hour;

    // Check if it's night time (6 PM - 6 AM)
    if (hour < 6 || hour >= 18) {
      return _tr(
        '❌ Night time - spraying not recommended (spray between 6 AM - 6 PM)',
      );
    }

    if (rain > 1) {
      return _tr('❌ Rain expected - postpone spraying (24-48 hours)');
    }
    if (temp > 32) {
      return _tr('⚠️ Too hot - spray early morning or evening');
    }
    if (temp >= 20 && temp <= 30 && rain == 0) {
      return _tr('✅ Perfect conditions - ideal time for spraying (5-8 AM)');
    }
    return _tr('⚠️ Moderate conditions - proceed with caution');
  }

  static String getSprayingStatus(double temp, double rain) {
    final hour = DateTime.now().hour;

    // Check if it's night time (6 PM - 6 AM)
    if (hour < 6 || hour >= 18) return _tr('Unfavorable');

    if (rain > 1) return _tr('Unfavorable');
    if (temp >= 20 && temp <= 30) return _tr('Optimal');
    return _tr('Moderate');
  }

  static String getSprayingCondition(double temp, double rain, double wind) {
    final hour = DateTime.now().hour;

    // Check if it's night time (6 PM - 6 AM)
    if (hour < 6 || hour >= 18) return _tr('Avoid - Night Time');

    if (rain > 1 || wind > 15) return _tr('Avoid - High Wind');
    if (temp > 32) return _tr('Poor - Too Hot');
    if (temp >= 20 && temp <= 30 && wind < 10) return _tr('Ideal');
    return _tr('Favorable');
  }

  static Color getSprayingColor(String condition) {
    switch (condition) {
      case 'Ideal':
        return Colors.green;
      case 'Favorable':
        return Colors.lightGreen;
      case 'Poor - Too Hot':
        return Colors.orange;
      case 'Avoid - High Wind':
      case 'Avoid - Night Time':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  static IconData getSprayingIcon(String condition) {
    switch (condition) {
      case 'Ideal':
        return Icons.check_circle;
      case 'Favorable':
        return Icons.check;
      case 'Poor - Too Hot':
        return Icons.warning;
      case 'Avoid - High Wind':
      case 'Avoid - Night Time':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  // ============================================================================
  // HARVESTING RECOMMENDATIONS
  // ============================================================================

  static String getHarvestingAdvice(double temp, double humidity, double rain) {
    if (rain > 5) return _tr('❌ Heavy rain - postpone harvesting');
    if (humidity > 80) return _tr('⚠️ High moisture - ensure proper drying');
    if (rain == 0 && humidity < 70) {
      return _tr('✅ Excellent conditions for harvesting (9 AM - 4 PM)');
    }
    return _tr('✅ Good conditions - proceed with harvest');
  }

  static String getHarvestingStatus(double rain) {
    if (rain > 5) return _tr('Not Recommended');
    return _tr('Favorable');
  }

  // ============================================================================
  // DISEASE RISK ASSESSMENT
  // ============================================================================

  static String getDiseaseRiskAdvice(double temp, double humidity) {
    if (humidity > 85 && temp > 25) {
      return _tr(
        '⚠️ High risk - warm & humid. Monitor for fungal diseases. Apply preventive measures.',
      );
    }
    if (humidity > 70 && temp > 20) {
      return _tr('⚠️ Moderate risk - watch for leaf spot and blight symptoms');
    }
    return _tr('✅ Low risk - conditions unfavorable for disease development');
  }

  static String getDiseaseRiskStatus(double humidity) {
    if (humidity > 85) return _tr('High Risk');
    if (humidity > 70) return _tr('Moderate');
    return _tr('Low Risk');
  }

  // ============================================================================
  // SOIL MOISTURE ESTIMATION
  // ============================================================================

  static String estimateSoilMoisture(double rain, int humidity) {
    if (rain > 10) return _tr('Saturated');
    if (rain > 5 || humidity > 85) return _tr('Wet');
    if (rain > 2 || humidity > 70) return _tr('Moist');
    if (humidity > 50) return _tr('Moderate');
    return _tr('Dry');
  }

  // ============================================================================
  // FIELD WORK CONDITIONS
  // ============================================================================

  static String getFieldWorkCondition(double temp, double rain, double wind) {
    if (rain > 5) {
      return _tr('Not Recommended');
    }
    if (rain > 2) {
      return _tr('Difficult');
    }
    if (temp < 10 || temp > 35) {
      return _tr('Poor');
    }
    if (wind > 20) {
      return _tr('Difficult');
    }
    if (temp >= 15 && temp <= 28 && rain == 0 && wind < 10) {
      return _tr('Excellent');
    }
    return _tr('Good');
  }

  static Color getFieldWorkColor(String condition) {
    switch (condition) {
      case 'Excellent':
        return Colors.green;
      case 'Good':
        return Colors.lightGreen;
      case 'Poor':
        return Colors.orange;
      case 'Difficult':
        return Colors.deepOrange;
      case 'Not Recommended':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  static IconData getFieldWorkIcon(String condition) {
    switch (condition) {
      case 'Excellent':
        return Icons.check_circle;
      case 'Good':
        return Icons.check;
      case 'Poor':
        return Icons.warning;
      case 'Difficult':
        return Icons.error_outline;
      case 'Not Recommended':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  // ============================================================================
  // DAILY FORECAST RECOMMENDATIONS
  // ============================================================================

  static Color getDayRecommendationColor(DailyWeather day) {
    if (day.precipitationSumMm > 10) return Colors.blue.shade50;
    if (day.maxTempC > 35) return Colors.orange.shade50;
    return Colors.green.shade50;
  }

  static IconData getDayRecommendationIcon(DailyWeather day) {
    if (day.precipitationSumMm > 10) return Icons.umbrella;
    if (day.maxTempC > 35) return Icons.wb_sunny;
    return Icons.agriculture;
  }

  static String getDayRecommendation(DailyWeather day) {
    if (day.precipitationSumMm > 10) {
      return _tr('Heavy rain expected. Indoor work recommended.');
    } else if (day.precipitationSumMm > 2) {
      return _tr('Light rain possible. Complete urgent field work early.');
    } else if (day.maxTempC > 35) {
      return _tr(
        'Very hot day. Ensure adequate irrigation. Work during cooler hours.',
      );
    } else if (day.maxTempC < 10) {
      return _tr('Cold day. Protect sensitive crops. Limit outdoor exposure.');
    }
    return _tr('Good day for regular farm activities and field work.');
  }

  static String getDailyWeatherDescription(DailyWeather day) {
    if (day.precipitationSumMm > 10) return _tr('Heavy rainfall expected');
    if (day.precipitationSumMm > 2) return _tr('Light showers possible');
    return _tr('Mostly sunny');
  }

  static IconData getDailyWeatherIcon(DailyWeather day) {
    if (day.precipitationSumMm > 10) return Icons.thunderstorm;
    if (day.precipitationSumMm > 2) return Icons.grain;
    return Icons.wb_sunny;
  }

  // ============================================================================
  // QUICK ACTION RECOMMENDATIONS
  // ============================================================================

  static List<Map<String, dynamic>> getQuickActions({
    required double temp,
    required double rain,
    required double humidity,
    required double wind,
  }) {
    final actions = <Map<String, dynamic>>[];

    // Irrigation
    if (rain < 2 && (temp > 30 || humidity < 50)) {
      actions.add({
        'icon': Icons.water_drop,
        'action': _tr('💧 Water crops today'),
        'reason': _tr('Low moisture, high evaporation'),
        'color': Colors.blue,
      });
    }

    // Fertilization
    if (rain > 0.5 && rain < 5 && temp >= 20 && temp <= 30) {
      actions.add({
        'icon': Icons.eco,
        'action': _tr('🌱 Apply fertilizers today'),
        'reason': _tr('Good soil moisture for absorption'),
        'color': Colors.green,
      });
    }

    // Harvest window
    if (rain == 0 && humidity < 70) {
      actions.add({
        'icon': Icons.agriculture,
        'action': _tr('🌾 Good harvest conditions'),
        'reason': _tr('Dry weather, proceed with harvesting'),
        'color': Colors.orange,
      });
    }

    return actions;
  }

  // ============================================================================
  // BEST TIME SLOTS FOR FARM ACTIVITIES
  // ============================================================================

  static List<Map<String, dynamic>> getBestTimeSlots() {
    final hour = DateTime.now().hour;
    final slots = <Map<String, dynamic>>[];

    // Morning Irrigation (6 AM - 9 AM)
    if (hour < 9) {
      slots.add({
        'activity': _tr('Irrigation'),
        'time': _tr('6:00 AM - 9:00 AM'),
        'reason': _tr('Cool morning, minimal evaporation'),
        'color': Colors.blue,
      });
    }

    // Morning Spraying (5 AM - 8 AM)
    if (hour < 8) {
      slots.add({
        'activity': _tr('Spraying'),
        'time': _tr('5:00 AM - 8:00 AM'),
        'reason': _tr('Low wind, optimal conditions'),
        'color': Colors.green,
      });
    }

    // Morning Fertilizing (7 AM - 10 AM)
    if (hour < 10) {
      slots.add({
        'activity': _tr('Fertilizing'),
        'time': _tr('7:00 AM - 10:00 AM'),
        'reason': _tr('Good soil moisture absorption'),
        'color': Colors.orange,
      });
    }

    // If all morning times have passed, suggest tomorrow
    if (slots.isEmpty) {
      slots.add({
        'activity': _tr('Plan for Tomorrow'),
        'time': _tr('Next Day'),
        'reason': _tr('All optimal time slots have passed for today'),
        'color': Colors.indigo,
      });
    }

    return slots;
  }

  // ============================================================================
  // WEEK STATISTICS FOR 7-DAY FORECAST
  // ============================================================================

  static double getTotalWeeklyRain(List<DailyWeather> days) {
    return days.take(7).fold(0.0, (sum, day) => sum + day.precipitationSumMm);
  }

  static int getAvgWeeklyTemp(List<DailyWeather> days) {
    if (days.isEmpty) return 0;
    final avgTemp =
        days.take(7).fold(0.0, (sum, day) => sum + day.maxTempC) /
        days.take(7).length;
    return avgTemp.round();
  }

  static int getRainyDaysCount(List<DailyWeather> days) {
    // Count days with significant rain (> 5mm is considered a rainy day to match "Heavy rainfall expected")
    return days.take(7).where((day) => day.precipitationSumMm > 5.0).length;
  }
}
