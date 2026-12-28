class SoilProperties {
  final double? ph;
  final double?
  organicCarbon; // g/kg or % depending on source; normalized to g/kg
  final double? nitrogen; // g/kg
  final double? clay; // %
  final double? silt; // %
  final double? sand; // %
  final double? cec; // cmol(+)/kg
  final double? bulkDensity; // g/cm3

  final String source; // provider name
  final String depth; // e.g., "0-30cm"

  SoilProperties({
    required this.source,
    required this.depth,
    this.ph,
    this.organicCarbon,
    this.nitrogen,
    this.clay,
    this.silt,
    this.sand,
    this.cec,
    this.bulkDensity,
  });
}
