// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
// ignore_for_file: use_build_context_synchronously
import '/services/text_normalizer.dart';
import '/services/crop_advisory.dart';
import '/services/notification_helper.dart';
import '/services/fertilizer_solver.dart';
import 'package:timezone/timezone.dart' as tz;
import '/app/app_routes.dart';
import '/widgets/translated_text.dart';
import '/services/translation/translation_mixin.dart';

class AiCropDetailScreen extends StatefulWidget {
  const AiCropDetailScreen({super.key});

  @override
  State<AiCropDetailScreen> createState() => _AiCropDetailScreenState();
}

class _AiCropDetailScreenState extends State<AiCropDetailScreen>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    _preloadAICropDetailTranslations();
  }

  /// Preload all translations for AI crop detail screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadAICropDetailTranslations() {
    // Screen title and navigation
    tr('Crop Advisory');
    tr('Back');
    tr('Back to Crops');
    tr('Home');
    tr('Close');
    tr('Return');

    // Location
    tr('Karnataka');
    tr('India');
    tr('Location');
    tr('Region');
    tr('State');

    // Header metrics
    tr('Duration');
    tr('Water Need');
    tr('Difficulty');
    tr('Expected Yield');
    tr('Yield');
    tr('Growth Period');
    tr('Season');

    // Quick Actions section
    tr('Quick Actions');
    tr('Set Planting Reminder');
    tr('View scheduled reminders');
    tr('Set irrigation reminders');
    tr('Cancel irrigation reminders');
    tr('NPK Calculator');
    tr('Connect with Farmers');
    tr('Download Guide PDF');
    tr('Actions');
    tr('Tools');

    // Current Season section
    tr('Current Season');
    tr('Optimal planting time');
    tr('Best time');
    tr('Planting season');
    tr('Harvest time');

    // Seasons
    tr('Kharif Season');
    tr('Rabi Season');
    tr('Zaid Season');
    tr('Year-round Season');
    tr('June - September');
    tr('October - March');
    tr('April - June');
    tr('Any month');
    tr('All year');

    // Regional Experts section
    tr('Regional Experts');
    tr('Contact Expert');
    tr('Dr. Rajesh Kumar');
    tr('Agricultural Scientist');
    tr('Shivanna M');
    tr('Local Advisor');
    tr('Expert');
    tr('Advisor');
    tr('Specialist');

    // Natural Farming Guide section
    tr('Natural Farming Guide for');
    tr('Farming Guide');
    tr('Guide');
    tr('Best Practices');
    tr('Recommendations');

    // Guide sections
    tr('Fertilizer Recommendations');
    tr('Irrigation Schedule');
    tr('Soil Preparation');
    tr('Seed Treatment');
    tr('Planting');
    tr('Growth Stages');
    tr('Pest Management');
    tr('Disease Control');
    tr('Harvesting');
    tr('Post Harvest');

    // Notification/Reminder messages
    tr('No scheduled reminders found');
    tr('Scheduled reminders');
    tr('Created:');
    tr('Start time:');
    tr('Recurrence:');
    tr('Weekdays:');
    tr('Ends:');
    tr('Planned reminders:');
    tr('Notification IDs:');
    tr('Cancelled scheduled reminders');
    tr('Failed to cancel reminders');
    tr('Irrigation reminders scheduled');
    tr('Irrigation reminders cancelled');
    tr('Cancel reminders');
    tr('Close');

    // Reminder dialog
    tr('Start time');
    tr('Pick time');
    tr('Recurrence');
    tr('Daily');
    tr('Every 2 days');
    tr('Weekdays');
    tr('No end date');
    tr('End:');
    tr('Pick end date');
    tr('Repeat count:');
    tr('Pick weekdays to include:');
    tr('Mon');
    tr('Tue');
    tr('Wed');
    tr('Thu');
    tr('Fri');
    tr('Sat');
    tr('Sun');
    tr('Cancel');
    tr('Schedule');

    // NPK Calculator
    tr('NPK Calculator');
    tr('Current N (kg/ha)');
    tr('Current P (kg/ha)');
    tr('Current K (kg/ha)');
    tr('Area');
    tr('Hectare');
    tr('Acre');
    tr(
      'Enter current nutrient values (kg/ha) and the area to calculate total fertilizer required. Choose a fertilizer blend and bag size to estimate bags needed.',
    );
    tr('Blend:');
    tr('Urea (46-0-0)');
    tr('DAP (18-46-0)');
    tr('MOP (0-0-50)');
    tr('NPK 10-26-26');
    tr('NPK 12-32-16');
    tr('Bag size (kg):');
    tr('Calculate');

    // NPK Results
    tr('Recommended additions');
    tr('Per hectare deficits:');
    tr('Total for');
    tr('required:');
    tr('kg');
    tr('bags');
    tr('Alternative approximations using common fertilizers:');
    tr('Urea:');
    tr('DAP:');
    tr('MOP:');
    tr('Mixed recommendation (solver):');
    tr(
      'Note: Nutrient fractions are approximate. Convert using local fertilizer nutrient labels and follow soil test advice.',
    );
    tr('No NPK targets available for');

    // Irrigation terms
    tr('Irrigation:');
    tr('Irrigation');
    tr('Water');
    tr('Watering');
    tr('Schedule');
    tr('Frequency');
    tr('Amount');

    // Time periods
    tr('days');
    tr('weeks');
    tr('months');
    tr('year');
    tr('hours');
    tr('minutes');

    // Common actions
    tr('Save');
    tr('Edit');
    tr('Delete');
    tr('Share');
    tr('Export');
    tr('Download');
    tr('Upload');
    tr('Update');
    tr('Refresh');

    // Status messages
    tr('Loading...');
    tr('Please wait');
    tr('Processing');
    tr('Success');
    tr('Failed');
    tr('Error');
    tr('Complete');
    tr('Done');
    tr('Ready');
    tr('Coming soon');

    // Fertilizer types
    tr('Organic');
    tr('Chemical');
    tr('Bio-fertilizer');
    tr('Compost');
    tr('Manure');
    tr('Vermicompost');

    // Measurement units
    tr('kg/ha');
    tr('kg');
    tr('ha');
    tr('acre');
    tr('quintals');
    tr('tonnes');
    tr('liters');
    tr('ml');

    // Crop attributes
    tr('Crop');
    tr('Variety');
    tr('Type');
    tr('Category');
    tr('Family');
    tr('Scientific name');

    // Growth stages
    tr('Germination');
    tr('Vegetative');
    tr('Flowering');
    tr('Fruiting');
    tr('Maturity');
    tr('Ripening');

    // Soil terms
    tr('Soil');
    tr('pH');
    tr('Texture');
    tr('Organic matter');
    tr('Nutrients');
    tr('Sandy');
    tr('Loamy');
    tr('Clay');

    // Climate terms
    tr('Climate');
    tr('Temperature');
    tr('Rainfall');
    tr('Humidity');
    tr('Sunlight');
    tr('Wind');

    // Pest and disease
    tr('Pest');
    tr('Disease');
    tr('Insect');
    tr('Fungus');
    tr('Bacteria');
    tr('Virus');
    tr('Control');
    tr('Prevention');
    tr('Treatment');

    // Farming practices
    tr('Natural');
    tr('Organic');
    tr('Traditional');
    tr('Modern');
    tr('Sustainable');
    tr('Eco-friendly');
    tr('Chemical-free');

    // Quality indicators
    tr('Good');
    tr('Better');
    tr('Best');
    tr('Excellent');
    tr('Poor');
    tr('Fair');
    tr('Average');
    tr('High');
    tr('Medium');
    tr('Low');

    // Additional terms
    tr('Tips');
    tr('Advice');
    tr('Warning');
    tr('Note');
    tr('Important');
    tr('Optional');
    tr('Required');
    tr('Recommended');

    // Community and connection
    tr('Community');
    tr('Forum');
    tr('Discussion');
    tr('Chat');
    tr('Message');
    tr('Contact');
    tr('Connect');

    // Documentation
    tr('Guide');
    tr('Manual');
    tr('Tutorial');
    tr('Video');
    tr('Article');
    tr('PDF');
    tr('Document');
    tr('Resource');

    // Economics
    tr('Cost');
    tr('Price');
    tr('Profit');
    tr('Market');
    tr('Income');
    tr('Investment');
    tr('Return');

    debugPrint('✅ AI Crop Detail Screen: All translations preloaded');
  }

  @override
  Widget build(BuildContext context) {
    final args = (ModalRoute.of(context)?.settings.arguments as Map?) ?? {};
    final rawName = (args['name'] ?? 'Crop').toString();
    final local = (args['local'] ?? '').toString();
    final regionSeason = (args['regionSeason'] ?? '').toString();
    final duration = (args['duration'] ?? '').toString();
    final water = (args['waterNeed'] ?? '').toString();
    final diff = (args['difficulty'] ?? '').toString();
    final expectedYield = (args['expectedYield'] ?? '').toString();

    final cs = Theme.of(context).colorScheme;

    final englishName = TextNormalizer.cropName(rawName, local: local);
    final (seasonTitle, seasonMonths) = _deriveSeason(regionSeason);
    final emoji = _emojiForName(englishName);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        title: TranslatedText(
          'Crop Advisory',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: cs.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: false,
        actions: const [
          _LocationChip(label: 'Karnataka'),
          SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 980;
          final body = Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Back to Crops button
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back),
                      label: TranslatedText('Back to Crops'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // LEFT
                          Expanded(
                            flex: 7,
                            child: Column(
                              children: [
                                _HeaderCard(
                                  emoji: emoji,
                                  name: englishName,
                                  regionSeason: regionSeason,
                                  duration: duration,
                                  water: water,
                                  diff: diff,
                                  expectedYield: expectedYield,
                                ),
                                const SizedBox(height: 12),
                                _GuideCard(name: englishName),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          // RIGHT
                          Expanded(
                            flex: 5,
                            child: Column(
                              children: [
                                _QuickActionsCard(cropName: englishName),
                                const SizedBox(height: 12),
                                _CurrentSeasonCard(
                                  season: seasonTitle,
                                  months: seasonMonths,
                                  tag: 'Optimal planting time',
                                ),
                                const SizedBox(height: 12),
                                const _ExpertsCard(),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      // Stacked on mobile
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeaderCard(
                            emoji: emoji,
                            name: englishName,
                            regionSeason: regionSeason,
                            duration: duration,
                            water: water,
                            diff: diff,
                            expectedYield: expectedYield,
                          ),
                          const SizedBox(height: 12),
                          _QuickActionsCard(cropName: englishName),
                          const SizedBox(height: 12),
                          _CurrentSeasonCard(
                            season: seasonTitle,
                            months: seasonMonths,
                            tag: 'Optimal planting time',
                          ),
                          const SizedBox(height: 12),
                          const _ExpertsCard(),
                          const SizedBox(height: 12),
                          _GuideCard(name: englishName),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
          return CustomScrollView(slivers: [SliverToBoxAdapter(child: body)]);
        },
      ),
    );
  }
}

// moved normalization to TextNormalizer service

// moved normalization to TextNormalizer service

class _HeaderCard extends StatelessWidget {
  final String emoji;
  final String name;
  final String regionSeason;
  final String duration;
  final String water;
  final String diff;
  final String expectedYield;
  const _HeaderCard({
    required this.emoji,
    required this.name,
    required this.regionSeason,
    required this.duration,
    required this.water,
    required this.diff,
    required this.expectedYield,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: cs.primary.withValues(alpha: 0.12),
                child: Text(emoji, style: const TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      regionSeason,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, c) {
              final isNarrow = c.maxWidth < 600;
              final tiles = [
                _MetricTile(
                  icon: Icons.eco,
                  label: 'Duration',
                  value: duration.isEmpty ? '—' : duration,
                  color: const Color(0xFFE8F5E9),
                  fg: const Color(0xFF2E7D32),
                ),
                _MetricTile(
                  icon: Icons.water_drop,
                  label: 'Water Need',
                  value: water.isEmpty ? '—' : water,
                  color: const Color(0xFFE3F2FD),
                  fg: const Color(0xFF1565C0),
                ),
                _MetricTile(
                  icon: Icons.troubleshoot,
                  label: 'Difficulty',
                  value: diff.isEmpty ? '—' : diff,
                  color: const Color(0xFFFFF8E1),
                  fg: const Color(0xFFF9A825),
                ),
                _MetricTile(
                  icon: Icons.trending_up,
                  label: 'Expected Yield',
                  value: expectedYield.isEmpty ? '—' : expectedYield,
                  color: const Color(0xFFE8F5E9),
                  fg: const Color(0xFF2E7D32),
                ),
              ];
              if (isNarrow) {
                return Column(
                  children: [
                    Row(
                      children: tiles
                          .take(2)
                          .map((t) => Expanded(child: t))
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: tiles
                          .skip(2)
                          .map((t) => Expanded(child: t))
                          .toList(),
                    ),
                  ],
                );
              }
              return Row(
                children: tiles.map((t) => Expanded(child: t)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final String name;
  const _GuideCard({required this.name});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sections = _guideFor(name);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.grass, color: cs.primary),
              const SizedBox(width: 8),
              Text(
                'Natural Farming Guide for $name',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final s in sections) ...[
            _BulletSection(title: s.title, bullets: s.items),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  final String cropName;
  const _QuickActionsCard({required this.cropName});
  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TranslatedText(
            'Quick Actions',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          _ActionButton(
            icon: Icons.event,
            label: 'Set Planting Reminder',
            onPressed: () {
              // Navigate to notifications/reminders (placeholder route)
              Navigator.of(context).pushNamed(
                AppRoutes.smartNotifications,
                arguments: {'intent': 'planting-reminder', 'crop': cropName},
              );
            },
          ),
          const SizedBox(height: 8),
          _ActionButton(
            icon: Icons.view_list,
            label: 'View scheduled reminders',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final parentCtx = context;
              final key = 'reminders::${cropName.toLowerCase()}::irrigation';
              final metaKey = '$key::meta';
              final ids = await NotificationHelper.loadScheduledIds(key);
              final meta = await NotificationHelper.loadMetadata(metaKey);

              if ((ids.isEmpty) && (meta == null)) {
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('No scheduled reminders found'),
                    ),
                  );
                return;
              }

              showDialog(
                context: parentCtx,
                builder: (dctx) {
                  return AlertDialog(
                    title: const Text('Scheduled reminders'),
                    content: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (meta != null) ...[
                            Text('Created: ${meta['createdAt'] ?? ''}'),
                            Text('Start time: ${meta['startTime'] ?? ''}'),
                            Text('Recurrence: ${meta['recurrence'] ?? ''}'),
                            if ((meta['weekdays'] ?? []).isNotEmpty)
                              Text(
                                'Weekdays: ${(meta['weekdays'] as List).map((e) => e ? '1' : '0').join(',')}',
                              ),
                            if (meta['endDate'] != null)
                              Text('Ends: ${meta['endDate'] ?? ''}'),
                            Text(
                              'Planned reminders: ${meta['scheduledCount'] ?? ids.length}',
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text('Notification IDs: ${ids.join(', ')}'),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dctx).pop(),
                        child: const Text('Close'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.of(dctx).pop();
                          try {
                            await NotificationHelper.cancelPersisted(key);
                            await NotificationHelper.removeMetadata(metaKey);
                            messenger
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Cancelled scheduled reminders',
                                  ),
                                ),
                              );
                          } catch (e) {
                            messenger
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to cancel reminders'),
                                ),
                              );
                          }
                        },
                        child: const Text('Cancel reminders'),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          _ActionButton(
            icon: Icons.water_drop_outlined,
            label: 'Set irrigation reminders',
            onPressed: () async {
              // Show modal to pick start time and recurrence
              final messenger = ScaffoldMessenger.of(context);
              final result = await showModalBottomSheet<Map<String, dynamic>>(
                context: context,
                builder: (ctx) {
                  TimeOfDay selected = TimeOfDay(hour: 9, minute: 0);
                  String recurrence = 'daily';
                  DateTime? endDate;
                  int repeatCount = 30;
                  // weekdays selection Mon..Sun
                  final weekdays = List<bool>.filled(7, true);
                  return StatefulBuilder(
                    builder: (ctx, setState) {
                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Start time',
                              style: Theme.of(ctx).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(selected.format(ctx)),
                                const SizedBox(width: 12),
                                FilledButton.tonal(
                                  onPressed: () async {
                                    final t = await showTimePicker(
                                      context: ctx,
                                      initialTime: selected,
                                    );
                                    if (t != null) setState(() => selected = t);
                                  },
                                  child: const Text('Pick time'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Recurrence',
                              style: Theme.of(ctx).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            DropdownButton<String>(
                              value: recurrence,
                              items: const [
                                DropdownMenuItem(
                                  value: 'daily',
                                  child: Text('Daily'),
                                ),
                                DropdownMenuItem(
                                  value: 'every2',
                                  child: Text('Every 2 days'),
                                ),
                                DropdownMenuItem(
                                  value: 'weekdays',
                                  child: Text('Weekdays'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => recurrence = v ?? 'daily'),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    endDate == null
                                        ? 'No end date'
                                        : 'End: ${endDate!.toLocal().toIso8601String().split('T').first}',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.tonal(
                                  onPressed: () async {
                                    final d = await showDatePicker(
                                      context: ctx,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now().add(
                                        const Duration(days: 365),
                                      ),
                                    );
                                    if (d != null) setState(() => endDate = d);
                                  },
                                  child: const Text('Pick end date'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Text('Repeat count:'),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 80,
                                  child: TextField(
                                    keyboardType: TextInputType.number,
                                    controller: TextEditingController(
                                      text: '30',
                                    ),
                                    onChanged: (v) {
                                      final n = int.tryParse(v) ?? 30;
                                      repeatCount = n;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (recurrence == 'weekdays') ...[
                              const Text('Pick weekdays to include:'),
                              Wrap(
                                spacing: 6,
                                children: List.generate(7, (i) {
                                  final labels = [
                                    'Mon',
                                    'Tue',
                                    'Wed',
                                    'Thu',
                                    'Fri',
                                    'Sat',
                                    'Sun',
                                  ];
                                  return FilterChip(
                                    selected: weekdays[i],
                                    label: Text(labels[i]),
                                    onSelected: (v) {
                                      setState(() => weekdays[i] = v);
                                    },
                                  );
                                }),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  child: const Text('Cancel'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(
                                  onPressed: () {
                                    Navigator.of(ctx).pop({
                                      'time': selected,
                                      'recurrence': recurrence,
                                      'endDate': endDate?.toIso8601String(),
                                      'repeatCount': repeatCount,
                                      'weekdays': weekdays,
                                    });
                                  },
                                  child: const Text('Schedule'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );

              if (result == null) return;

              final TimeOfDay tod = result['time'] as TimeOfDay;
              final String recurrence = result['recurrence'] as String;
              final String? endDateIso = result['endDate'] as String?;
              DateTime? endDateFromResult;
              if (endDateIso != null) {
                try {
                  endDateFromResult = DateTime.parse(endDateIso);
                } catch (_) {
                  endDateFromResult = null;
                }
              }
              final int repeatCount = (result['repeatCount'] as int?) ?? 30;
              final List<dynamic>? weekdaysSel =
                  result['weekdays'] as List<dynamic>?;
              final plans = CropAdvisory.irrigationPlan(cropName);
              try {
                await NotificationHelper.ensureInit();
              } catch (_) {}

              // schedule next 30 reminders according to recurrence rule
              int base = DateTime.now().millisecondsSinceEpoch.remainder(
                1000000,
              );
              int idCounter = base;
              final now = tz.TZDateTime.now(tz.local);
              final scheduledIds = <int>[];
              final occurrences = <Map<String, dynamic>>[];
              for (final p in plans) {
                int created = 0;
                tz.TZDateTime candidate = tz.TZDateTime(
                  tz.local,
                  now.year,
                  now.month,
                  now.day,
                  tod.hour,
                  tod.minute,
                );
                if (candidate.isBefore(now)) {
                  candidate = candidate.add(const Duration(days: 1));
                }

                // compute max iterations
                final maxIter = repeatCount > 0 ? repeatCount : 30;
                int iter = 0;
                while (created < maxIter && iter < 3650) {
                  // advance candidate until it matches recurrence rule
                  if (recurrence == 'weekdays') {
                    // Only schedule if selected weekday
                    final sel = weekdaysSel ?? List.filled(7, true);
                    final idx =
                        (candidate.weekday + 6) %
                        7; // convert Dart weekday 1..7 to 0..6 Mon..Sun
                    if (sel.length == 7 && (sel[idx] == true)) {
                      final nid = idCounter;
                      final title = 'Irrigation: $cropName';
                      final body = '${p.stage} — ${p.frequency} (${p.amount})';
                      await NotificationHelper.scheduleOnce(
                        id: nid,
                        when: candidate,
                        title: title,
                        body: body,
                      );
                      scheduledIds.add(nid);
                      occurrences.add({
                        'id': nid,
                        'when': candidate.toIso8601String(),
                        'title': title,
                        'body': body,
                        'human':
                            '${p.stage} at ${candidate.toLocal().toString()}',
                      });
                      idCounter++;
                      created++;
                    }
                    candidate = candidate.add(const Duration(days: 1));
                  } else {
                    // daily or every2
                    final nid = idCounter;
                    final title = 'Irrigation: $cropName';
                    final body = '${p.stage} — ${p.frequency} (${p.amount})';
                    await NotificationHelper.scheduleOnce(
                      id: nid,
                      when: candidate,
                      title: title,
                      body: body,
                    );
                    scheduledIds.add(nid);
                    occurrences.add({
                      'id': nid,
                      'when': candidate.toIso8601String(),
                      'title': title,
                      'body': body,
                      'human':
                          '${p.stage} at ${candidate.toLocal().toString()}',
                    });
                    idCounter++;
                    created++;
                    candidate = candidate.add(_recurrenceDelta(recurrence));
                  }
                  // stop if end date reached
                  if (endDateFromResult != null) {
                    final candDate = DateTime(
                      candidate.year,
                      candidate.month,
                      candidate.day,
                    );
                    if (candDate.isAfter(endDateFromResult)) break;
                  }
                  iter++;
                }
              }

              // persist scheduled ids under a crop-specific key
              final key = 'reminders::${cropName.toLowerCase()}::irrigation';
              await NotificationHelper.persistScheduledIds(key, scheduledIds);
              await NotificationHelper.persistIndexAdd(key);

              // also persist some human-readable metadata for UI
              final metaKey = '$key::meta';
              final meta = {
                'createdAt': DateTime.now().toIso8601String(),
                'startTime':
                    '${tod.hour.toString().padLeft(2, '0')}:${tod.minute.toString().padLeft(2, '0')}',
                'recurrence': recurrence,
                'weekdays': (weekdaysSel ?? <dynamic>[]),
                'endDate': endDateFromResult?.toIso8601String(),
                'repeatCount': repeatCount,
                'scheduledCount': scheduledIds.length,
              };
              await NotificationHelper.persistMetadata(metaKey, meta);
              // Persist full occurrence list so Reminders UI can edit/cancel individual occurrences
              final planKey = '$key::plan';
              await NotificationHelper.persistPlan(planKey, occurrences);

              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Irrigation reminders scheduled'),
                  ),
                );
            },
          ),
          const SizedBox(height: 8),
          _ActionButton(
            icon: Icons.cancel,
            label: 'Cancel irrigation reminders',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final key = 'reminders::${cropName.toLowerCase()}::irrigation';
              try {
                await NotificationHelper.cancelPersisted(key);
                await NotificationHelper.removeMetadata('$key::meta');
                await NotificationHelper.persistIndexRemove(key);
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Irrigation reminders cancelled'),
                    ),
                  );
              } catch (e) {
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(content: Text('Failed to cancel reminders')),
                  );
              }
            },
          ),
          const SizedBox(height: 8),
          _ActionButton(
            icon: Icons.science,
            label: 'NPK Calculator',
            onPressed: () async {
              // Show simple NPK calculator modal
              final messenger = ScaffoldMessenger.of(context);

              final nav = Navigator.of(context);
              final result = await showDialog<Map<String, dynamic>>(
                context: context,
                builder: (ctx) {
                  final nCtl = TextEditingController();
                  final pCtl = TextEditingController();
                  final kCtl = TextEditingController();
                  final areaCtl = TextEditingController(text: '1');
                  String unit = 'ha';
                  // bag size selection
                  double bagSize = 50.0;
                  // blend selection options map -> map of nutrient fractions (N,P,K elemental)
                  final blends = {
                    'Urea (46-0-0)': {'N': 0.46, 'P': 0.0, 'K': 0.0},
                    'DAP (18-46-0)': {'N': 0.18, 'P': 0.20, 'K': 0.0},
                    'MOP (0-0-50)': {'N': 0.0, 'P': 0.0, 'K': 0.50},
                    'NPK 10-26-26': {'N': 0.10, 'P': 0.11, 'K': 0.11},
                    'NPK 12-32-16': {'N': 0.12, 'P': 0.14, 'K': 0.10},
                  };
                  String selectedBlend = 'Urea (46-0-0)';
                  return StatefulBuilder(
                    builder: (ctx, setState) {
                      return AlertDialog(
                        title: Text('NPK Calculator'),
                        content: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: nCtl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Current N (kg/ha)',
                                ),
                              ),
                              TextField(
                                controller: pCtl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Current P (kg/ha)',
                                ),
                              ),
                              TextField(
                                controller: kCtl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Current K (kg/ha)',
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: areaCtl,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'Area',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  DropdownButton<String>(
                                    value: unit,
                                    items: const [
                                      DropdownMenuItem(
                                        value: 'ha',
                                        child: Text('ha'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'acre',
                                        child: Text('acre'),
                                      ),
                                    ],
                                    onChanged: (v) =>
                                        setState(() => unit = v ?? 'ha'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Enter current nutrient values (kg/ha) and the area to calculate total fertilizer required. Choose a fertilizer blend and bag size to estimate bags needed.',
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Text('Blend:'),
                                  const SizedBox(width: 8),
                                  DropdownButton<String>(
                                    value: selectedBlend,
                                    items: blends.keys
                                        .map(
                                          (b) => DropdownMenuItem(
                                            value: b,
                                            child: Text(b),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) => setState(
                                      () => selectedBlend = v ?? selectedBlend,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Text('Bag size (kg):'),
                                  const SizedBox(width: 8),
                                  DropdownButton<double>(
                                    value: bagSize,
                                    items: const [25.0, 50.0, 100.0]
                                        .map(
                                          (b) => DropdownMenuItem(
                                            value: b,
                                            child: Text('${b.toInt()} kg'),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => bagSize = v ?? bagSize),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () {
                              final n = double.tryParse(nCtl.text) ?? 0.0;
                              final p = double.tryParse(pCtl.text) ?? 0.0;
                              final k = double.tryParse(kCtl.text) ?? 0.0;
                              final area = double.tryParse(areaCtl.text) ?? 1.0;
                              Navigator.of(ctx).pop({
                                'N': n,
                                'P': p,
                                'K': k,
                                'area': area,
                                'unit': unit,
                                'selectedBlend': selectedBlend,
                                'bagSize': bagSize,
                              });
                            },
                            child: const Text('Calculate'),
                          ),
                        ],
                      );
                    },
                  );
                },
              );

              if (result == null) return;

              final currentN = (result['N'] as num).toDouble();
              final currentP = (result['P'] as num).toDouble();
              final currentK = (result['K'] as num).toDouble();
              final area = (result['area'] as num).toDouble();
              final unit = result['unit'] as String;

              // normalize area to hectares
              final areaHa = unit == 'acre' ? area * 0.404686 : area;

              // try to get target from local data
              await CropAdvisory.loadLocalData();
              final targets = CropAdvisory.npkTargets(cropName) ?? {};
              if (targets.isEmpty) {
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text('No NPK targets available for $cropName'),
                    ),
                  );
                return;
              }

              final needN = (targets['N'] ?? 0).toDouble() - currentN;
              final needP = (targets['P'] ?? 0).toDouble() - currentP;
              final needK = (targets['K'] ?? 0).toDouble() - currentK;

              final totalN = (needN > 0 ? needN * areaHa : 0); // kg total
              final totalP = (needP > 0 ? needP * areaHa : 0);
              final totalK = (needK > 0 ? needK * areaHa : 0);

              // Pull blend and bag choice from dialog result (fallbacks)
              final selectedBlend =
                  (result['selectedBlend'] as String?) ?? 'Urea (46-0-0)';
              final bagSize = (result['bagSize'] as num?)?.toDouble() ?? 50.0;
              final blends = {
                'Urea (46-0-0)': {'N': 0.46, 'P': 0.0, 'K': 0.0},
                'DAP (18-46-0)': {'N': 0.18, 'P': 0.20, 'K': 0.0},
                'MOP (0-0-50)': {'N': 0.0, 'P': 0.0, 'K': 0.50},
                'NPK 10-26-26': {'N': 0.10, 'P': 0.11, 'K': 0.11},
                'NPK 12-32-16': {'N': 0.12, 'P': 0.14, 'K': 0.10},
              };

              final chosen = blends[selectedBlend]!;
              final double fracN = (chosen['N'] ?? 0.0).toDouble();
              final double fracP = (chosen['P'] ?? 0.0).toDouble();
              final double fracK = (chosen['K'] ?? 0.0).toDouble();

              double reqByN = fracN > 0 ? totalN / fracN : 0.0;
              double reqByP = fracP > 0 ? totalP / fracP : 0.0;
              double reqByK = fracK > 0 ? totalK / fracK : 0.0;

              final requiredBlendKg = [reqByN, reqByP, reqByK]
                  .where((v) => v > 0)
                  .fold<double>(0.0, (prev, el) => el > prev ? el : prev);
              final blendBags = (requiredBlendKg / bagSize).ceil();

              // Also compute Urea/DAP/MOP estimations for user's information (using chosen bag size)
              final ureaNFrac = 0.46; // N fraction
              final dapPFrac = 0.20; // elemental P fraction approx
              final mopKFrac = 0.50; // elemental K fraction approx

              final ureaKg = totalN / ureaNFrac;
              final dapKg = totalP / dapPFrac;
              final mopKg = totalK / mopKFrac;

              final ureaBags = (ureaKg / bagSize).ceil();
              final dapBags = (dapKg / bagSize).ceil();
              final mopBags = (mopKg / bagSize).ceil();

              // Also compute mixed-blend suggestion using solver
              Map<String, double> mix = {};
              try {
                mix = FertilizerSolver.mixForTarget(
                  targetN: (totalN).toDouble(),
                  targetP: (totalP).toDouble(),
                  targetK: (totalK).toDouble(),
                );
              } catch (_) {
                mix = {'Urea': 0.0, 'DAP': 0.0, 'MOP': 0.0};
              }

              // Show result using captured navigator
              nav.push(
                MaterialPageRoute(
                  builder: (dctx) {
                    return AlertDialog(
                      title: Text('Recommended additions'),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Per hectare deficits: N: ${needN > 0 ? needN.toStringAsFixed(1) : '0'}, P: ${needP > 0 ? needP.toStringAsFixed(1) : '0'}, K: ${needK > 0 ? needK.toStringAsFixed(1) : '0'} (kg/ha)',
                          ),
                          const SizedBox(height: 8),
                          Text('Total for ${areaHa.toStringAsFixed(2)} ha:'),
                          const SizedBox(height: 6),
                          Text(
                            '$selectedBlend required: ${requiredBlendKg.toStringAsFixed(1)} kg ($blendBags x ${bagSize.toInt()}kg bags)',
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Alternative approximations using common fertilizers:',
                          ),
                          Text(
                            'Urea: ${ureaKg.toStringAsFixed(1)} kg ($ureaBags x ${bagSize.toInt()}kg)',
                          ),
                          Text(
                            'DAP: ${dapKg.toStringAsFixed(1)} kg ($dapBags x ${bagSize.toInt()}kg)',
                          ),
                          Text(
                            'MOP: ${mopKg.toStringAsFixed(1)} kg ($mopBags x ${bagSize.toInt()}kg)',
                          ),
                          const SizedBox(height: 8),
                          if (mix.isNotEmpty) ...[
                            const Text('Mixed recommendation (solver):'),
                            Text(
                              'Urea: ${mix['Urea']?.toStringAsFixed(1) ?? '0'} kg (${((mix['Urea'] ?? 0) / bagSize).ceil()} bags)',
                            ),
                            Text(
                              'DAP: ${mix['DAP']?.toStringAsFixed(1) ?? '0'} kg (${((mix['DAP'] ?? 0) / bagSize).ceil()} bags)',
                            ),
                            Text(
                              'MOP: ${mix['MOP']?.toStringAsFixed(1) ?? '0'} kg (${((mix['MOP'] ?? 0) / bagSize).ceil()} bags)',
                            ),
                          ],
                          const SizedBox(height: 8),
                          const Text(
                            'Note: Nutrient fractions are approximate. Convert using local fertilizer nutrient labels and follow soil test advice.',
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dctx).pop(),
                          child: const Text('Close'),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
          _ActionButton(
            icon: Icons.groups_2,
            label: 'Connect with Farmers',
            onPressed: () {
              Navigator.of(
                context,
              ).pushNamed(AppRoutes.community, arguments: {'topic': cropName});
            },
          ),
          const SizedBox(height: 8),
          _ActionButton(
            icon: Icons.picture_as_pdf,
            label: 'Download Guide PDF',
            onPressed: () {
              Navigator.of(context).pushNamed(
                AppRoutes.researchEducation,
                arguments: {'download': 'crop-guide-pdf', 'crop': cropName},
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CurrentSeasonCard extends StatelessWidget {
  final String season;
  final String months;
  final String tag;
  const _CurrentSeasonCard({
    required this.season,
    required this.months,
    required this.tag,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TranslatedText(
            'Current Season',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.wb_sunny_outlined, color: cs.primary),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    season.isEmpty ? '—' : season,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    months.isEmpty ? '—' : months,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (tag.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cs.primary),
                ),
                child: Text(
                  tag,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExpertsCard extends StatelessWidget {
  const _ExpertsCard();
  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TranslatedText(
            'Regional Experts',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const _ExpertTile(
            initials: 'RK',
            name: 'Dr. Rajesh Kumar',
            role: 'Agricultural Scientist',
          ),
          const SizedBox(height: 10),
          const _ExpertTile(
            initials: 'SM',
            name: 'Shivanna M',
            role: 'Local Advisor',
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () => _toast(context, 'Coming soon'),
            child: const TranslatedText('Contact Expert'),
          ),
        ],
      ),
    );
  }
}

class _ExpertTile extends StatelessWidget {
  final String initials;
  final String name;
  final String role;
  const _ExpertTile({
    required this.initials,
    required this.name,
    required this.role,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: cs.primary,
          child: Text(
            initials,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              role,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color fg;
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.fg,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: fg.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: fg)),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletSection extends StatelessWidget {
  final String title;
  final List<String> bullets;
  const _BulletSection({required this.title, required this.bullets});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.eco, color: cs.primary, size: 18),
            const SizedBox(width: 6),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final b in bullets)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• '),
                Expanded(
                  child: Text(b, style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: cs.onSurfaceVariant),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        foregroundColor: cs.onSurface,
        side: BorderSide(color: cs.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

// Utilities
void _toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

(String, String) _deriveSeason(String regionSeason) {
  final s = regionSeason.toLowerCase();
  if (s.contains('kharif')) return ('Kharif Season', 'June - September');
  if (s.contains('rabi')) return ('Rabi Season', 'October - March');
  if (s.contains('zaid')) return ('Zaid Season', 'April - June');
  if (s.contains('year-round')) return ('Year-round Season', 'Any month');
  return ('', '');
}

String _emojiForName(String name) {
  final n = name.toLowerCase();
  if (n.contains('paddy') || n.contains('rice')) return '🌾';
  if (n.contains('sugarcane')) return '🎋';
  if (n.contains('banana')) return '🍌';
  if (n.contains('tomato')) return '🍅';
  if (n.contains('cotton')) return '🧶';
  if (n.contains('coconut')) return '🥥';
  return '🌱';
}

// Simple helper to convert recurrence keyword to Duration
Duration _recurrenceDelta(String recurrence) {
  switch (recurrence) {
    case 'every2':
      return const Duration(days: 2);
    case 'weekdays':
      return const Duration(
        days: 1,
      ); // weekdays handled more precisely elsewhere
    case 'daily':
    default:
      return const Duration(days: 1);
  }
}

List<_GuideSection> _guideFor(
  String name, {
  String region = '',
  String season = '',
}) {
  // Build high-level sections via CropAdvisory service
  final adv = CropAdvisory.guidanceFor(name, region: region, season: season);
  final sections = <_GuideSection>[];
  for (final a in adv) {
    sections.add(_GuideSection(a.title, a.items));
  }

  // Add Fertilizer recommendations
  final fert = CropAdvisory.fertilizerPlan(name);
  sections.add(
    _GuideSection(
      'Fertilizer Recommendations',
      fert.map((f) => '${f.stage}: ${f.recommendation}').toList(),
    ),
  );

  // Add Irrigation schedule
  final irr = CropAdvisory.irrigationPlan(name);
  sections.add(
    _GuideSection(
      'Irrigation Schedule',
      irr.map((i) => '${i.stage} — ${i.frequency} (${i.amount})').toList(),
    ),
  );

  return sections;
}

class _GuideSection {
  final String title;
  final List<String> items;
  const _GuideSection(this.title, this.items);
}

class _LocationChip extends StatelessWidget {
  final String label;
  const _LocationChip({required this.label});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.outlineVariant),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            const Icon(Icons.place_outlined, size: 16),
            const SizedBox(width: 6),
            Text(label),
          ],
        ),
      ),
    );
  }
}

// Lightweight in-file localization for detail labels
