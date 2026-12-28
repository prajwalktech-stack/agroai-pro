// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'ai_disease_result_screen.dart';
import 'data/detection_result.dart';
import 'data/detection_storage.dart';
import '/services/translation/translation_mixin.dart';

class DiagnosisHistoryScreen extends StatefulWidget {
  const DiagnosisHistoryScreen({super.key});

  @override
  State<DiagnosisHistoryScreen> createState() => _DiagnosisHistoryScreenState();
}

class _DiagnosisHistoryScreenState extends State<DiagnosisHistoryScreen>
    with TranslationMixin {
  List<DetectionResult> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _preloadDiagnosisHistoryTranslations();
    _load();
  }

  /// Preload all translations for diagnosis history screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadDiagnosisHistoryTranslations() {
    // Screen title
    tr('Your diagnoses');
    tr('Diagnosis History');
    tr('Detection History');
    tr('Past Diagnoses');
    tr('History');

    // Actions
    tr('Clear all');
    tr('Delete all');
    tr('Remove all');
    tr('Clear history');
    tr('Delete history');

    // Dialog elements
    tr('Clear history?');
    tr('Delete history?');
    tr('Confirm deletion');
    tr('Are you sure?');
    tr('This will remove all saved diagnoses on this device.');
    tr('All diagnoses will be permanently deleted.');
    tr('This action cannot be undone.');
    tr('Cancel');
    tr('Clear');
    tr('Delete');
    tr('Confirm');
    tr('Yes');
    tr('No');

    // Empty state
    tr('No diagnoses yet');
    tr('No history');
    tr('Empty history');
    tr('No records found');
    tr('Capture a crop damage photo to get started');
    tr('Start by taking a photo');
    tr('Take your first diagnosis');
    tr('Begin disease detection');

    // Status labels
    tr('Treated');
    tr('Under Treatment');
    tr('Detected');
    tr('Active');
    tr('Resolved');
    tr('Pending');
    tr('Completed');

    // Metrics
    tr('Confidence');
    tr('Confidence:');
    tr('Accuracy');
    tr('Detection confidence');
    tr('Reliability');

    // Date and time
    tr('Today');
    tr('Yesterday');
    tr('This week');
    tr('Last week');
    tr('This month');
    tr('ago');
    tr('just now');

    // List elements
    tr('View details');
    tr('Open');
    tr('See more');
    tr('Details');
    tr('Info');

    // Loading states
    tr('Loading...');
    tr('Loading history...');
    tr('Please wait');
    tr('Fetching data');

    // Error messages
    tr('Failed to load history');
    tr('Error loading diagnoses');
    tr('Unable to load data');
    tr('Something went wrong');
    tr('Retry');
    tr('Try again');

    // Success messages
    tr('History cleared');
    tr('All diagnoses deleted');
    tr('History deleted successfully');
    tr('Cleared successfully');

    // Additional terms
    tr('Recent');
    tr('All');
    tr('Filtered');
    tr('Sorted by date');
    tr('Latest first');
    tr('Oldest first');
    tr('Image');
    tr('Photo');
    tr('Thumbnail');
    tr('Preview');

    debugPrint('✅ Diagnosis History Screen: All translations preloaded');
  }

  Future<void> _load() async {
    final list = await DetectionStorage().load();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Your diagnoses')),
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              tooltip: tr('Clear all'),
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(tr('Clear history?')),
                    content: Text(
                      tr(
                        'This will remove all saved diagnoses on this device.',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(tr('Cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(tr('Clear')),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await DetectionStorage().saveAll(const []);
                  await _load();
                }
              },
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? const _EmptyState()
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemBuilder: (context, i) => _HistoryTile(item: _items[i]),
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemCount: _items.length,
            ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  String tr(String text) => text; // Placeholder for StatelessWidget

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_florist_outlined,
              size: 48,
              color: Theme.of(context).hintColor,
            ),
            const SizedBox(height: 8),
            Text(tr('No diagnoses yet')),
            const SizedBox(height: 4),
            Text(
              tr('Capture a crop damage photo to get started'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final DetectionResult item;
  const _HistoryTile({required this.item});

  String tr(String text) => text; // Placeholder for StatelessWidget

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ts = DateFormat('d MMM, h:mm a').format(item.timestamp);
    Widget? thumb;
    if (item.imagePath != null) {
      thumb = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 64,
          height: 64,
          color: cs.surfaceContainerHighest,
          child: kIsWeb
              ? Image.network(item.imagePath!, fit: BoxFit.cover)
              : Image.file(File(item.imagePath!), fit: BoxFit.cover),
        ),
      );
    }
    final (bg, fg, label) = _statusStyle(item.status);
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AiDiseaseResultScreen(result: item),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              thumb ??
                  Icon(
                    Icons.local_florist_outlined,
                    color: cs.primary,
                    size: 40,
                  ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              color: fg,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(ts, style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(width: 8),
                        Text('•', style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(width: 8),
                        Text(
                          '${tr('Confidence:')} ${item.confidence}%',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

String _tr(String text) => text; // Placeholder function for status labels

(Color, Color, String) _statusStyle(DetectionStatus s) {
  switch (s) {
    case DetectionStatus.treated:
      return (Colors.green.shade100, Colors.green.shade800, _tr('Treated'));
    case DetectionStatus.underTreatment:
      return (
        Colors.grey.shade200,
        Colors.grey.shade800,
        _tr('Under Treatment'),
      );
    case DetectionStatus.detected:
      return (Colors.red.shade100, Colors.red.shade800, _tr('Detected'));
  }
}
