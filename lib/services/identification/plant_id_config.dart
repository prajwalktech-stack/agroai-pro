/// Configuration for Plant.id API integration.
///
/// Provide your API key at build/run time using:
///   --dart-define=PLANT_ID_API_KEY=your_key
/// Optionally override the endpoint (defaults to the public Plant.id endpoint):
///   --dart-define=PLANT_ID_API_BASE_URL=https://api.plant.id/v3
class PlantIdConfig {
  static const String apiKey = String.fromEnvironment(
    'PLANT_ID_API_KEY',
    defaultValue: 'H1GGcVpvoc28UUuwxWMtpwbaRFaxbEVM3fD9tKZUFqabkrYFMK',
  );

  static const String baseUrl = String.fromEnvironment(
    'PLANT_ID_API_BASE_URL',
    defaultValue: 'https://api.plant.id/v3',
  );
}
