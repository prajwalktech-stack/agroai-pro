// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'data/detection_result.dart';
import '../chatbot/services/ai_response_parser.dart';
import '../chatbot/widgets/ai_response_widgets.dart';
import 'screens/healthy_plant_result_screen.dart';
import 'screens/diseased_plant_result_screen.dart';
import '/services/translation/translation_mixin.dart';

class AiDiseaseResultScreen extends StatelessWidget {
  final DetectionResult result;
  const AiDiseaseResultScreen({super.key, required this.result});

  bool get _isHealthy {
    final title = result.title.toLowerCase();
    return title.contains('healthy') ||
        title.contains('normal') ||
        title.contains('no disease');
  }

  @override
  Widget build(BuildContext context) {
    // Route to appropriate screen based on health status
    if (_isHealthy) {
      return HealthyPlantResultScreen(result: result);
    } else {
      return DiseasedPlantResultScreen(result: result);
    }
  }
}

// Keep the old screen as fallback for backwards compatibility
class AiDiseaseResultScreenOld extends StatefulWidget {
  final DetectionResult result;
  const AiDiseaseResultScreenOld({super.key, required this.result});

  @override
  State<AiDiseaseResultScreenOld> createState() =>
      _AiDiseaseResultScreenOldState();
}

class _AiDiseaseResultScreenOldState extends State<AiDiseaseResultScreenOld>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    _preloadAIDiseaseResultTranslations();
  }

  /// Preload all translations for AI disease result screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadAIDiseaseResultTranslations() {
    // Screen elements
    tr('Share');
    tr('More');
    tr('Diagnosis');
    tr('Confidence:');
    tr('Date:');

    // Status labels
    tr('Treated');
    tr('Under Treatment');
    tr('Detected');
    tr('Pending');
    tr('Active');
    tr('Resolved');

    // Actions
    tr('Save to your diagnoses');
    tr('Contact Support');
    tr('Saved to your diagnoses');
    tr('Save');
    tr('Export');
    tr('Report');

    // AI recommendations
    tr('AI Smart Recommendations');
    tr('Personalized guidance powered by Gemini AI');
    tr('AI Analysis Results');
    tr('Powered by');
    tr('Gemini Vision');
    tr('ChatGPT Vision');

    // Sections
    tr('Recommended by AgroAI');
    tr('View All');
    tr('Based on active ingredient and availability');
    tr('See product information on');
    tr('Application instructions');
    tr('Find out how to use your plant medicine');
    tr('Dosage calculator');
    tr('Which product do you have?');
    tr('Search product or active ingredient');
    tr('Calculate dosage');
    tr(
      'Get the exact dosage, dilution, application frequency, and pre-harvest interval for your plot.',
    );

    // Warnings and info
    tr('Select and apply ONLY ONE of the products to your crops.');
    tr(
      'Product recommendations are based on the following active ingredients:',
    );

    // Product details
    tr('Copper Oxychloride 50.0% WP');
    tr('Captan 70.0%, Hexaconazole 5.0% WP');
    tr('Streptomycin Sulfate 90.0%, Tetracycline hydrochloride 10.0% SP');

    // Dosage fields
    tr('Area of land (in acres)');
    tr('Application rate (ml per acre)');
    tr('Dilution (ml per liter of water)');
    tr('Dosage for');
    tr('Area:');
    tr('Recommended rate:');
    tr('Dilution:');
    tr('Total product:');
    tr('Water required:');
    tr('Application:');
    tr('PHI:');
    tr('Close');
    tr('acres');
    tr('ml/acre');
    tr('ml');
    tr('liters');
    tr('days');
    tr('Foliar spray, every 7–10 days');

    // Survey section
    tr('Survey');
    tr(
      'Answering the following questions will help us build a better service for you. Thank you!',
    );
    tr('How much of your crop looks damaged or has symptoms right now?');
    tr('The field looks completely healthy - no visible symptoms.');
    tr('Only a few individual plants are affected here and there.');
    tr('Some areas of the field show symptoms (less than 50% of the field).');
    tr('Half of the field shows symptoms - every second crop is affected.');
    tr('Most of the field is affected (more than 50% of the crops)');
    tr('Whole field is affected (every crop has symptoms)');
    tr('How useful did you find this diagnosis?');

    // AI analysis sections
    tr('Symptoms Observed');
    tr('Treatment Recommendations');
    tr('Prevention Measures');
    tr('View Complete Analysis');
    tr('Expected Recovery');
    tr('Plant:');
    tr('Disease:');
    tr('Symptoms');
    tr('Treatment');
    tr('Prevention');

    // Severity and metrics
    tr('Severity');
    tr('Recovery');
    tr('Estimated Harvest');
    tr('Mild');
    tr('Moderate');
    tr('Severe');
    tr('Confidence');
    tr('Action');
    tr('Maintain');
    tr('Treat');

    // TTS features
    tr('Stop reading');
    tr('Listen to recommendations');
    tr('Listen to this section');
    tr('Listen');

    // Footer messages
    tr(
      '💬 AI-generated recommendations. Always consult local agricultural experts for critical decisions.',
    );
    tr(
      'AI-powered analysis. Consult agricultural experts for critical decisions.',
    );

    // Fallback messages
    tr('Support Team Notified');
    tr(
      'Our agricultural experts will review your image and contact you within 24 hours.',
    );

    // Crop options
    tr('Tomato');
    tr('Onion');
    tr('Cotton');
    tr('Wheat');
    tr('Rice');
    tr('Potato');
    tr('Chili');

    // Product names
    tr('Blitox');
    tr('TAQAT');
    tr('SPECTRA');
    tr('Tata India Pvt. Ltd.');
    tr('Rallis India Ltd.');
    tr('Nippon India Ltd.');

    // Additional terms
    tr('Healthy');
    tr('Diseased');
    tr('Normal');
    tr('No disease');
    tr('Affected');
    tr('Infection');
    tr('Damage');

    // Actions and buttons
    tr('Calculate');
    tr('Apply');
    tr('View');
    tr('Edit');
    tr('Delete');
    tr('Cancel');
    tr('OK');
    tr('Done');

    // Time and dates
    tr('today');
    tr('yesterday');
    tr('week ago');
    tr('month ago');

    // Quality and status
    tr('High confidence');
    tr('Medium confidence');
    tr('Low confidence');
    tr('Accurate');
    tr('Uncertain');

    // Instructions
    tr('Follow these steps');
    tr('Step');
    tr('Instructions');
    tr('Guidelines');
    tr('Recommendations');
    tr('Tips');

    // Measurements
    tr('ml per liter');
    tr('per acre');
    tr('per hectare');
    tr('kg');
    tr('grams');
    tr('liters');

    debugPrint('✅ AI Disease Result Screen: All translations preloaded');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dateLabel = DateFormat('d MMMM').format(widget.result.timestamp);
    return Scaffold(
      appBar: AppBar(
        title: Text(dateLabel),
        actions: [
          IconButton(
            tooltip: tr('Share'),
            icon: const Icon(Icons.share_outlined),
            onPressed: () async {
              final text = StringBuffer()
                ..writeln('${tr('Diagnosis')}  ${widget.result.title}')
                ..writeln('${tr('Confidence:')} ${widget.result.confidence}%')
                ..writeln('${tr('Date:')} $dateLabel');
              await SharePlus.instance.share(
                ShareParams(text: text.toString()),
              );
            },
          ),
          const SizedBox(width: 4),
          PopupMenuButton<int>(
            itemBuilder: (ctx) => [
              PopupMenuItem(value: 1, child: Text(tr('More'))),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.result.imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 220,
                color: cs.surfaceContainerHighest,
                child: kIsWeb
                    ? Image.network(widget.result.imagePath!, fit: BoxFit.cover)
                    : Image.file(
                        File(widget.result.imagePath!),
                        fit: BoxFit.cover,
                      ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            widget.result.title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _StatusChip(status: widget.result.status),
              const SizedBox(width: 12),
              Text(
                '${tr('Confidence:')} ${widget.result.confidence}%',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Show user-friendly fallback message if all detection failed
          if (widget.result.meta?['detection_method'] == 'Fallback' &&
              widget.result.meta?['user_message'] != null)
            _FallbackMessageCard(
              message: widget.result.meta!['user_message'] as String,
            ),

          // Show AI analysis results (Gemini Vision or ChatGPT)
          if (widget.result.meta?['detection_method'] == 'Gemini Vision' ||
              widget.result.meta?['detection_method'] == 'ChatGPT Vision')
            _AIAnalysisCard(meta: widget.result.meta!),

          // Show AI Recommendations from Gemini (TFLite + Gemini flow)
          if ((widget.result.meta?['provider'] as String?)?.contains(
                'gemini',
              ) ==
              true)
            _GeminiRecommendationCard(meta: widget.result.meta!),

          // Only show default treatment if no AI analysis available
          if (widget.result.meta?['detection_method'] != 'Fallback' &&
              widget.result.meta?['detection_method'] != 'Gemini Vision' &&
              widget.result.meta?['detection_method'] != 'ChatGPT Vision' &&
              widget.result.meta?['provider'] != 'tflite+gemini') ...[
            const SizedBox(height: 16),
            _TreatmentAndInstructions(title: widget.result.title),
          ],

          // Don't show survey for fallback cases
          if (widget.result.meta?['detection_method'] != 'Fallback') ...[
            const SizedBox(height: 16),
            _SurveySection(),
          ],

          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(tr('Saved to your diagnoses'))),
                );
              },
              child: Text(
                widget.result.meta?['detection_method'] == 'Fallback'
                    ? tr('Contact Support')
                    : tr('Save to your diagnoses'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(padding: const EdgeInsets.all(16.0), child: child),
    );
  }
}

// --- Treatments and Application instructions ---

class _TreatmentAndInstructions extends StatefulWidget {
  final String title;
  const _TreatmentAndInstructions({required this.title});
  @override
  State<_TreatmentAndInstructions> createState() =>
      _TreatmentAndInstructionsState();
}

class _TreatmentAndInstructionsState extends State<_TreatmentAndInstructions>
    with TranslationMixin {
  String _crop = 'Tomato';
  final TextEditingController _search = TextEditingController();
  final TextEditingController _area = TextEditingController(text: '1'); // acres
  final TextEditingController _rate = TextEditingController(
    text: '200',
  ); // ml/acre
  final TextEditingController _dilution = TextEditingController(
    text: '2',
  ); // ml/L

  @override
  void dispose() {
    _search.dispose();
    _area.dispose();
    _rate.dispose();
    _dilution.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final products = <_ProductCardData>[
      _ProductCardData('Blitox', 'Tata India Pvt. Ltd.', 103),
      _ProductCardData('TAQAT', 'Rallis India Ltd.', 375),
      _ProductCardData('SPECTRA', 'Nippon India Ltd.', 58),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Recommended by AgroAI',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            TextButton(onPressed: () {}, child: const Text('View All')),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.info_outline, size: 18),
            const SizedBox(width: 6),
            Text(
              'Based on active ingredient and availability',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              'See product information on',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(width: 8),
            _CropPill(
              value: _crop,
              onChanged: (v) => setState(() => _crop = v),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _ProductCard(data: products[i]),
          ),
        ),
        const SizedBox(height: 12),
        _WarningBanner(
          text: tr('Select and apply ONLY ONE of the products to your crops.'),
        ),
        const SizedBox(height: 12),
        _InfoPanel(
          title: tr(
            'Product recommendations are based on the following active ingredients:',
          ),
          bullets: [
            tr('Copper Oxychloride 50.0% WP'),
            tr('Captan 70.0%, Hexaconazole 5.0% WP'),
            tr(
              'Streptomycin Sulfate 90.0%, Tetracycline hydrochloride 10.0% SP',
            ),
          ],
        ),

        const SizedBox(height: 16),
        Row(
          children: [
            _StepCircle(n: 3, color: cs.primary),
            const SizedBox(width: 8),
            Text(
              tr('Application instructions'),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          tr('Find out how to use your plant medicine'),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Dosage calculator'),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Text(
                tr('Which product do you have?'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: tr('Search product or active ingredient'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 420;
                  if (isNarrow) {
                    return Column(
                      children: [
                        TextField(
                          controller: _area,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Area (acres)'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _rate,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Recommended rate (ml/acre)'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _area,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Area (acres)'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _rate,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Recommended rate (ml/acre)'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _dilution,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr('Dilution (ml per liter of water)'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showDosage(
                    context,
                    _search.text.trim().isEmpty
                        ? tr('Selected product')
                        : _search.text.trim(),
                  ),
                  icon: const Icon(Icons.calculate_outlined),
                  label: Text(tr('Calculate dosage')),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr(
                  'Get the exact dosage, dilution, application frequency, and pre-harvest interval for your plot.',
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).hintColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDosage(BuildContext context, String product) {
    double parse(TextEditingController c, double fallback) {
      final v = double.tryParse(c.text.trim());
      return (v == null || v <= 0) ? fallback : v;
    }

    final acres = parse(_area, 1);
    final rate = parse(_rate, 200); // ml per acre
    final dilution = parse(_dilution, 2); // ml per liter
    final totalMl = acres * rate;
    final waterL = totalMl / dilution;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dosage for $product',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(' Area: ${acres.toStringAsFixed(2)} acres'),
            Text(' Recommended rate: ${rate.toStringAsFixed(0)} ml/acre'),
            Text(
              ' Dilution: ${dilution.toStringAsFixed(1)} ml per liter of water',
            ),
            const SizedBox(height: 8),
            Text(
              'Total product: ${totalMl.toStringAsFixed(0)} ml',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Water required: ${waterL.toStringAsFixed(0)} liters',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(' Application: Foliar spray, every 710 days'),
            const Text(' PHI: 7 days'),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductCardData {
  final String name;
  final String company;
  final int likes;
  const _ProductCardData(this.name, this.company, this.likes);
}

class _ProductCard extends StatefulWidget {
  final _ProductCardData data;
  const _ProductCard({required this.data});

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 200,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: const Center(
                    child: Icon(Icons.medication_outlined, size: 40),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tr(widget.data.name),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                '${tr('by')} ${tr(widget.data.company)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.thumb_up_alt_outlined, size: 16),
                  const SizedBox(width: 4),
                  Text('${widget.data.likes}'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  final String text;
  const _WarningBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.orange),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final String title;
  final List<String> bullets;
  const _InfoPanel({required this.title, required this.bullets});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.scatter_plot, color: cs.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final b in bullets) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(' '),
                Expanded(child: Text(b)),
              ],
            ),
            const SizedBox(height: 4),
          ],
        ],
      ),
    );
  }
}

class _CropPill extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _CropPill({required this.value, required this.onChanged});

  @override
  State<_CropPill> createState() => _CropPillState();
}

class _CropPillState extends State<_CropPill> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final options = [tr('Tomato'), tr('Onion'), tr('Cotton'), tr('Wheat')];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(' '),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: widget.value,
              items: [
                for (final o in options)
                  DropdownMenuItem(value: o, child: Text(o)),
              ],
              onChanged: (v) => v == null ? null : widget.onChanged(v),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepCircle extends StatelessWidget {
  final int n;
  final Color color;
  const _StepCircle({required this.n, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          '$n',
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _SurveySection extends StatefulWidget {
  @override
  State<_SurveySection> createState() => _SurveySectionState();
}

class _SurveySectionState extends State<_SurveySection> with TranslationMixin {
  int? _selected;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final opts = [
      tr('The field looks completely healthy - no visible symptoms.'),
      tr('Only a few individual plants are affected here and there.'),
      tr('Some areas of the field show symptoms (less than 50% of the field).'),
      tr('Half of the field shows symptoms - every second crop is affected.'),
      tr('Most of the field is affected (more than 50% of the crops)'),
      tr('Whole field is affected (every crop has symptoms)'),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StepCircle(n: 4, color: cs.primary),
              const SizedBox(width: 8),
              Text(
                tr('Survey'),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              'Answering the following questions will help us build a better service for you. Thank you!',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            tr(
              'How much of your crop looks damaged or has symptoms right now?',
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < opts.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _selected = i),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: _selected == i ? cs.primary : cs.outlineVariant,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selected == i
                                ? cs.primary
                                : cs.outlineVariant,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _selected == i
                                  ? cs.primary
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(opts[i])),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(tr('How useful did you find this diagnosis?')),
          const SizedBox(height: 6),
          Row(
            children: const [
              Icon(Icons.sentiment_very_dissatisfied, color: Colors.orange),
              SizedBox(width: 8),
              Icon(Icons.sentiment_neutral, color: Colors.orange),
              SizedBox(width: 8),
              Icon(Icons.sentiment_satisfied_alt, color: Colors.orange),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatefulWidget {
  final DetectionStatus status;
  const _StatusChip({required this.status});

  @override
  State<_StatusChip> createState() => _StatusChipState();
}

class _StatusChipState extends State<_StatusChip> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String text;
    switch (widget.status) {
      case DetectionStatus.treated:
        bg = Colors.green.shade100;
        fg = Colors.green.shade800;
        text = tr('Treated');
        break;
      case DetectionStatus.underTreatment:
        bg = Colors.grey.shade200;
        fg = Colors.grey.shade800;
        text = tr('Under Treatment');
        break;
      case DetectionStatus.detected:
        bg = Colors.red.shade100;
        fg = Colors.red.shade800;
        text = tr('Detected');
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
}

/// Gemini AI Recommendation Card
/// Displays intelligent treatment or maintenance recommendations
class _GeminiRecommendationCard extends StatefulWidget {
  final Map<String, dynamic> meta;
  const _GeminiRecommendationCard({required this.meta});

  @override
  State<_GeminiRecommendationCard> createState() =>
      _GeminiRecommendationCardState();
}

class _GeminiRecommendationCardState extends State<_GeminiRecommendationCard>
    with TranslationMixin {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5); // Slower for better understanding
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setCompletionHandler(() {
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    });
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _toggleSpeech(String text) async {
    if (_isSpeaking) {
      await _flutterTts.stop();
      setState(() => _isSpeaking = false);
    } else {
      // Clean text for speech (remove markdown and special characters)
      final cleanText = text
          .replaceAll('**', '')
          .replaceAll('*', '')
          .replaceAll('#', '')
          .replaceAll('_', ' ');

      setState(() => _isSpeaking = true);
      await _flutterTts.speak(cleanText);
    }
  }

  /// Parse text into structured sections with emojis
  List<Map<String, dynamic>> _parseIntoSections(String text) {
    final sections = <Map<String, dynamic>>[];
    final lines = text.split('\n');
    String? currentSection;
    List<String> currentItems = [];

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      // Check for section headers
      if (line.contains(':') &&
          !line.startsWith('*') &&
          !line.startsWith('-')) {
        // Save previous section
        if (currentSection != null && currentItems.isNotEmpty) {
          sections.add({
            'title': currentSection,
            'items': List<String>.from(currentItems),
          });
          currentItems.clear();
        }
        currentSection = line.replaceAll('**', '').trim();
      } else if (line.startsWith('*') || line.startsWith('-')) {
        // Bullet point item
        var item = line
            .replaceAll(RegExp(r'^[\*\-]\s*'), '')
            .replaceAll('**', '')
            .trim();
        if (item.isNotEmpty) currentItems.add(item);
      } else if (RegExp(r'^\d+\.').hasMatch(line)) {
        // Numbered item
        var item = line
            .replaceAll(RegExp(r'^\d+\.\s*'), '')
            .replaceAll('**', '')
            .trim();
        if (item.isNotEmpty) currentItems.add(item);
      }
    }

    // Add last section
    if (currentSection != null && currentItems.isNotEmpty) {
      sections.add({
        'title': currentSection,
        'items': List<String>.from(currentItems),
      });
    }

    return sections;
  }

  /// Get emoji for section title
  String _getEmojiForSection(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('symptom')) return '👀';
    if (lower.contains('treatment') || lower.contains('action')) return '💊';
    if (lower.contains('prevention')) return '🛡️';
    if (lower.contains('organic')) return '🌿';
    if (lower.contains('chemical')) return '⚗️';
    if (lower.contains('water')) return '💧';
    if (lower.contains('inspect')) return '🔍';
    if (lower.contains('spray') || lower.contains('apply')) return '💨';
    if (lower.contains('timeline') || lower.contains('schedule')) return '📅';
    if (lower.contains('cost') || lower.contains('price')) return '💰';
    return '📋';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final aiRecommendation = widget.meta['aiRecommendation'] as String? ?? '';
    final aiMeta =
        (widget.meta['aiMeta'] as Map?)?.cast<String, dynamic>() ?? {};
    final isHealthy = widget.meta['isHealthy'] as bool? ?? false;

    if (aiRecommendation.isEmpty) return const SizedBox.shrink();

    // Parse AI response for visual widgets
    final parsedData = AIResponseParser.parseResponse(aiRecommendation);

    // Parse text into sections for better display
    final sections = _parseIntoSections(aiRecommendation);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF00C2FF),
                          Color(0xFF7A3FFF),
                          Color(0xFFFF3BE0),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isHealthy
                              ? tr('AI Maintenance Guide')
                              : tr('AI Treatment Recommendations'),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          tr('Powered by Gemini AI'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: cs.primary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                  // Speaker/Sound icon for text-to-speech
                  IconButton(
                    onPressed: () => _toggleSpeech(aiRecommendation),
                    icon: Icon(
                      _isSpeaking ? Icons.stop_circle : Icons.volume_up,
                      color: _isSpeaking ? Colors.red : cs.primary,
                    ),
                    tooltip: _isSpeaking
                        ? tr('Stop reading')
                        : tr('Listen to recommendations'),
                    style: IconButton.styleFrom(
                      backgroundColor: cs.primaryContainer,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Display key metrics
              if (!isHealthy && aiMeta['severity'] != null) ...[
                Row(
                  children: [
                    _InfoChip(
                      icon: Icons.warning_amber_rounded,
                      label: tr('Severity'),
                      value: _capitalizeSeverity(aiMeta['severity'] as String),
                      color: _getSeverityColor(aiMeta['severity'] as String),
                    ),
                    const SizedBox(width: 8),
                    if (aiMeta['estimatedRecoveryDays'] != null)
                      _InfoChip(
                        icon: Icons.schedule,
                        label: tr('Recovery'),
                        value:
                            '${aiMeta['estimatedRecoveryDays']} ${tr('days')}',
                        color: cs.primary,
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              if (isHealthy && aiMeta['estimatedHarvestDays'] != null) ...[
                _InfoChip(
                  icon: Icons.calendar_today,
                  label: tr('Estimated Harvest'),
                  value: '${aiMeta['estimatedHarvestDays']} ${tr('days')}',
                  color: Colors.green,
                ),
                const SizedBox(height: 16),
              ],

              // Display formatted sections with emojis and bullet points
              ...sections.asMap().entries.map((entry) {
                final section = entry.value;
                final title = section['title'] as String;
                final items = section['items'] as List<String>;
                final emoji = _getEmojiForSection(title);
                final sectionText = '$title. ${items.join('. ')}';

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(emoji, style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            // Remove all markdown formatting
                            title.replaceAll('**', '').replaceAll('*', ''),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                        ),
                        // Individual speaker button for each section
                        IconButton(
                          onPressed: () => _toggleSpeech(sectionText),
                          icon: Icon(
                            _isSpeaking
                                ? Icons.volume_up
                                : Icons.volume_up_outlined,
                            size: 18,
                          ),
                          color: cs.primary,
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(8),
                          tooltip: 'Listen to this section',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(left: 32, bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '•',
                              style: TextStyle(
                                fontSize: 18,
                                color: cs.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                // Remove all markdown formatting
                                item.replaceAll('**', '').replaceAll('*', ''),
                                style: TextStyle(
                                  fontSize: 15,
                                  color: cs.onSurface,
                                  height: 1.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }),

              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isHealthy
                        ? [Colors.green.shade300, Colors.green.shade500]
                        : [Colors.orange.shade300, Colors.red.shade400],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: (isHealthy ? Colors.green : Colors.orange)
                          .withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          isHealthy ? Icons.check_circle : Icons.warning_amber,
                          color: Colors.white,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            isHealthy
                                ? '✅ Plant Healthy!'
                                : '⚠️ Treatment Needed',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _QuickStat(
                          icon: Icons.verified,
                          label: 'Confidence',
                          value: '${widget.meta['confidence'] as int? ?? 0}%',
                        ),
                        if (aiMeta['estimatedRecoveryDays'] != null)
                          _QuickStat(
                            icon: Icons.calendar_today,
                            label: 'Recovery',
                            value: '${aiMeta['estimatedRecoveryDays']}d',
                          ),
                        _QuickStat(
                          icon: Icons.eco,
                          label: 'Action',
                          value: isHealthy ? 'Maintain' : 'Treat',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Footer
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 14,
                    color: cs.primary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      tr(
                        '💬 AI-generated recommendations. Always consult local agricultural experts for critical decisions.',
                      ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.6),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Visual widgets based on parsed AI response (tips, timeline, cost cards)
        const SizedBox(height: 16),
        ...AIResponseWidgets.buildResponseWidgets(
          aiRecommendation,
          context,
          weatherData: parsedData['weather'],
          cropData: parsedData['crop'],
          pestData: parsedData['pest'],
          tipsData: parsedData['tips'],
          costData: parsedData['cost'],
          timelineData: parsedData['timeline'],
          comparisonData: parsedData['comparison'],
        ),
      ],
    );
  }

  String _capitalizeSeverity(String severity) {
    return severity[0].toUpperCase() + severity.substring(1);
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'severe':
        return Colors.red;
      case 'moderate':
        return Colors.orange;
      case 'mild':
        return Colors.yellow.shade700;
      default:
        return Colors.grey;
    }
  }
}

/// Info chip for displaying key metrics
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: color.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Fallback message card for when all detection methods fail
class _FallbackMessageCard extends StatefulWidget {
  final String message;
  const _FallbackMessageCard({required this.message});

  @override
  State<_FallbackMessageCard> createState() => _FallbackMessageCardState();
}

class _FallbackMessageCardState extends State<_FallbackMessageCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.support_agent, color: cs.primary, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  tr('Support Team Notified'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  cs.primaryContainer.withValues(alpha: 0.3),
                  cs.secondaryContainer.withValues(alpha: 0.3),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: cs.primary.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            child: Text(
              widget.message,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(height: 1.8, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 20, color: cs.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr(
                      'Our agricultural experts will review your image and contact you within 24 hours.',
                    ),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: cs.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// AI Analysis Card for Gemini Vision or ChatGPT results
class _AIAnalysisCard extends StatefulWidget {
  final Map<String, dynamic> meta;
  const _AIAnalysisCard({required this.meta});

  @override
  State<_AIAnalysisCard> createState() => _AIAnalysisCardState();
}

class _AIAnalysisCardState extends State<_AIAnalysisCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final detectionMethod = widget.meta['detection_method'] as String? ?? '';
    final plantName = widget.meta['plant_name'] as String? ?? '';
    final diseaseName = widget.meta['disease_name'] as String? ?? '';
    final symptoms = widget.meta['symptoms'] as String? ?? '';
    final treatment = widget.meta['treatment'] as String? ?? '';
    final prevention = widget.meta['prevention'] as String? ?? '';
    final recoveryDays = widget.meta['recovery_days'] as int? ?? 0;
    final fullAnalysis = widget.meta['full_analysis'] as String? ?? '';

    final isGemini = detectionMethod == 'Gemini Vision';
    final icon = isGemini ? Icons.auto_awesome : Icons.psychology;
    final gradient = isGemini
        ? const LinearGradient(
            colors: [Color(0xFF00C2FF), Color(0xFF7A3FFF), Color(0xFFFF3BE0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
            colors: [Color(0xFF10B981), Color(0xFF059669)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('AI Analysis Results'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${tr('Powered by')} $detectionMethod',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Plant & Disease Info
          if (plantName.isNotEmpty || diseaseName.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (plantName.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(Icons.eco, size: 18, color: cs.primary),
                        const SizedBox(width: 8),
                        Text(
                          'Plant: ',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Expanded(
                          child: Text(
                            plantName,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (diseaseName.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(Icons.medical_services, size: 18, color: cs.error),
                        const SizedBox(width: 8),
                        Text(
                          'Disease: ',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Expanded(
                          child: Text(
                            diseaseName,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: cs.error,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Recovery Timeline
          if (recoveryDays > 0) ...[
            _InfoChip(
              icon: Icons.schedule,
              label: tr('Expected Recovery'),
              value: '$recoveryDays ${tr('days')}',
              color: cs.primary,
            ),
            const SizedBox(height: 16),
          ],

          // Symptoms
          if (symptoms.isNotEmpty) ...[
            _SectionCard(
              icon: Icons.visibility,
              iconColor: Colors.orange,
              title: tr('Symptoms Observed'),
              content: symptoms,
            ),
            const SizedBox(height: 12),
          ],

          // Treatment
          if (treatment.isNotEmpty) ...[
            _SectionCard(
              icon: Icons.medication,
              iconColor: Colors.red,
              title: tr('Treatment Recommendations'),
              content: treatment,
            ),
            const SizedBox(height: 12),
          ],

          // Prevention
          if (prevention.isNotEmpty) ...[
            _SectionCard(
              icon: Icons.shield,
              iconColor: Colors.green,
              title: tr('Prevention Measures'),
              content: prevention,
            ),
            const SizedBox(height: 12),
          ],

          // Full Analysis (collapsible)
          if (fullAnalysis.isNotEmpty) ...[
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              leading: Icon(Icons.article, color: cs.primary),
              title: Text(
                tr('View Complete Analysis'),
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    // Remove markdown formatting
                    fullAnalysis.replaceAll('**', '').replaceAll('*', ''),
                    style: TextStyle(
                      fontSize: 15,
                      color: cs.onSurface,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Footer
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 14,
                color: cs.primary.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr(
                    'AI-powered analysis. Consult agricultural experts for critical decisions.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.6),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Section card for symptoms, treatment, prevention
class _SectionCard extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String content;

  const _SectionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.content,
  });

  @override
  State<_SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<_SectionCard> with TranslationMixin {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setCompletionHandler(() {
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    });
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _toggleSpeech() async {
    if (_isSpeaking) {
      await _flutterTts.stop();
      setState(() => _isSpeaking = false);
    } else {
      // Clean text for speech
      final cleanText = '${widget.title}. ${widget.content}'
          .replaceAll('**', '')
          .replaceAll('*', '')
          .replaceAll('#', '')
          .replaceAll('_', ' ');

      setState(() => _isSpeaking = true);
      await _flutterTts.speak(cleanText);
    }
  }

  List<String> _parseContentIntoBullets(String text) {
    final bullets = <String>[];
    final lines = text.split('\n');

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      // Remove markdown and bullet symbols
      line = line
          .replaceAll('**', '')
          .replaceAll('*', '')
          .replaceAll(RegExp(r'^[\*\-\•]\s*'), '')
          .replaceAll(RegExp(r'^\d+\.\s*'), '');

      if (line.isNotEmpty) {
        bullets.add(line);
      }
    }

    return bullets;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bullets = _parseContentIntoBullets(widget.content);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: widget.iconColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(widget.icon, size: 20, color: widget.iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: widget.iconColor,
                  ),
                ),
              ),
              // Speaker icon for TTS
              IconButton(
                onPressed: _toggleSpeech,
                icon: Icon(
                  _isSpeaking ? Icons.stop_circle : Icons.volume_up,
                  color: _isSpeaking ? Colors.red : widget.iconColor,
                  size: 20,
                ),
                tooltip: _isSpeaking ? tr('Stop reading') : tr('Listen'),
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Display as clean bullet points
          ...bullets.map(
            (bullet) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•',
                    style: TextStyle(
                      fontSize: 18,
                      color: widget.iconColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      bullet,
                      style: TextStyle(
                        fontSize: 15,
                        color: cs.onSurface,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick Stat Widget for Health Status
class _QuickStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _QuickStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }
}
