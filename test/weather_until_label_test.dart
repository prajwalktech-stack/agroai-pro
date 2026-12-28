import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/services/weather/until_label.dart';

void main() {
  // Helper to create hourly entries with given status by controlling weather values
  _FakeItem itemAt(DateTime t, bool same) => _FakeItem(t, same);

  testWidgets('until label stays rest of the day when status unchanged today', (
    tester,
  ) async {
    final now = DateTime(2025, 10, 3, 14); // Oct 3, 2pm
    final items = List.generate(
      6,
      (i) => itemAt(now.add(Duration(hours: i)), true),
    );
    final label = buildUntilLabel<_FakeItem>(
      items: items,
      getTime: (e) => e.t,
      isSameAsCurrent: (e) => e.same,
      reference: now,
      restOfDay: 'Rest of the day',
      until: (t) => 'until $t',
      tomorrow: 'tomorrow',
      untilWithWeekday: (w, t) => 'until $w $t',
    );
    expect(label, 'Rest of the day');
  });

  testWidgets('until label shows tomorrow when change next day', (
    tester,
  ) async {
    final now = DateTime(2025, 10, 3, 22); // 10pm today
    final list = <_FakeItem>[
      itemAt(now, true),
      itemAt(now.add(const Duration(hours: 1)), true),
      itemAt(DateTime(2025, 10, 4, 8), false),
    ];
    final label = buildUntilLabel<_FakeItem>(
      items: list,
      getTime: (e) => e.t,
      isSameAsCurrent: (e) => e.same,
      reference: now,
      restOfDay: 'Rest of the day',
      until: (t) => 'until $t',
      tomorrow: 'tomorrow',
      untilWithWeekday: (w, t) => 'until $w $t',
    );
    expect(label, isNotNull);
    expect(label!.startsWith('tomorrow '), isTrue);
  });
}

class _FakeItem {
  final DateTime t;
  final bool same;
  _FakeItem(this.t, this.same);
}
