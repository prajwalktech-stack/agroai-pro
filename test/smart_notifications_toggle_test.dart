import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agroai_pro/features/farmer/notifications/smart_notifications_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SmartNotificationsScreen Toggle Tests', () {
    setUp(() async {
      // Clear any existing preferences
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('Subscription toggles update immediately', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: SmartNotificationsScreen()),
      );

      // Wait for initialization
      await tester.pumpAndSettle();

      // Find the Crop Health Alerts switch using key within the subscriptions section
      final subscriptionsSection = find.byKey(
        const ValueKey('subscriptions_section'),
      );
      expect(subscriptionsSection, findsOneWidget);
      final cropHealthSwitch = find.descendant(
        of: subscriptionsSection,
        matching: find.byKey(const ValueKey('sub_crop_health')),
      );

      expect(cropHealthSwitch, findsOneWidget);

      // Read the widget and call its onChanged directly to avoid hit-test issues
      final cropHealthSwitchWidgetInitial = tester.widget<Switch>(
        cropHealthSwitch,
      );
      expect(cropHealthSwitchWidgetInitial.value, isTrue);
      cropHealthSwitchWidgetInitial.onChanged?.call(false);
      await tester.pumpAndSettle();

      // Verify the switch is now off
      final cropHealthSwitchWidgetAfter = tester.widget<Switch>(
        find.byKey(const ValueKey('sub_crop_health')),
      );
      expect(cropHealthSwitchWidgetAfter.value, false);
    });

    testWidgets('Channel toggles update immediately', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: SmartNotificationsScreen()),
      );

      // Wait for initialization
      await tester.pumpAndSettle();

      // Find Push Notifications switch (should start as true) using key within the channels section
      final channelsSection = find.byKey(const ValueKey('channels_section'));
      expect(channelsSection, findsOneWidget);
      final pushSwitch = find.descendant(
        of: channelsSection,
        matching: find.byKey(const ValueKey('channel_push')),
      );

      expect(pushSwitch, findsOneWidget);

      // Call onChanged directly to avoid hit-test/offscreen issues
      final pushSwitchWidgetInitial = tester.widget<Switch>(pushSwitch);
      expect(pushSwitchWidgetInitial.value, isTrue);
      pushSwitchWidgetInitial.onChanged?.call(false);
      await tester.pumpAndSettle();

      // Verify it's now off
      final pushSwitchWidgetAfter = tester.widget<Switch>(
        find.byKey(const ValueKey('channel_push')),
      );
      expect(pushSwitchWidgetAfter.value, false);
    });
  });
}
