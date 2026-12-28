// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import '/app/app_routes.dart';
import '/services/translation/translation_mixin.dart';

import 'ai_disease_result_screen.dart';
import 'data/detection_result.dart';
import 'data/detection_service.dart';
import 'data/detection_storage.dart';
import 'inaturalist_nearby_screen.dart';
import '../../../services/identification/inaturalist_service.dart' as inat;
import '../../../services/identification/inaturalist_models.dart'
    as inat_models;

/// AI Disease/Pest Detection screen
/// - Pick image (camera/gallery)
/// - Preview + Analyze or Try Another
/// - Recent detections from local storage
class AiDiseaseDetectionScreen extends StatefulWidget {
  const AiDiseaseDetectionScreen({super.key});

  @override
  State<AiDiseaseDetectionScreen> createState() =>
      _AiDiseaseDetectionScreenState();
}

class _AiDiseaseDetectionScreenState extends State<AiDiseaseDetectionScreen>
    with TranslationMixin {
  XFile? _picked;
  bool _analyzing = false;
  String? _error;
  bool _enableINat = false;
  String? _inatToken;

  final _picker = ImagePicker();
  final _service = DetectionService();
  final _storage = DetectionStorage();

  List<DetectionResult> _recent = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _loadINatSettings();
    _preloadAIDiseaseDetectionTranslations();
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays >= 7) {
      final weeks = (diff.inDays / 7).floor();
      return '$weeks ${weeks > 1 ? tr('weeks') : tr('week')} ${tr('ago')}';
    }
    if (diff.inDays >= 1) {
      return '${diff.inDays} ${diff.inDays > 1 ? tr('days') : tr('day')} ${tr('ago')}';
    }
    if (diff.inHours >= 1) {
      return '${diff.inHours} ${diff.inHours > 1 ? tr('hours') : tr('hour')} ${tr('ago')}';
    }
    if (diff.inMinutes >= 1) return '${diff.inMinutes} ${tr('min')}';
    return tr('just now');
  }

  /// Preload all translations for AI disease detection screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadAIDiseaseDetectionTranslations() {
    // Screen title and navigation
    tr('AI Disease Detection');
    tr('AI Plant Disease Detection');
    tr('Disease Detection');
    tr('Plant Doctor');
    tr('Detection');
    tr('Analysis');

    // Action buttons
    tr('Clear history');
    tr('Clear history?');
    tr('This will remove all recent detections on this device.');
    tr('Clear');
    tr('Cancel');
    tr('Delete');
    tr('Remove');
    tr('Tips');
    tr('Help');

    // Upload section
    tr('Upload Plant Image for Analysis');
    tr('Our AI can detect 50+ common pests and diseases with 90%+ accuracy');
    tr('Upload image for analysis');
    tr('Select plant photo');
    tr('Choose image');

    // Image picker options
    tr('Take Photo');
    tr('Capture image directly with your camera for instant analysis');
    tr('Upload Image');
    tr('Select image from your device gallery or files');
    tr('Camera');
    tr('Gallery');
    tr('Files');
    tr('Choose from');

    // Analysis actions
    tr('Analyze Image');
    tr('Try Another');
    tr('Try with iNaturalist');
    tr('Analyze');
    tr('Detect');
    tr('Scan');
    tr('Process');
    tr('Retry');

    // iNaturalist integration
    tr(
      'Nearby Species (iNaturalist) — Explore recent local observations of pests and beneficial insects.',
    );
    tr('Open');
    tr('iNaturalist suggestions');
    tr('No suggestions returned.');
    tr('iNaturalist CV failed:');
    tr('iNaturalist');
    tr('Species');
    tr('Observations');
    tr('Nearby');
    tr('Local');

    // Recent Detections section
    tr('Recent Detections');
    tr('No detections yet. Analyze an image to get started.');
    tr('History');
    tr('Past detections');
    tr('Previous scans');
    tr('Recent scans');

    // Info cards
    tr('Advanced Detection');
    tr(
      'AI identifies 50+ pests and diseases with 90%+ accuracy using deep learning',
    );
    tr('Organic Solutions');
    tr(
      'Get natural, organic treatment recommendations for sustainable farming',
    );
    tr('Track Progress');
    tr('Monitor treatment effectiveness and get follow-up recommendations');

    // Status labels
    tr('Treated');
    tr('Under Treatment');
    tr('Detected');
    tr('Pending');
    tr('Resolved');
    tr('Active');
    tr('Completed');

    // Diagnose tips dialog
    tr('Diagnose Tips');
    tr('Got it');
    tr('Tips');
    tr('Instructions');
    tr('Guidelines');
    tr('How to use');

    // Low confidence dialog
    tr('Hmm, I\'m Not Sure 🤔');
    tr('I couldn\'t confidently identify this plant or disease');
    tr('Tips for Better Results:');
    tr('📸 Take a clearer, well-lit photo');
    tr('🔍 Focus on the affected area');
    tr('🌿 Capture the whole leaf/plant');
    tr('☀️ Use natural daylight');
    tr('📏 Get closer to the plant');
    tr('Ask AI');
    tr('Try Again');
    tr('Not sure');
    tr('Low confidence');
    tr('Better photo needed');

    // Diagnose tips content
    tr(
      '1. Get close to the crop and make sure to fit the crop damage within the frame.',
    );
    tr('2. Make sure the camera is properly focused on the crop damage.');
    tr(
      '3. Make sure the crop is clearly visible and it\'s not too dark or bright.',
    );
    tr('Get close to crop');
    tr('Focus properly');
    tr('Good lighting');
    tr('Clear visibility');

    // Error messages
    tr('Failed to pick image');
    tr('Failed to analyze image');
    tr('Failed to analyze image:');
    tr('Location services are disabled.');
    tr('Location permission denied.');
    tr('Location permission permanently denied. Enable in Settings.');
    tr('Failed to open iNaturalist');
    tr('Failed to open iNaturalist:');
    tr('Error');
    tr('Failed');
    tr('Not available');

    // Confidence and accuracy
    tr('confidence');
    tr('accuracy');
    tr('certainty');
    tr('probability');

    // Time indicators
    tr('week');
    tr('weeks');
    tr('day');
    tr('days');
    tr('hour');
    tr('hours');
    tr('min');
    tr('just now');
    tr('ago');

    // Detection features
    tr('50+ pests and diseases');
    tr('90%+ accuracy');
    tr('Deep learning');
    tr('AI powered');
    tr('Instant analysis');
    tr('Natural recommendations');
    tr('Treatment tracking');

    // Plant health terms
    tr('Pest');
    tr('Disease');
    tr('Damage');
    tr('Infection');
    tr('Symptom');
    tr('Healthy');
    tr('Affected');
    tr('Leaf');
    tr('Plant');
    tr('Crop');

    // Treatment terms
    tr('Treatment');
    tr('Remedy');
    tr('Solution');
    tr('Control');
    tr('Prevention');
    tr('Management');
    tr('Organic');
    tr('Natural');
    tr('Chemical');

    // Action verbs
    tr('Identify');
    tr('Detect');
    tr('Diagnose');
    tr('Analyze');
    tr('Scan');
    tr('Check');
    tr('Inspect');
    tr('Monitor');
    tr('Track');

    // Results and recommendations
    tr('Result');
    tr('Results');
    tr('Recommendation');
    tr('Recommendations');
    tr('Suggestion');
    tr('Suggestions');
    tr('Advice');
    tr('Guidance');

    // Quality terms
    tr('High quality');
    tr('Good quality');
    tr('Poor quality');
    tr('Clear');
    tr('Blurry');
    tr('Dark');
    tr('Bright');
    tr('Focused');

    // Interface elements
    tr('View');
    tr('Details');
    tr('More');
    tr('Less');
    tr('Show');
    tr('Hide');
    tr('Expand');
    tr('Collapse');

    // Status messages
    tr('Loading...');
    tr('Processing...');
    tr('Analyzing...');
    tr('Please wait');
    tr('Success');
    tr('Complete');
    tr('Done');
    tr('Ready');

    // Location and map
    tr('Location');
    tr('Map');
    tr('Area');
    tr('Region');
    tr('Nearby');
    tr('Local');
    tr('Distance');

    // Additional features
    tr('Share');
    tr('Save');
    tr('Export');
    tr('Report');
    tr('Feedback');
    tr('Settings');
    tr('Info');
    tr('About');

    debugPrint('✅ AI Disease Detection Screen: All translations preloaded');
  }

  Future<void> _loadHistory() async {
    final list = await _storage.load();
    if (mounted) setState(() => _recent = list);
  }

  Future<void> _loadINatSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _enableINat = prefs.getBool('settings.ai.enableINatCv') ?? false;
      _inatToken = prefs.getString('settings.ai.inatToken');
    });
  }

  Future<void> _pickFrom(ImageSource source) async {
    try {
      if (source == ImageSource.camera) {
        final res = await Navigator.of(
          context,
        ).pushNamed(AppRoutes.aiDiseaseCamera);
        if (res is XFile) setState(() => _picked = res);
        return;
      }
      final result = await _picker.pickImage(source: source, imageQuality: 85);
      if (result != null) setState(() => _picked = result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${tr('Failed to pick image')}: $e')),
      );
    }
  }

  Future<void> _analyze() async {
    if (_picked == null) return;
    setState(() {
      _analyzing = true;
      _error = null;
    });
    try {
      final result = await _service.analyze(_picked!.path);

      // Check if confidence is too low (below 30%)
      if (result.confidence < 30) {
        if (!mounted) return;
        setState(() => _analyzing = false);

        // Show user-friendly dialog for low confidence
        await _showLowConfidenceDialog(result);
        return;
      }

      await _storage.append(result);
      await _loadHistory();
      if (!mounted) return;
      setState(() => _analyzing = false);
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AiDiseaseResultScreen(result: result),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _error = 'Failed to analyze image: $e';
      });
    }
  }

  Future<void> _openNearbySpecies() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Location services are disabled.'))),
        );
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('Location permission denied.'))),
          );
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Location permission permanently denied. Enable in Settings.'),
            ),
          ),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => INatNearbyScreen(
            latitude: pos.latitude,
            longitude: pos.longitude,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${tr('Failed to open iNaturalist')}: $e')),
      );
    }
  }

  Future<void> _showLowConfidenceDialog(DetectionResult result) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final cs = Theme.of(context).colorScheme;
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.help_outline,
                    size: 64,
                    color: Colors.orange.shade700,
                  ),
                ),

                const SizedBox(height: 24),

                // Title
                Text(
                  tr('Hmm, I\'m Not Sure 🤔'),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 12),

                // Message
                Text(
                  '${tr('I couldn\'t confidently identify this plant or disease')} (${result.confidence}% confidence).',
                  style: TextStyle(
                    fontSize: 15,
                    color: cs.onSurfaceVariant,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 20),

                // Tips section
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.lightbulb,
                            size: 20,
                            color: Colors.blue.shade700,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            tr('Tips for Better Results:'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildTipItem('📸 Take a clearer, well-lit photo'),
                      _buildTipItem('🔍 Focus on the affected area'),
                      _buildTipItem('🌿 Capture the whole leaf/plant'),
                      _buildTipItem('☀️ Use natural daylight'),
                      _buildTipItem('📏 Get closer to the plant'),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          setState(() => _picked = null);
                        },
                        icon: const Icon(Icons.camera_alt),
                        label: Text(tr('Try Again')),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          Navigator.pop(context);
                          // Ask AgroAI for help
                          Navigator.of(context).pushNamed('/chatbot');
                        },
                        icon: const Icon(Icons.chat),
                        label: Text(tr('Ask AI')),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTipItem(String tip) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.blue.shade700,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(tip, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isEmpty = _picked == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('AI Plant Disease Detection')),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
        actions: [
          if (_recent.isNotEmpty)
            IconButton(
              tooltip: tr('Clear history'),
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(tr('Clear history?')),
                    content: Text(
                      tr(
                        'This will remove all recent detections on this device.',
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
                if (confirm == true) {
                  await DetectionStorage().saveAll(const []);
                  await _loadHistory();
                }
              },
            ),
          IconButton(
            tooltip: 'Tips',
            icon: const Icon(Icons.help_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(tr('Diagnose Tips')),
                  content: Text(
                    '${tr('1. Get close to the crop and make sure to fit the crop damage within the frame.')}\n\n'
                    '${tr('2. Make sure the camera is properly focused on the crop damage.')}\n\n'
                    '${tr('3. Make sure the crop is clearly visible and it\'s not too dark or bright.')}',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(tr('Got it')),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.photo_camera_outlined, color: cs.primary),
                    const SizedBox(width: 8),
                    Text(
                      tr('Upload Plant Image for Analysis'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Our AI can detect 50+ common pests and diseases with 90%+ accuracy',
                  ),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 16),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_error!)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (isEmpty)
                  _EmptyPickers(
                    onCamera: () => _pickFrom(ImageSource.camera),
                    onGallery: () => _pickFrom(ImageSource.gallery),
                  )
                else
                  _PreviewPanel(
                    file: _picked!,
                    onAnalyze: _analyze,
                    analyzing: _analyzing,
                    onReset: () => setState(() => _picked = null),
                    showINat: _enableINat,
                    inatToken: _inatToken,
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          _SectionCard(
            child: Row(
              children: [
                const Icon(Icons.bug_report_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr(
                      'Nearby Species (iNaturalist) — Explore recent local observations of pests and beneficial insects.',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _openNearbySpecies,
                  icon: const Icon(Icons.map_outlined),
                  label: Text(tr('Open')),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Text(
            tr('Recent Detections'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _SectionCard(
            padding: EdgeInsets.zero,
            child: _recent.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      tr('No detections yet. Analyze an image to get started.'),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _recent.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = _recent[index];
                      return ListTile(
                        leading: Icon(
                          Icons.pest_control_rodent_outlined,
                          color: cs.primary,
                        ),
                        title: Text(item.title),
                        subtitle: Text(_formatTimeAgo(item.timestamp)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _StatusChip(status: _mapStatus(item.status)),
                            const SizedBox(width: 8),
                            Text(
                              '${item.confidence}%',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  AiDiseaseResultScreen(result: item),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),

          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _InfoCard(
                icon: Icons.visibility_outlined,
                title: tr('Advanced Detection'),
                text: tr(
                  'AI identifies 50+ pests and diseases with 90%+ accuracy using deep learning',
                ),
              ),
              _InfoCard(
                icon: Icons.eco_outlined,
                title: tr('Organic Solutions'),
                text: tr(
                  'Get natural, organic treatment recommendations for sustainable farming',
                ),
              ),
              _InfoCard(
                icon: Icons.trending_up_outlined,
                title: tr('Track Progress'),
                text: tr(
                  'Monitor treatment effectiveness and get follow-up recommendations',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyPickers extends StatefulWidget {
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  const _EmptyPickers({required this.onCamera, required this.onGallery});

  @override
  State<_EmptyPickers> createState() => _EmptyPickersState();
}

class _EmptyPickersState extends State<_EmptyPickers> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 380;
              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PickTile(
                      icon: Icons.photo_camera_outlined,
                      title: tr('Take Photo'),
                      subtitle: tr(
                        'Capture image directly with your camera for instant analysis',
                      ),
                      borderColor: cs.primary,
                      onTap: widget.onCamera,
                    ),
                    const SizedBox(height: 12),
                    _PickTile(
                      icon: Icons.file_upload_outlined,
                      title: tr('Upload Image'),
                      subtitle: tr(
                        'Select image from your device gallery or files',
                      ),
                      borderColor: cs.primary,
                      onTap: widget.onGallery,
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: _PickTile(
                      icon: Icons.photo_camera_outlined,
                      title: tr('Take Photo'),
                      subtitle: tr(
                        'Capture image directly with your camera for instant analysis',
                      ),
                      borderColor: cs.primary,
                      onTap: widget.onCamera,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PickTile(
                      icon: Icons.file_upload_outlined,
                      title: tr('Upload Image'),
                      subtitle: tr(
                        'Select image from your device gallery or files',
                      ),
                      borderColor: cs.primary,
                      onTap: widget.onGallery,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PickTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color borderColor;
  final VoidCallback onTap;
  const _PickTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return InkWell(
      onTap: onTap,
      borderRadius: radius,
      child: Container(
        height: 150,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: borderColor.withValues(alpha: 0.5),
            width: 1.4,
          ),
          color: Theme.of(context).colorScheme.surface,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 36, color: borderColor),
            const SizedBox(height: 8),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).textTheme.bodySmall?.color?.withValues(alpha: 0.8),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              softWrap: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewPanel extends StatefulWidget {
  final XFile file;
  final bool analyzing;
  final VoidCallback onAnalyze;
  final VoidCallback onReset;
  final bool showINat;
  final String? inatToken;

  const _PreviewPanel({
    required this.file,
    required this.onAnalyze,
    required this.onReset,
    required this.analyzing,
    required this.showINat,
    required this.inatToken,
  });

  @override
  State<_PreviewPanel> createState() => _PreviewPanelState();
}

class _PreviewPanelState extends State<_PreviewPanel> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    final imageWidget = kIsWeb
        ? Image.network(widget.file.path, height: 160, fit: BoxFit.cover)
        : Image.file(File(widget.file.path), height: 160, fit: BoxFit.cover);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: radius,
          child: Container(
            height: 160,
            width: double.infinity,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: imageWidget,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: widget.analyzing ? null : widget.onAnalyze,
                icon: widget.analyzing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(tr('Analyze Image')),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: widget.analyzing ? null : widget.onReset,
              icon: const Icon(Icons.refresh),
              label: Text(tr('Try Another')),
            ),
            if (widget.showINat) ...[
              const SizedBox(width: 12),
              _INatButton(file: widget.file, token: widget.inatToken),
            ],
          ],
        ),
      ],
    );
  }
}

class _INatButton extends StatefulWidget {
  final XFile file;
  final String? token;
  const _INatButton({required this.file, this.token});
  @override
  State<_INatButton> createState() => _INatButtonState();
}

class _INatButtonState extends State<_INatButton> with TranslationMixin {
  bool _busy = false;
  List<inat_models.INatTaxon> _results = const [];

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _results = const [];
    });
    try {
      final bytes = await widget.file.readAsBytes();
      final svc = inat.INaturalistService();
      final items = await svc.identifyImageBytes(bytes, token: widget.token);
      if (!mounted) return;
      setState(() {
        _results = items;
        _busy = false;
      });
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr('iNaturalist suggestions')),
          content: _results.isEmpty
              ? Text(tr('No suggestions returned.'))
              : SizedBox(
                  width: 360,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemBuilder: (_, i) {
                      final t = _results[i];
                      return ListTile(
                        title: Text(t.commonName ?? t.name),
                        subtitle: Text(t.name),
                        trailing: IconButton(
                          icon: const Icon(Icons.open_in_new),
                          onPressed: () {
                            final url = inat.INaturalistService.taxonWebUrl(
                              t.id,
                            );
                            launchUrl(
                              Uri.parse(url),
                              mode: LaunchMode.externalApplication,
                            );
                          },
                        ),
                      );
                    },
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemCount: _results.length,
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr('Close')),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${tr('iNaturalist CV failed:')} $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: _busy ? null : _run,
      icon: _busy
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.nature_outlined),
      label: Text(tr('Try with iNaturalist')),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const _SectionCard({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        // Target 3 per row on wide, 2 on medium, 1 on very narrow
        double target;
        if (maxW >= 1000) {
          target = (maxW - 24) / 3;
        } else if (maxW >= 600) {
          target = (maxW - 12) / 2;
        } else {
          target = maxW; // full width
        }
        final cardW = target.clamp(220.0, maxW);
        return SizedBox(
          width: cardW,
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(text, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusChip extends StatefulWidget {
  final _DetectionStatus status;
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
      case _DetectionStatus.treated:
        bg = Colors.green.shade100;
        fg = Colors.green.shade800;
        text = tr('Treated');
        break;
      case _DetectionStatus.underTreatment:
        bg = Colors.grey.shade200;
        fg = Colors.grey.shade800;
        text = tr('Under Treatment');
        break;
      case _DetectionStatus.detected:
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

enum _DetectionStatus { treated, underTreatment, detected }

// Map model status to UI status chip
_DetectionStatus _mapStatus(DetectionStatus s) => switch (s) {
  DetectionStatus.treated => _DetectionStatus.treated,
  DetectionStatus.underTreatment => _DetectionStatus.underTreatment,
  DetectionStatus.detected => _DetectionStatus.detected,
};
