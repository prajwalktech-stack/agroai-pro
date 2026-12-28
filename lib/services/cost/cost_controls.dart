class CostControls {
  // Master switches
  static const bool cloudStorageEnabled = bool.fromEnvironment(
    'CLOUD_STORAGE_ENABLED',
    defaultValue: false,
  );

  static const bool firebaseRealtimeStreamsEnabled = bool.fromEnvironment(
    'FIREBASE_REALTIME_STREAMS_ENABLED',
    defaultValue: true,
  );

  // Daily free-tier quotas (per device/profile)
  static const int dailyGeminiRequests = int.fromEnvironment(
    'DAILY_GEMINI_REQUESTS',
    defaultValue: 40,
  );
  static const int dailyTranslateRequests = int.fromEnvironment(
    'DAILY_TRANSLATE_REQUESTS',
    defaultValue: 300,
  );
  static const int dailyWeatherRequests = int.fromEnvironment(
    'DAILY_WEATHER_REQUESTS',
    defaultValue: 60,
  );
  static const int dailyMapsRequests = int.fromEnvironment(
    'DAILY_MAPS_REQUESTS',
    defaultValue: 80,
  );
  static const int dailyYouTubeRequests = int.fromEnvironment(
    'DAILY_YOUTUBE_REQUESTS',
    defaultValue: 40,
  );

  // Cache TTL values
  static const int translateCacheHours = int.fromEnvironment(
    'TRANSLATE_CACHE_HOURS',
    defaultValue: 168,
  );
  static const int weatherCacheMinutes = int.fromEnvironment(
    'WEATHER_CACHE_MINUTES',
    defaultValue: 30,
  );
  static const int mapsCacheMinutes = int.fromEnvironment(
    'MAPS_CACHE_MINUTES',
    defaultValue: 15,
  );
  static const int youtubeCacheMinutes = int.fromEnvironment(
    'YOUTUBE_CACHE_MINUTES',
    defaultValue: 180,
  );
}
