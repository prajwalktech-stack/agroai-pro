import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/features/farmer/pest_forecasting/pest_forecasting_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Pest forecasting screen loads with new AI interface', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PestForecastingScreen()));
    await tester.pumpAndSettle();

    // Verify new UI elements are present
    expect(find.text('Smart Pest Management'), findsOneWidget);
    expect(find.text('AI Detection'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);

    // Verify AI Detection tab content
    expect(find.text('AI-Powered Pest Detection'), findsOneWidget);
    expect(find.text('Take Photo'), findsOneWidget);
  });

  // OLD TEST DEPRECATED:
  // The pest forecasting screen has been redesigned from threshold-based
  // risk forecasting to AI-powered pest detection. Old functionality
  // (alert banners, weather series input, save/restore forecasts) has been
  // replaced with:
  // - Camera-based pest detection
  // - AI image analysis
  // - Treatment recommendations
  // - Prevention calendar
  // - Organic control methods
}
