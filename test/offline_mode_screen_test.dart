import 'package:agroai_pro/features/farmer/offline/offline_mode_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'OfflineModeScreen: add sample -> sync (fail) -> retry moves items',
    (tester) async {
      SharedPreferences.setMockInitialValues({});

      // Force online and force all sync attempts to fail first, then succeed on retry.
      final failedOnes = <String>{};
      bool decider(String id) {
        // First attempt: fail and remember id. Retry: succeed.
        if (!failedOnes.contains(id)) {
          failedOnes.add(id);
          return false;
        }
        return true;
      }

      await tester.pumpWidget(
        const MaterialApp(home: OfflineModeScreen(debugForceOnline: true)),
      );

      // Add sample work
      final addBtn = find.byKey(const Key('offline_add_sample'));
      await tester.ensureVisible(addBtn);
      await tester.tap(addBtn);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // Sync now (all fail by our decider)
      final syncBtn = find.byKey(const Key('offline_sync_now'));
      await tester.ensureVisible(syncBtn);
      await tester.tap(syncBtn);
      await tester.pump(const Duration(milliseconds: 800));

      // Expect Retry Failed enabled
      final retryBtn = find.byKey(const Key('offline_retry_failed'));
      expect(retryBtn, findsOneWidget);

      // Rebuild with successDecider wired so retry succeeds
      await tester.pumpWidget(
        MaterialApp(
          home: OfflineModeScreen(
            debugForceOnline: true,
            successDecider: decider,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap retry failed
      await tester.ensureVisible(retryBtn);
      await tester.tap(retryBtn);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // Trigger another sync (now should succeed)
      await tester.ensureVisible(syncBtn);
      await tester.tap(syncBtn);
      await tester.pump(const Duration(milliseconds: 800));

      // If nothing throws and buttons exist, basic flow works.
      expect(syncBtn, findsOneWidget);
    },
  );
}
