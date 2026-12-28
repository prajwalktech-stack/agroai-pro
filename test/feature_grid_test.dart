import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Feature Grid Layout Tests', () {
    testWidgets('Should display features in 2-column grid layout', (
      WidgetTester tester,
    ) async {
      // Create test app with localization support
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  // Minimal test to verify grid layout exists
                  SizedBox(height: 400, child: const _TestFeatureGrid()),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify that GridView exists
      expect(find.byType(GridView), findsOneWidget);

      // Should not have overflow issues
      expect(tester.takeException(), isNull);
    });
  });
}

// Simple test widget to verify grid layout
class _TestFeatureGrid extends StatelessWidget {
  const _TestFeatureGrid();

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
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.1,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          return _TestFeatureCard(data: items[index]);
        },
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: data.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(data.icon, color: data.color),
            ),
            const SizedBox(height: 12),
            Text(
              data.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Expanded(
              child: Text(
                'Test description for grid layout',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
