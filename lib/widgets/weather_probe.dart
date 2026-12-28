import 'package:flutter/material.dart';

import '../services/weather/weather_facade.dart';
import '../services/weather/models.dart';

class WeatherProbe extends StatefulWidget {
  final double lat;
  final double lon;
  const WeatherProbe({super.key, required this.lat, required this.lon});

  @override
  State<WeatherProbe> createState() => _WeatherProbeState();
}

class _WeatherProbeState extends State<WeatherProbe> {
  Future<WeatherBundle>? _future;

  @override
  void initState() {
    super.initState();
    _future = WeatherFacade.fetch(lat: widget.lat, lon: widget.lon);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WeatherBundle>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Text(
            'Error: ${snap.error}',
            style: const TextStyle(color: Colors.red),
          );
        }
        final data = snap.data!;
        final first = data.hourly.isNotEmpty ? data.hourly.first : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hourly: ${data.hourly.length}, Daily: ${data.daily.length}'),
            if (first != null)
              Text(
                'Now ~ ${first.temperatureC.toStringAsFixed(1)}°C, rain ${first.precipitationMm.toStringAsFixed(1)}mm',
              ),
          ],
        );
      },
    );
  }
}
