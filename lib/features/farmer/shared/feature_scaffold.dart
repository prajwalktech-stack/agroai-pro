// Three-tier Translation System: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import '/services/translation/translation_mixin.dart';

/// A tiny reusable scaffold for feature placeholder screens.
/// Shows a title, an optional description and a large icon.
class FeatureScaffold extends StatefulWidget {
  final String title;
  final String? description;
  final IconData icon;

  const FeatureScaffold({
    super.key,
    required this.title,
    required this.icon,
    this.description,
  });

  @override
  State<FeatureScaffold> createState() => _FeatureScaffoldState();
}

class _FeatureScaffoldState extends State<FeatureScaffold>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      // Common feature placeholders
      'Coming Soon',
      'This feature is under development',
      'Stay tuned for updates',
      // Dynamic content from widget parameters
      widget.title,
      if (widget.description != null) widget.description!,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr(widget.title))),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.icon, size: 80, color: cs.primary),
            const SizedBox(height: 16),
            Text(
              tr(widget.title),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (widget.description != null) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Text(
                  tr(widget.description!),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
