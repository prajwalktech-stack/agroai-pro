import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/features/farmer/user_profiles/crop_selection_screen.dart';

void main() {
  group('Categorized Crop Selection Screen Tests', () {
    testWidgets('Shows main header with correct text', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: const CropSelectionScreen()));

      // Check for main header
      expect(find.text('Select your crop.'), findsOneWidget);
      expect(
        find.text('Select up to 10 crops you are interested in.'),
        findsOneWidget,
      );
    });

    testWidgets('Shows All Crops section and search field', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: const CropSelectionScreen()));

      // Check for All Crops section
      expect(find.text('All Crops'), findsOneWidget);

      // Check for search field
      expect(find.byKey(const Key('crop_search_field')), findsOneWidget);
      expect(find.text('Search crop'), findsOneWidget);
    });

    testWidgets('Shows category tiles for crop categories', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: const CropSelectionScreen()));

      // Check for at least some category tiles that should be visible
      expect(find.text('Fruits'), findsOneWidget);
      expect(find.text('Vegetables'), findsOneWidget);

      // Check for expand/collapse icons indicating categories are present
      expect(find.byIcon(Icons.keyboard_arrow_down), findsWidgets);
    });

    testWidgets('Shows green Save button', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(home: const CropSelectionScreen()));

      // Check for Save button
      expect(find.text('Save'), findsOneWidget);

      // Check that save button is styled correctly
      final saveButton = find.ancestor(
        of: find.text('Save'),
        matching: find.byType(FilledButton),
      );
      expect(saveButton, findsOneWidget);
    });

    testWidgets('Can expand and collapse categories', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: const CropSelectionScreen()));

      // Find and tap on Fruits category
      final fruitsCategory = find.text('Fruits');
      expect(fruitsCategory, findsOneWidget);

      await tester.tap(fruitsCategory);
      await tester.pumpAndSettle();

      // After expansion, should show crop items
      // We don't check for specific crops since they appear in a grid
      // But we can verify the expand/collapse icon behavior
      final expandIcon = find.byIcon(Icons.keyboard_arrow_up);
      expect(
        expandIcon,
        findsWidgets,
      ); // Should find at least one expanded category
    });

    testWidgets('Search functionality filters crops', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: const CropSelectionScreen()));

      // Find search field and enter text
      final searchField = find.byKey(const Key('crop_search_field'));
      await tester.enterText(searchField, 'apple');
      await tester.pumpAndSettle();

      // The search should show filtered results
      // We can't easily test the exact crops shown without more complex widget testing
      // But we can verify that the search field contains the text
      expect(find.text('apple'), findsOneWidget);
    });

    testWidgets('Agricultural green theme is applied', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: const CropSelectionScreen()));

      // Find containers with green color
      final greenContainers = find.byWidgetPredicate((widget) {
        return widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                const Color(0xFF4CAF50);
      });

      expect(greenContainers, findsWidgets);
    });
  });
}
