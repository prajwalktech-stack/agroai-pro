import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agroai_pro/services/notification_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NotificationHelper persistence', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
    });

    test('index add/remove/load', () async {
      final key = 'test::rem';
      await NotificationHelper.persistIndexAdd(key);
      var keys = await NotificationHelper.loadIndexKeys();
      expect(keys, contains(key));
      await NotificationHelper.persistIndexRemove(key);
      keys = await NotificationHelper.loadIndexKeys();
      expect(keys, isNot(contains(key)));
    });

    test('persist/load scheduled ids', () async {
      final key = 'ids::x';
      await NotificationHelper.persistScheduledIds(key, [101, 202, 303]);
      final loaded = await NotificationHelper.loadScheduledIds(key);
      expect(loaded, equals([101, 202, 303]));
      await NotificationHelper.persistScheduledIds(key, <int>[]);
      final loaded2 = await NotificationHelper.loadScheduledIds(key);
      expect(loaded2, isEmpty);
    });

    test('persist/load plan and metadata', () async {
      final planKey = 'plan::x';
      final plan = [
        {'id': 1, 'when': DateTime.now().toIso8601String(), 'human': 'a'},
        {'id': 2, 'when': DateTime.now().toIso8601String(), 'human': 'b'},
      ];
      await NotificationHelper.persistPlan(planKey, plan);
      final loaded = await NotificationHelper.loadPlan(planKey);
      expect(loaded?.length, equals(2));
      expect(loaded?[0]['id'], equals(1));
      await NotificationHelper.removePlan(planKey);
      final loaded2 = await NotificationHelper.loadPlan(planKey);
      expect(loaded2, isNull);
    });
  });
}
