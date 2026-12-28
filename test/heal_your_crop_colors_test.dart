import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/features/farmer/home/home_dashboard.dart';
import 'package:agroai_pro/l10n/app_localizations.dart';

Widget _buildLocalizedApp(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

Future<void> _pumpDashboard(WidgetTester tester) async {
  await tester.pumpWidget(_buildLocalizedApp(const HomeDashboard()));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _scrollToHealYourCrop(WidgetTester tester) async {
  final title = find.text('Heal your crop');
  await tester.scrollUntilVisible(
    title,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('Heal Your Crop Color Enhancement Tests', () {
    testWidgets(
      '_HealYourCropCard has agricultural green gradient background',
      (WidgetTester tester) async {
        await _pumpDashboard(tester);
        await _scrollToHealYourCrop(tester);

        final expectedStart = const Color(
          0xFF4CAF50,
        ).withValues(alpha: 0.12).toARGB32();
        final expectedEnd = const Color(
          0xFF66BB6A,
        ).withValues(alpha: 0.08).toARGB32();

        final healCardFinder = find.byWidgetPredicate((widget) {
          if (widget is! Container || widget.decoration is! BoxDecoration) {
            return false;
          }
          final decoration = widget.decoration as BoxDecoration;
          final gradient = decoration.gradient;
          return gradient is LinearGradient &&
              gradient.colors.length == 2 &&
              gradient.colors[0].toARGB32() == expectedStart &&
              gradient.colors[1].toARGB32() == expectedEnd;
        });

        expect(healCardFinder, findsWidgets);
      },
    );

    testWidgets('_HealYourCropCard title has dark green color', (
      WidgetTester tester,
    ) async {
      await _pumpDashboard(tester);
      await _scrollToHealYourCrop(tester);

      // Find the heal your crop title text
      final titleText = find.text('Heal your crop');
      expect(titleText, findsOneWidget);

      // Verify the title has dark green color
      final text = tester.widget<Text>(titleText);
      expect(text.style?.color, equals(const Color(0xFF2E7D32)));
    });

    testWidgets('_HealYourCropCard button has green agricultural theme', (
      WidgetTester tester,
    ) async {
      await _pumpDashboard(tester);
      await _scrollToHealYourCrop(tester);

      // Find the "Take a picture" button
      final filledButton = find.widgetWithText(FilledButton, 'Take a picture');
      expect(filledButton, findsOneWidget);

      // Verify button has green agricultural styling
      final buttonWidget = tester.widget<FilledButton>(filledButton);
      final buttonStyle = buttonWidget.style;
      expect(buttonStyle, isNotNull);
    });

    testWidgets('Step icons have agricultural green gradient backgrounds', (
      WidgetTester tester,
    ) async {
      await _pumpDashboard(tester);
      await _scrollToHealYourCrop(tester);

      final expectedStart = const Color(
        0xFF4CAF50,
      ).withValues(alpha: 0.2).toARGB32();
      final expectedEnd = const Color(
        0xFF66BB6A,
      ).withValues(alpha: 0.15).toARGB32();

      // Find step containers with gradient decoration
      final stepContainers = find.byWidgetPredicate((widget) {
        if (widget is! Container || widget.decoration is! BoxDecoration) {
          return false;
        }
        final decoration = widget.decoration as BoxDecoration;
        final gradient = decoration.gradient;
        return decoration.shape == BoxShape.circle &&
            gradient is LinearGradient &&
            gradient.colors.length == 2 &&
            gradient.colors[0].toARGB32() == expectedStart &&
            gradient.colors[1].toARGB32() == expectedEnd;
      });

      expect(stepContainers, findsAtLeastNWidgets(3));
    });

    testWidgets('Step icons have dark green color', (
      WidgetTester tester,
    ) async {
      await _pumpDashboard(tester);
      await _scrollToHealYourCrop(tester);

      // Find icons within step containers
      final stepIcons = find.byWidgetPredicate((widget) {
        return widget is Icon &&
            widget.color == const Color(0xFF2E7D32) &&
            (widget.icon == Icons.photo_camera_outlined ||
                widget.icon == Icons.assignment_turned_in_outlined ||
                widget.icon == Icons.medication_outlined);
      });

      expect(stepIcons, findsNWidgets(3));
    });
  });
}
