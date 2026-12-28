import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/features/farmer/pest_forecasting/pest_forecasting_screen.dart';

void main() {
  testWidgets('Pest forecasting screen renders with new AI-based UI', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PestForecastingScreen()));
    await tester.pumpAndSettle();

    // Check that the new tabs are rendered
    expect(find.text('Smart Pest Management'), findsOneWidget);
    expect(find.text('AI Detection'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Treatment'), findsOneWidget);
    expect(find.text('Prevention'), findsOneWidget);
    expect(find.text('Organic'), findsOneWidget);

    // Verify AI Detection tab is visible by default
    expect(find.text('AI-Powered Pest Detection'), findsOneWidget);
    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
  });

  // OLD TESTS DEPRECATED - The pest forecasting screen has been completely
  // redesigned from mathematical risk forecasting to AI-powered detection.
  // Old test functionality (weather input, risk calculations, charts) has been
  // replaced with:
  // - AI image-based pest detection
  // - Real-time pest identification via camera
  // - Treatment guide with chemical & organic options
  // - Seasonal prevention calendar
  // - Organic pest control methods
}
