// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroai_pro/main.dart';
import 'package:agroai_pro/l10n/app_localizations.dart';

void main() {
  testWidgets('RootScaffold shows NavigationBar and tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RootScaffold(),
      ),
    );
    await tester.pumpAndSettle();

    // Expect bottom navigation bar to be present
    final navFinder = find.byType(NavigationBar);
    expect(navFinder, findsOneWidget);
    // Sanity check a couple of tab labels exist
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Assistant'), findsWidgets);
  });
}
