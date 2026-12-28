import 'soil_models.dart';
import 'soilgrids_service.dart';
import 'fertilizer_advisor.dart';

class SoilFacade {
  /// Default numeric soil properties for a point: SoilGrids (no key).
  static Future<SoilProperties> getProperties({
    required double lat,
    required double lon,
  }) {
    return SoilGridsClient.fetch(lat: lat, lon: lon);
  }

  /// Fertilizer advice based on soil properties.
  static FertilizerAdvice getFertilizerAdvice(SoilProperties props) {
    return FertilizerAdvisor.advise(props);
  }
}
