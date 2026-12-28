import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroai_pro/features/farmer/growth_dashboard/ai_growth_dashboard_screen.dart';

void main() {
  testWidgets('AI Growth Dashboard renders and offline actions work', (
    tester,
  ) async {
    // Increase viewport to avoid off-screen taps in scroll views
    TestWidgetsFlutterBinding.ensureInitialized();
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1.0;

    // Pump widget
    await tester.pumpWidget(const MaterialApp(home: AiGrowthDashboardScreen()));

    // Ensure key UI parts exist
    expect(find.text('AI growth summary'), findsOneWidget);
    expect(find.text('Series and forecast'), findsOneWidget);
    expect(find.text('Ask AI'), findsOneWidget);

    // Offline summarize
    await tester.enterText(
      find.byKey(const Key('gd_notes_field')),
      'Plants flowering; some pests; irrigation 25 mm',
    );
    await tester.ensureVisible(find.byKey(const Key('gd_summarize_btn')));
    await tester.tap(find.byKey(const Key('gd_summarize_btn')));
    await tester.pumpAndSettle();

    // Offline forecast
    await tester.enterText(
      find.byKey(const Key('gd_series_field')),
      '10, 12, 14, 15',
    );
    await tester.ensureVisible(find.byKey(const Key('gd_forecast_btn')));
    await tester.tap(find.byKey(const Key('gd_forecast_btn')));
    await tester.pumpAndSettle();

    // Expect some forecast chips to appear
    expect(find.textContaining('W+1:'), findsWidgets);

    // Reset viewport
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
