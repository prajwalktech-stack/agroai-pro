import 'package:agroai_pro/app/auth_flow.dart';
import 'package:agroai_pro/features/farmer/user_profiles/user_profiles_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(home: child);

void main() {
  group('ProfileSetupScreen', () {
    testWidgets('state dropdown validates required when not selected', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const ProfileSetupScreen()));
      // Try submit without selecting -> should show Required error
      await tester.scrollUntilVisible(
        find.byKey(const Key('setup_finish_btn')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('setup_finish_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsWidgets);
    });

    testWidgets('PIN is required and must be 6 digits', (tester) async {
      await tester.pumpWidget(_wrap(const ProfileSetupScreen()));

      // Enter invalid PIN
      await tester.enterText(find.byKey(const Key('setup_pin_field')), '123');
      await tester.pump();

      // Try to submit
      await tester.scrollUntilVisible(
        find.byKey(const Key('setup_finish_btn')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('setup_finish_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid 6-digit PIN code'), findsWidgets);
    });
  });

  group('EditProfileScreen', () {
    testWidgets('detect again button exists', (tester) async {
      await tester.pumpWidget(_wrap(const UserProfilesScreen()));
      // Open edit profile screen via key
      await tester.tap(find.byKey(const Key('edit_profile_btn')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('detect_again_btn')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('detect_again_btn')), findsOneWidget);
    });

    testWidgets('PIN required and format validated', (tester) async {
      await tester.pumpWidget(_wrap(const UserProfilesScreen()));
      await tester.tap(find.byKey(const Key('edit_profile_btn')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.widgetWithText(TextFormField, 'Pin code'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Pin code'),
        '12',
      );
      await tester.pump();
      await tester.tap(find.byIcon(Icons.check));
      await tester.pump();
      expect(find.text('Enter a valid 6-digit PIN code'), findsWidgets);
    });
  });
}
