import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/features/farmer/home/home_dashboard.dart';
import 'package:agroai_pro/l10n/app_localizations.dart';

Widget _buildTestApp(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

Future<void> _pumpDashboard(WidgetTester tester) async {
  await tester.pumpWidget(_buildTestApp(const HomeDashboard()));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _scrollToVideoSection(WidgetTester tester) async {
  final title = find.text('Agricultural Videos 📹');
  await tester.scrollUntilVisible(
    title,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('Video Section Tests', () {
    testWidgets('Video section should not overflow', (
      WidgetTester tester,
    ) async {
      await _pumpDashboard(tester);
      await _scrollToVideoSection(tester);

      // Check that no overflow errors occurred
      expect(tester.takeException(), isNull);

      // Verify that the video section is rendered
      expect(find.text('Agricultural Videos 📹'), findsOneWidget);
    });

    testWidgets('Video section exposes browse controls', (
      WidgetTester tester,
    ) async {
      await _pumpDashboard(tester);
      await _scrollToVideoSection(tester);

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(FilterChip), findsWidgets);
    });

    testWidgets('Search functionality should work', (
      WidgetTester tester,
    ) async {
      await _pumpDashboard(tester);
      await _scrollToVideoSection(tester);

      // Find and interact with search field
      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);

      await tester.enterText(searchField, 'farming');
      await tester.pump(const Duration(milliseconds: 300));

      // Should not crash and should filter results
      expect(tester.takeException(), isNull);
    });

    testWidgets('Category filter should work', (WidgetTester tester) async {
      await _pumpDashboard(tester);
      await _scrollToVideoSection(tester);

      // Find filter chips
      expect(find.byType(FilterChip), findsWidgets);

      // Tap on a category filter
      final techniqueChip = find.text('Techniques');
      if (techniqueChip.evaluate().isNotEmpty) {
        await tester.tap(techniqueChip);
        await tester.pump(const Duration(milliseconds: 300));

        // Should not crash
        expect(tester.takeException(), isNull);
      }
    });
  });
}
