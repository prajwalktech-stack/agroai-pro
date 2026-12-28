import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:agroai_pro/features/farmer/ai_disease/data/detection_service.dart';
import 'package:agroai_pro/features/farmer/ai_disease/data/detection_result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Avoid MissingPluginException by setting mock prefs
  SharedPreferences.setMockInitialValues({});
  test('DetectionService returns fallback detection result', () async {
    final svc = DetectionService();
    // Use a dummy path - will trigger fallback since TFLite not available in tests
    final res = await svc.analyze('dummy.jpg');
    expect(res.id.isNotEmpty, true);
    expect(res.title.isNotEmpty, true);
    expect(res.confidence, greaterThanOrEqualTo(0));
    expect(
      {
        DetectionStatus.detected,
        DetectionStatus.underTreatment,
        DetectionStatus.treated,
      }.contains(res.status),
      true,
    );
  });
}
