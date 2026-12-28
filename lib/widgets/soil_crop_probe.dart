import 'package:flutter/material.dart';

import 'package:geolocator/geolocator.dart';

import '../services/soil/soil_facade.dart';
import '../services/crop/crop_health_facade.dart';
import '../services/crop/sentinel_models.dart';
import '../services/farm/farm_location_service.dart';

class SoilCropProbe extends StatefulWidget {
  final double lat;
  final double lon;
  final bool includeLai;
  final bool includeChlorophyll;
  const SoilCropProbe({
    super.key,
    required this.lat,
    required this.lon,
    this.includeLai = false,
    this.includeChlorophyll = false,
  });

  /// Convenience: construct using current device location.
  static Future<SoilCropProbe> forCurrentLocation({
    bool includeLai = false,
    bool includeChlorophyll = false,
  }) async {
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      throw StateError('Location permission denied');
    }
    final pos = await Geolocator.getCurrentPosition();
    return SoilCropProbe(
      lat: pos.latitude,
      lon: pos.longitude,
      includeLai: includeLai,
      includeChlorophyll: includeChlorophyll,
    );
  }

  @override
  State<SoilCropProbe> createState() => _SoilCropProbeState();
}

class _SoilCropProbeState extends State<SoilCropProbe> {
  String _status = 'Loading...';
  List<SentinelVegPoint> _veg = const [];
  bool _useFarm = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final soil = await SoilFacade.getProperties(
        lat: widget.lat,
        lon: widget.lon,
      );
      final advice = SoilFacade.getFertilizerAdvice(soil);

      final now = DateTime.now();
      final ndvi = await CropHealthFacade.ndviWithExtras(
        lat: widget.lat,
        lon: widget.lon,
        from: now.subtract(const Duration(days: 60)),
        to: now,
        includeLai: widget.includeLai,
        includeChlorophyll: widget.includeChlorophyll,
      );

      setState(() {
        _veg = ndvi;
        _status =
            'Provider: SoilGrids • Sentinel Hub (NDVI${widget.includeLai || widget.includeChlorophyll ? (widget.includeLai && widget.includeChlorophyll
                      ? ", LAI, Chlorophyll"
                      : widget.includeLai
                      ? ", LAI"
                      : ", Chlorophyll") : ''})\n'
            'Soil pH: ${soil.ph?.toStringAsFixed(1) ?? '-'}; N: ${soil.nitrogen?.toStringAsFixed(1) ?? '-'} g/kg\n'
            'Advice: ${advice.summary}\n'
            'NDVI points: ${ndvi.length}';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    double? lastNdvi = _veg.isNotEmpty ? _veg.last.ndvi : null;
    double? lastLai = widget.includeLai && _veg.isNotEmpty
        ? _veg.last.lai
        : null;
    double? lastChl = widget.includeChlorophyll && _veg.isNotEmpty
        ? _veg.last.chlorophyll
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Soil & Crop Live Insights',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                FutureBuilder<FarmLocation?>(
                  future: FarmLocationService.getFarmLocation(),
                  builder: (context, snap) {
                    final hasFarm = snap.data != null;
                    return Row(
                      children: [
                        const Text('Device'),
                        Switch(
                          value: _useFarm && hasFarm,
                          onChanged: hasFarm
                              ? (v) async {
                                  setState(() => _useFarm = v);
                                  final loc = v ? snap.data! : null;
                                  final lat = loc?.lat ?? widget.lat;
                                  final lon = loc?.lon ?? widget.lon;
                                  // reload with new coordinates
                                  _status = 'Loading...';
                                  _veg = const [];
                                  await _reloadAt(lat, lon);
                                }
                              : null,
                        ),
                        const Text('Farm'),
                      ],
                    );
                  },
                ),
              ],
            ),
            Text(_status),
            if (lastNdvi != null) ...[
              const SizedBox(height: 8),
              Text('Latest NDVI: ${lastNdvi.toStringAsFixed(2)}'),
              SizedBox(
                height: 36,
                child: _Sparkline(
                  values: _veg.map((e) => e.ndvi).toList(),
                  color: Colors.green,
                ),
              ),
            ],
            if (lastLai != null) ...[
              const SizedBox(height: 8),
              Text('Latest LAI: ${lastLai.toStringAsFixed(2)}'),
              SizedBox(
                height: 36,
                child: _Sparkline(
                  values: _veg.map((e) => e.lai ?? 0).toList(),
                  color: Colors.teal,
                ),
              ),
            ],
            if (lastChl != null) ...[
              const SizedBox(height: 8),
              Text('Latest Chlorophyll idx: ${lastChl.toStringAsFixed(2)}'),
              SizedBox(
                height: 36,
                child: _Sparkline(
                  values: _veg.map((e) => e.chlorophyll ?? 0).toList(),
                  color: Colors.blue,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _reloadAt(double lat, double lon) async {
    try {
      final soil = await SoilFacade.getProperties(lat: lat, lon: lon);
      final advice = SoilFacade.getFertilizerAdvice(soil);
      final now = DateTime.now();
      final ndvi = await CropHealthFacade.ndviWithExtras(
        lat: lat,
        lon: lon,
        from: now.subtract(const Duration(days: 60)),
        to: now,
        includeLai: widget.includeLai,
        includeChlorophyll: widget.includeChlorophyll,
      );
      setState(() {
        _veg = ndvi;
        _status =
            'Provider: SoilGrids • Sentinel Hub (NDVI${widget.includeLai || widget.includeChlorophyll ? (widget.includeLai && widget.includeChlorophyll
                      ? ", LAI, Chlorophyll"
                      : widget.includeLai
                      ? ", LAI"
                      : ", Chlorophyll") : ''})\n'
            'Soil pH: ${soil.ph?.toStringAsFixed(1) ?? '-'}; N: ${soil.nitrogen?.toStringAsFixed(1) ?? '-'} g/kg\n'
            'Advice: ${advice.summary}\n'
            'NDVI points: ${ndvi.length}';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }
}

class _Sparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  const _Sparkline({required this.values, required this.color});
  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    return CustomPaint(
      painter: _SparklinePainter(values: values, color: color),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  _SparklinePainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final path = Path();
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final range = (maxV - minV).abs() < 1e-6 ? 1.0 : (maxV - minV);
    for (int i = 0; i < values.length; i++) {
      final x =
          size.width * (i / (values.length - 1).clamp(1, double.infinity));
      final norm = (values[i] - minV) / range;
      final y = size.height * (1 - norm);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
