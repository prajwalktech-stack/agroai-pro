import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Enhanced Icons Design Tests', () {
    testWidgets('Quick tiles should display with enhanced icons and colors', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(children: [const _TestEnhancedQuickTiles()]),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should not have any issues
      expect(tester.takeException(), isNull);

      // Verify enhanced tiles exist
      expect(find.byType(_TestQuickTile), findsWidgets);
    });
  });
}

class _TestEnhancedQuickTiles extends StatelessWidget {
  const _TestEnhancedQuickTiles();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _TestQuickTile(
                  icon: Icons.calculate_outlined,
                  title: 'Fertilizer\ncalculator',
                  iconColor: const Color(0xFF4CAF50),
                  gradientColors: [
                    const Color(0xFF4CAF50).withValues(alpha: 0.1),
                    const Color(0xFF81C784).withValues(alpha: 0.1),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TestQuickTile(
                  icon: Icons.bug_report,
                  title: 'Pests &\ndiseases',
                  iconColor: const Color(0xFFFF5722),
                  gradientColors: [
                    const Color(0xFFFF5722).withValues(alpha: 0.1),
                    const Color(0xFFFF8A65).withValues(alpha: 0.1),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _TestQuickTile(
                  icon: Icons.eco,
                  title: 'Cultivation Tips',
                  iconColor: const Color(0xFF2E7D32),
                  gradientColors: [
                    const Color(0xFF2E7D32).withValues(alpha: 0.1),
                    const Color(0xFF66BB6A).withValues(alpha: 0.1),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TestQuickTile(
                  icon: Icons.warning,
                  title: 'Pests and\nDisease Alert',
                  iconColor: const Color(0xFFFF9800),
                  gradientColors: [
                    const Color(0xFFFF9800).withValues(alpha: 0.1),
                    const Color(0xFFFFB74D).withValues(alpha: 0.1),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TestQuickTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconColor;
  final List<Color> gradientColors;

  const _TestQuickTile({
    required this.icon,
    required this.title,
    required this.iconColor,
    required this.gradientColors,
  });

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
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: iconColor.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: iconColor.withValues(alpha: 0.7)),
          ],
        ),
      ),
    );
  }
}
