// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';

import '../../../services/crop/crop_health_facade.dart';
import '../../../services/crop/sentinel_models.dart';
import '../../../services/translation/translation_mixin.dart';

class CropHealthDetailScreen extends StatefulWidget {
  final double lat;
  final double lon;
  const CropHealthDetailScreen({
    super.key,
    required this.lat,
    required this.lon,
  });

  @override
  State<CropHealthDetailScreen> createState() => _CropHealthDetailScreenState();
}

class _CropHealthDetailScreenState extends State<CropHealthDetailScreen>
    with TranslationMixin {
  bool _loading = true;
  String? _error;
  List<SentinelVegPoint> _points = const [];
  // hoverIndex is handled inside charts component; no local state needed here.

  @override
  void initState() {
    super.initState();
    _preloadCropHealthTranslations();
    _load();
  }

  void _preloadCropHealthTranslations() {
    // Screen titles
    tr('Crop Health (NDVI/LAI/Chl)');
    tr('Crop Health');
    tr('Vegetation Health');
    tr('Plant Health');
    tr('Crop Monitor');
    tr('Health Analysis');

    // Error and status messages
    tr('Error');
    tr('Error:');
    tr('Failed to load');
    tr('Cannot load data');
    tr('Connection error');
    tr('No data');
    tr('No data available');
    tr('Data not found');
    tr('Loading crop health data...');
    tr('Loading data...');
    tr('Fetching health data...');
    tr('Processing...');
    tr('Please wait...');

    // Index names (abbreviations)
    tr('NDVI');
    tr('LAI (proxy)');
    tr('Chlorophyll idx (proxy)');
    tr('LAI');
    tr('Chl');

    // Index full names
    tr('Vegetation Index');
    tr('Normalized Difference Vegetation Index');
    tr('Leaf Area Index');
    tr('Leaf Coverage');
    tr('Chlorophyll Content');
    tr('Chlorophyll Index');
    tr('Plant Chlorophyll');

    // Data terms
    tr('proxy');
    tr('estimated');
    tr('calculated');
    tr('measured');
    tr('index');
    tr('value');

    // Chart elements
    tr('Date');
    tr('Value');
    tr('Trend');
    tr('Average');
    tr('Maximum');
    tr('Minimum');
    tr('Range');

    // Time periods
    tr('Last 180 days');
    tr('6 months');
    tr('Past data');
    tr('Historical');
    tr('Timeline');

    // Health indicators
    tr('Healthy');
    tr('Good');
    tr('Moderate');
    tr('Poor');
    tr('Critical');
    tr('Very Low');
    tr('Low');
    tr('Medium');
    tr('High');
    tr('Very High');

    // Descriptions
    tr('Vegetation density');
    tr('Leaf coverage area');
    tr('Chlorophyll concentration');
    tr('Plant vigor');
    tr('Crop vitality');

    // Actions
    tr('Refresh');
    tr('Reload');
    tr('Update');
    tr('View Details');
    tr('More Info');

    // Navigation
    tr('Back');
    tr('Close');
    tr('Home');

    // Additional info
    tr('Satellite data');
    tr('Sentinel data');
    tr('Remote sensing');
    tr('Based on satellite imagery');

    debugPrint('✅ Crop Health Detail Screen: All translations preloaded');
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final now = DateTime.now();
      final pts = await CropHealthFacade.ndviWithExtras(
        lat: widget.lat,
        lon: widget.lon,
        from: now.subtract(const Duration(days: 180)),
        to: now,
        includeLai: true,
        includeChlorophyll: true,
      );
      setState(() {
        _points = pts;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Crop Health (NDVI/LAI/Chl)'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('${tr('Error')}: $_error'))
          : _points.isEmpty
          ? Center(child: Text(tr('No data')))
          : Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ChartCard(
                    title: tr('NDVI'),
                    color: Colors.green,
                    points: _points,
                    selector: (p) => p.ndvi,
                  ),
                  const SizedBox(height: 12),
                  _ChartCard(
                    title: tr('LAI (proxy)'),
                    color: Colors.teal,
                    points: _points,
                    selector: (p) => p.lai ?? 0,
                  ),
                  const SizedBox(height: 12),
                  _ChartCard(
                    title: tr('Chlorophyll idx (proxy)'),
                    color: Colors.blue,
                    points: _points,
                    selector: (p) => p.chlorophyll ?? 0,
                  ),
                ],
              ),
            ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Color color;
  final List<SentinelVegPoint> points;
  final double Function(SentinelVegPoint) selector;
  const _ChartCard({
    required this.title,
    required this.color,
    required this.points,
    required this.selector,
  });

  // Placeholder tr() for StatelessWidget
  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final values = points.map(selector).toList();
    final labels = points.map((p) => p.date).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(
              height: 180,
              child: _LineChartWithAxes(
                values: values,
                dates: labels,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineChartWithAxes extends StatefulWidget {
  final List<double> values;
  final List<DateTime> dates;
  final Color color;
  const _LineChartWithAxes({
    required this.values,
    required this.dates,
    required this.color,
  });

  @override
  State<_LineChartWithAxes> createState() => _LineChartWithAxesState();
}

class _LineChartWithAxesState extends State<_LineChartWithAxes> {
  int? _hoverIndex;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanDown: (details) => _handleTouch(details.globalPosition),
      onPanUpdate: (details) => _handleTouch(details.globalPosition),
      onTapUp: (_) => setState(() => _hoverIndex = null),
      child: CustomPaint(
        painter: _LineChartPainter(
          values: widget.values,
          dates: widget.dates,
          color: widget.color,
          hoverIndex: _hoverIndex,
        ),
      ),
    );
  }

  void _handleTouch(Offset globalPosition) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(globalPosition);
    final w = box.size.width;
    final n = widget.values.length;
    if (n <= 1) return;
    final idx = (local.dx / (w / (n - 1))).clamp(0, n - 1).round();
    setState(() => _hoverIndex = idx);
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final List<DateTime> dates;
  final Color color;
  final int? hoverIndex;
  _LineChartPainter({
    required this.values,
    required this.dates,
    required this.color,
    this.hoverIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final padding = 28.0;
    final chartRect = Rect.fromLTWH(
      padding,
      8,
      size.width - padding - 8,
      size.height - padding - 16,
    );

    // Axes
    final axisPaint = Paint()
      ..color = const Color(0xFFBBBBBB)
      ..strokeWidth = 1;
    // Y axis
    canvas.drawLine(chartRect.bottomLeft, chartRect.topLeft, axisPaint);
    // X axis
    canvas.drawLine(chartRect.bottomLeft, chartRect.bottomRight, axisPaint);

    if (values.isEmpty) return;
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final range = (maxV - minV).abs() < 1e-6 ? 1.0 : (maxV - minV);

    // Line
    final path = Path();
    for (int i = 0; i < values.length; i++) {
      final x =
          chartRect.left +
          chartRect.width * (i / (values.length - 1).clamp(1, double.infinity));
      final norm = (values[i] - minV) / range;
      final y = chartRect.bottom - chartRect.height * norm;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..isAntiAlias = true;
    canvas.drawPath(path, linePaint);

    // Hover marker + tooltip
    if (hoverIndex != null && hoverIndex! >= 0 && hoverIndex! < values.length) {
      final i = hoverIndex!;
      final x =
          chartRect.left +
          chartRect.width * (i / (values.length - 1).clamp(1, double.infinity));
      final norm = (values[i] - minV) / range;
      final y = chartRect.bottom - chartRect.height * norm;
      final markerPaint = Paint()..color = color;
      canvas.drawCircle(Offset(x, y), 3, markerPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text:
              '${values[i].toStringAsFixed(2)}\n${dates[i].month}/${dates[i].day}',
          style: const TextStyle(color: Colors.black, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final tipW = textPainter.width + 10;
      final tipH = textPainter.height + 8;
      final tipRect = Rect.fromLTWH(
        (x + 8 + tipW > size.width) ? x - tipW - 8 : x + 8,
        (y - tipH - 8 < 0) ? y + 8 : y - tipH - 8,
        tipW,
        tipH,
      );
      final tipPaint = Paint()..color = const Color(0xFFFFFFFF);
      canvas.drawRRect(
        RRect.fromRectAndRadius(tipRect, const Radius.circular(6)),
        tipPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(tipRect, const Radius.circular(6)),
        Paint()
          ..color = const Color(0xFFDDDDDD)
          ..style = PaintingStyle.stroke,
      );
      textPainter.paint(canvas, Offset(tipRect.left + 5, tipRect.top + 4));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
