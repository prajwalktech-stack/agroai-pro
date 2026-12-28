// Three-tier Translation System: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
// ignore_for_file: use_build_context_synchronously
import '/services/notification_helper.dart';
import 'package:timezone/timezone.dart' as tz;
import '/services/translation/translation_mixin.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen>
    with TranslationMixin {
  List<String> keys = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      // Screen title and main messages
      'Reminders',
      'No reminders scheduled',
      'No metadata',
      'No occurrences',
      'Reminders updated',

      // Edit dialog
      'Start:',
      'Pick',
      'Daily',
      'Every 2 days',
      'Weekdays',
      'Repeat:',
      'Cancel',
      'Save',

      // Weekday labels
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',

      // Metadata display
      'Recurrence:',
      'Count:',

      // Notification titles and bodies
      'Irrigation',
      'Scheduled reminder',
    ]);
    _loadKeys();
  }

  Future<void> _loadKeys() async {
    setState(() => loading = true);
    final k = await NotificationHelper.loadIndexKeys();
    setState(() {
      keys = k;
      loading = false;
    });
  }

  Future<void> _cancelKey(String key) async {
    await NotificationHelper.cancelPersisted(key);
    await NotificationHelper.removeMetadata('$key::meta');
    await NotificationHelper.persistIndexRemove(key);
    await _loadKeys();
  }

  Future<void> _cancelOccurrence(String key, int occId) async {
    // cancel a single scheduled occurrence id
    await NotificationHelper.cancelId(occId);
    // remove id from stored ids
    final ids = await NotificationHelper.loadScheduledIds(key);
    ids.remove(occId);
    await NotificationHelper.persistScheduledIds(key, ids);
    // remove occurrence from plan
    final planKey = '$key::plan';
    final plan = (await NotificationHelper.loadPlan(planKey)) ?? [];
    plan.removeWhere((e) => (e['id'] as int) == occId);
    await NotificationHelper.persistPlan(planKey, plan);
    // update metadata count
    final metaKey = '$key::meta';
    final meta = (await NotificationHelper.loadMetadata(metaKey)) ?? {};
    meta['scheduledCount'] = ids.length;
    await NotificationHelper.persistMetadata(metaKey, meta);
    await _loadKeys();
  }

  Future<void> _editKey(String key) async {
    final parentCtx = context;
    final messenger = ScaffoldMessenger.of(parentCtx);
    final meta = await NotificationHelper.loadMetadata('$key::meta');

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        TimeOfDay selected = TimeOfDay(hour: 9, minute: 0);
        String recurrence = 'daily';
        int repeatCount = meta != null
            ? (meta['repeatCount'] as int? ?? 30)
            : 30;
        final weekdays = List<bool>.filled(7, true);
        if (meta != null && meta['startTime'] != null) {
          final t = meta['startTime'] as String;
          try {
            final parts = t.split(':');
            final h = int.parse(parts[0]);
            final m = int.parse(parts[1]);
            selected = TimeOfDay(hour: h, minute: m);
          } catch (_) {}
        }
        if (meta != null && meta['recurrence'] != null) {
          recurrence = meta['recurrence'] as String;
        }
        if (meta != null && meta['weekdays'] != null) {
          final w = meta['weekdays'] as List;
          for (int i = 0; i < w.length && i < 7; i++) {
            weekdays[i] = w[i] == true;
          }
        }

        return StatefulBuilder(
          builder: (ctx, setState) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text('${tr("Start:")} ${selected.format(ctx)}'),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: () async {
                          final t = await showTimePicker(
                            context: ctx,
                            initialTime: selected,
                          );
                          if (t != null) setState(() => selected = t);
                        },
                        child: Text(tr('Pick')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<String>(
                    value: recurrence,
                    items: [
                      DropdownMenuItem(
                        value: 'daily',
                        child: Text(tr('Daily')),
                      ),
                      DropdownMenuItem(
                        value: 'every2',
                        child: Text(tr('Every 2 days')),
                      ),
                      DropdownMenuItem(
                        value: 'weekdays',
                        child: Text(tr('Weekdays')),
                      ),
                    ],
                    onChanged: (v) => setState(() => recurrence = v ?? 'daily'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(tr('Repeat:')),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 80,
                        child: TextField(
                          keyboardType: TextInputType.number,
                          controller: TextEditingController(
                            text: repeatCount.toString(),
                          ),
                          onChanged: (v) =>
                              repeatCount = int.tryParse(v) ?? repeatCount,
                        ),
                      ),
                    ],
                  ),
                  if (recurrence == 'weekdays')
                    Wrap(
                      spacing: 6,
                      children: List.generate(7, (i) {
                        final labels = [
                          tr('Mon'),
                          tr('Tue'),
                          tr('Wed'),
                          tr('Thu'),
                          tr('Fri'),
                          tr('Sat'),
                          tr('Sun'),
                        ];
                        return FilterChip(
                          selected: weekdays[i],
                          label: Text(labels[i]),
                          onSelected: (v) => setState(() => weekdays[i] = v),
                        );
                      }),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(tr('Cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop({
                          'time': selected,
                          'recurrence': recurrence,
                          'weekdays': weekdays,
                          'repeatCount': repeatCount,
                        }),
                        child: Text(tr('Save')),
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

    // Cancel existing scheduled notifications for this key
    await NotificationHelper.cancelPersisted(key);
    await NotificationHelper.persistScheduledIds(key, <int>[]);

    final TimeOfDay tod = result['time'] as TimeOfDay;
    final String recurrence = result['recurrence'] as String;
    final List<dynamic> weekdaysSel = result['weekdays'] as List<dynamic>;
    final int repeatCount = result['repeatCount'] as int;

    await NotificationHelper.ensureInit();
    final now = tz.TZDateTime.now(tz.local);
    int base = DateTime.now().millisecondsSinceEpoch.remainder(1000000);
    int idCounter = base;
    final scheduledIds = <int>[];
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
    while (created < repeatCount && created < 365) {
      if (recurrence == 'weekdays') {
        final idx = (candidate.weekday + 6) % 7;
        if ((weekdaysSel.length == 7 && weekdaysSel[idx] == true) ||
            weekdaysSel.isEmpty) {
          await NotificationHelper.scheduleOnce(
            id: idCounter,
            when: candidate,
            title: tr('Irrigation'),
            body: tr('Scheduled reminder'),
          );
          scheduledIds.add(idCounter);
          idCounter++;
          created++;
        }
        candidate = candidate.add(const Duration(days: 1));
      } else {
        await NotificationHelper.scheduleOnce(
          id: idCounter,
          when: candidate,
          title: tr('Irrigation'),
          body: tr('Scheduled reminder'),
        );
        scheduledIds.add(idCounter);
        idCounter++;
        created++;
        candidate = candidate.add(
          recurrence == 'every2'
              ? const Duration(days: 2)
              : const Duration(days: 1),
        );
      }
    }

    await NotificationHelper.persistScheduledIds(key, scheduledIds);
    await NotificationHelper.persistIndexAdd(key);
    await NotificationHelper.persistMetadata('$key::meta', {
      'createdAt': DateTime.now().toIso8601String(),
      'startTime':
          '${tod.hour.toString().padLeft(2, '0')}:${tod.minute.toString().padLeft(2, '0')}',
      'recurrence': recurrence,
      'weekdays': weekdaysSel,
      'repeatCount': repeatCount,
      'scheduledCount': scheduledIds.length,
    });

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(tr('Reminders updated'))));

    await _loadKeys();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Reminders'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : keys.isEmpty
          ? Center(child: Text(tr('No reminders scheduled')))
          : ListView.builder(
              itemCount: keys.length,
              itemBuilder: (ctx, i) {
                final k = keys[i];
                return FutureBuilder<Map<String, dynamic>?>(
                  future: NotificationHelper.loadMetadata('$k::meta'),
                  builder: (ctx, snapMeta) {
                    final meta = snapMeta.data;
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: ExpansionTile(
                        title: Text(k),
                        subtitle: meta == null
                            ? Text(tr('No metadata'))
                            : Text(
                                '${tr("Start:")} ${meta['startTime'] ?? ''} • ${tr("Recurrence:")} ${tr(meta['recurrence'] ?? '')} • ${tr("Count:")} ${meta['scheduledCount'] ?? 0}',
                              ),
                        children: [
                          FutureBuilder<List<Map<String, dynamic>>?>(
                            future: NotificationHelper.loadPlan('$k::plan'),
                            builder: (ctx2, snapPlan) {
                              final plan = snapPlan.data;
                              if (plan == null) {
                                return ListTile(
                                  title: Text(tr('No occurrences')),
                                );
                              }
                              return Column(
                                children: plan.map((occ) {
                                  final id = occ['id'] as int;
                                  final when = occ['when'] as String;
                                  final human = occ['human'] as String? ?? when;
                                  return ListTile(
                                    title: Text(human),
                                    subtitle: Text(when),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.cancel),
                                      onPressed: () => _cancelOccurrence(k, id),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _editKey(k),
                              ),
                              IconButton(
                                icon: const Icon(Icons.cancel),
                                onPressed: () => _cancelKey(k),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
