import 'package:agroai_pro/app/auth_flow.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('State dropdown contains only Indian states and excludes UTs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileSetupScreen()));

    final stateFinder = find.byKey(const ValueKey('state_'));
    expect(stateFinder, findsOneWidget);

    // Ensure visible in case it's below the fold
    await tester.scrollUntilVisible(
      stateFinder,
      300,
      scrollable: find.byType(Scrollable).first,
    );

    // Open the dropdown to expose the menu items in the overlay
    await tester.tap(stateFinder);
    await tester.pumpAndSettle();

    // Positive: contains a known state
    expect(find.text('Karnataka'), findsWidgets);
    // Negative: excludes UTs or outside list items
    expect(find.text('Delhi'), findsNothing);
    expect(find.text('Jammu and Kashmir'), findsNothing);
  });
}
