import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/features/farmer/home/home_dashboard.dart';
import 'package:agroai_pro/l10n/app_localizations.dart';
import 'package:agroai_pro/services/weather/models.dart';

void main() {
  testWidgets('Weather details sheet shows 12-hour timeline and pills', (
    tester,
  ) async {
    final now = DateTime.now();
    // Build a synthetic hourly list with 24 hours
    final hours = List.generate(24, (i) {
      return HourlyWeather(
        time: now.add(Duration(hours: i)),
        temperatureC: 25.0 + i % 5,
        humidityPct: 60.0,
        windKmh: 5.0,
        precipitationMm: i == 5 ? 2.0 : 0.0,
      );
    });
    final bundle = WeatherBundle(hours, []);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: WeatherDetailsHost(bundle: bundle, place: 'Testville'),
      ),
    );
    // Allow a couple frames for layout (avoid pumpAndSettle which may time out)
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Expect the sheet to show the spraying description
    expect(
      find.text('Best time to spray crops based on weather conditions'),
      findsOneWidget,
    );

    // The hourly bar should contain at least 12 labels (Now + next hours)
    final texts = find.byType(Text);
    final labels = <String>[];
    for (final e in texts.evaluate()) {
      final w = e.widget as Text;
      if (w.data != null &&
          (w.data == 'Now' ||
              RegExp(r"^\d+(am|pm)").hasMatch(w.data!.replaceAll(' ', '')))) {
        labels.add(w.data!);
      }
    }
    expect(labels.length, greaterThanOrEqualTo(12));

    // Expect at least one status dot (container with circular decoration)
    final containers = find.byType(Container).evaluate().where((e) {
      final c = e.widget as Container;
      return c.decoration is BoxDecoration &&
          (c.decoration as BoxDecoration).shape == BoxShape.circle;
    }).toList();
    expect(containers.length, greaterThan(0));
  });
}
