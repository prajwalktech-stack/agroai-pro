/// Centralized runtime configuration for secrets/keys loaded via --dart-define
class AppConfig {
  // Google Maps API Key (used on Android and optional for other platforms)
  static const googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: '',
  );

  // Google Generative AI API Key
  static const genAiApiKey = String.fromEnvironment(
    'GENAI_API_KEY',
    defaultValue: '',
  );

  // YouTube Data API Key
  static const youtubeApiKey = String.fromEnvironment(
    'YOUTUBE_API_KEY',
    defaultValue: '',
  );

  static bool get hasMapsKey => googleMapsApiKey.isNotEmpty;
  static bool get hasGenAiKey => genAiApiKey.isNotEmpty;
  static bool get hasYouTubeKey => youtubeApiKey.isNotEmpty;

  // Weather provider selection: 'open_meteo' (default), 'openweather', 'weatherapi'
  static const weatherProvider = String.fromEnvironment(
    'WEATHER_PROVIDER',
    defaultValue:
        'weatherapi', // Changed to weatherapi for better agricultural data
  );

  // OpenWeatherMap API Key
  static const openWeatherApiKey = String.fromEnvironment(
    'OPENWEATHER_API_KEY',
    defaultValue: '',
  );

  // WeatherAPI.com API Key
  static const weatherApiComKey = String.fromEnvironment(
    'WEATHERAPI_API_KEY',
    defaultValue: '',
  );

  // AgroMonitoring (NASA/NDVI) API Key
  static const agroMonitoringApiKey = String.fromEnvironment(
    'AGROMONITORING_API_KEY',
    defaultValue: '',
  );

  // OpenLandMap API (no key required for standard XYZ/WMTS; for API endpoints, token if provided)
  static const openLandMapToken = String.fromEnvironment(
    'OPENLANDMAP_TOKEN',
    defaultValue: '',
  );

  // Sentinel Hub (OAuth client id/secret or API key). We'll use an API token if provided.
  static const sentinelHubToken = String.fromEnvironment(
    'SENTINEL_HUB_TOKEN',
    defaultValue: '',
  );

  // FAO Soil (if a token is required; optional placeholder)
  static const faoSoilToken = String.fromEnvironment(
    'FAO_SOIL_TOKEN',
    defaultValue: '',
  );

  // Spoonacular Recipe API Key
  static const spoonacularApiKey = String.fromEnvironment(
    'SPOONACULAR_API_KEY',
    defaultValue: '',
  );

  // ————————————————————————————————
  // Market & Price APIs
  // ————————————————————————————————
  // data.gov.in API key (required for Agmarknet market prices)
  static const dataGovInApiKey = String.fromEnvironment(
    'DATA_GOV_IN_API_KEY',
    defaultValue: '',
  );

  // Agmarknet dataset resource ID (defaults to the public "Agmarknet - All India wholesale prices" dataset)
  // See: https://data.gov.in/resources and search for Agmarknet daily prices
  static const agmarknetResourceId = String.fromEnvironment(
    'AGMARKNET_RESOURCE_ID',
    // Default known public resource id commonly used for AGMARKNET daily prices
    defaultValue: '9ef84268-d588-465a-a308-a864a43d0070',
  );

  // FAO FPMA base API endpoint for international prices
  static const faoFpmaBaseUrl = String.fromEnvironment(
    'FAO_FPMA_BASE_URL',
    defaultValue: 'https://fpma.fao.org/api/1/en',
  );

  // FX: USD to INR conversion rate used for simple currency conversion in market views
  static const fxUsdInrRate = String.fromEnvironment(
    'FX_USD_INR',
    defaultValue: '83.0',
  );

  // ————————————————————————————————
  // Geolocation & Mapping
  // ————————————————————————————————
  // Map provider selection: 'google' (default) or 'osm'
  static const mapProvider = String.fromEnvironment(
    'MAP_PROVIDER',
    defaultValue: 'google',
  );

  // OpenStreetMap tile URL template
  static const osmTileUrl = String.fromEnvironment(
    'OSM_TILE_URL',
    defaultValue: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  // Overpass API endpoint for querying OpenStreetMap POIs
  static const overpassApiUrl = String.fromEnvironment(
    'OVERPASS_API_URL',
    defaultValue: 'https://overpass-api.de/api/interpreter',
  );

  // OSRM base URL for routing on OSM
  static const osrmBaseUrl = String.fromEnvironment(
    'OSRM_BASE_URL',
    defaultValue: 'https://router.project-osrm.org',
  );

  // Data source: 'osm' or 'osm_plus_curated'
  static const mapDataSource = String.fromEnvironment(
    'MAP_DATA_SOURCE',
    defaultValue: 'osm_plus_curated',
  );

  // ————————————————————————————————
  // Google Cloud Translation API
  // ————————————————————————————————
  /// Google Cloud Translation API Key
  /// Get your key from: https://console.cloud.google.com/apis/credentials
  /// Enable Cloud Translation API in your Google Cloud Console
  static const googleTranslateApiKey = String.fromEnvironment(
    'GOOGLE_TRANSLATE_API_KEY',
    defaultValue: '',
  );

  static bool get hasGoogleTranslateKey => googleTranslateApiKey.isNotEmpty;
}
