class SentinelVegPoint {
  final DateTime date;
  final double ndvi;
  final double? lai;
  final double? chlorophyll;

  const SentinelVegPoint({
    required this.date,
    required this.ndvi,
    this.lai,
    this.chlorophyll,
  });
}
