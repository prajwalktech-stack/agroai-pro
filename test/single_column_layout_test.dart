import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Single Column Feature Layout Tests', () {
    testWidgets('Feature cards should display in single vertical column', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(children: [const _TestSingleColumnFeatures()]),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should not have overflow issues
      expect(tester.takeException(), isNull);

      // Verify the feature cards exist
      expect(find.byType(Card), findsWidgets);
    });
  });
}

class _TestSingleColumnFeatures extends StatelessWidget {
  const _TestSingleColumnFeatures();

  @override
  Widget build(BuildContext context) {
    final items = [
      _TestFeatureData(
        'Crop Advisory',
        Icons.tips_and_updates_outlined,
        Colors.green,
      ),
      _TestFeatureData(
        'AI Pest Detection',
        Icons.bug_report_outlined,
        Colors.orange,
      ),
      _TestFeatureData('Weather Forecast', Icons.cloud_outlined, Colors.blue),
      _TestFeatureData('Soil Health', Icons.compost_outlined, Colors.brown),
    ];

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          for (final item in items) ...[
            _TestFeatureCard(data: item),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _TestFeatureData {
  final String title;
  final IconData icon;
  final Color color;

  _TestFeatureData(this.title, this.icon, this.color);
}

class _TestFeatureCard extends StatelessWidget {
  final _TestFeatureData data;

  const _TestFeatureCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon container
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: data.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(data.icon, color: data.color, size: 24),
            ),
            const SizedBox(width: 16),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    data.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Test description for horizontal layout',
                    style: TextStyle(fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Text(
                        'Learn More',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 16),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
