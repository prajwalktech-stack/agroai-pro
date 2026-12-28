import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/features/farmer/growth_dashboard/ai_growth_dashboard_screen.dart';

void main() {
  testWidgets('AI Growth Dashboard screen loads successfully', (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();

    await tester.pumpWidget(const MaterialApp(home: AiGrowthDashboardScreen()));
    await tester.pumpAndSettle();

    // Verify main screen loads with tabs
    expect(find.text('🌱 AI Growth Tracker'), findsOneWidget);
    expect(find.text('Capture'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Compare'), findsOneWidget);
  });

  // OLD TEST DEPRECATED:
  // The AI Growth Dashboard has been completely redesigned from text-based
  // forecasting to photo-based plant growth tracking with:
  // - Camera/gallery photo capture
  // - Gemini AI analysis of plant health
  // - Growth tracking over time
  // - Photo comparison and progress reports
  // - Predictions for future growth
  // - Care recommendations based on visual analysis
}
