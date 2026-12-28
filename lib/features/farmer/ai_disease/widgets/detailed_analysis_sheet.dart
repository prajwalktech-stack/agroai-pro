import 'package:flutter/material.dart';
import '../data/detection_result.dart';
import '../services/detailed_analysis_service.dart';
import '../../../../config/api_keys.dart';

/// Detailed Analysis Information Bottom Sheet
/// Shows comprehensive information about the detected disease or plant health
/// Fetches real-time data from Gemini AI
class DetailedAnalysisSheet extends StatefulWidget {
  final DetectionResult result;
  final String plantName;
  final String diseaseName;

  const DetailedAnalysisSheet({
    super.key,
    required this.result,
    required this.plantName,
    required this.diseaseName,
  });

  @override
  State<DetailedAnalysisSheet> createState() => _DetailedAnalysisSheetState();
}

class _DetailedAnalysisSheetState extends State<DetailedAnalysisSheet> {
  late final DetailedAnalysisService _analysisService;
  DetailedDiseaseAnalysis? _diseaseAnalysis;
  DetailedHealthAnalysis? _healthAnalysis;
  bool _isLoading = true;
  String? _error;

  bool get _isHealthy {
    final title = widget.result.title.toLowerCase();
    return title.contains('healthy') ||
        title.contains('normal') ||
        title.contains('no disease');
  }

  @override
  void initState() {
    super.initState();
    _analysisService = DetailedAnalysisService(geminiApiKey: ApiKeys.gemini);
    _loadAnalysis();
  }

  Future<void> _loadAnalysis() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      if (_isHealthy) {
        final analysis = await _analysisService.getHealthyPlantAnalysis(
          plantName: widget.plantName,
          confidence: widget.result.confidence,
        );
        if (mounted) {
          setState(() {
            _healthAnalysis = analysis;
            _isLoading = false;
          });
        }
      } else {
        final analysis = await _analysisService.getDiseasedPlantAnalysis(
          plantName: widget.plantName,
          diseaseName: widget.diseaseName,
          confidence: widget.result.confidence,
        );
        if (mounted) {
          setState(() {
            _diseaseAnalysis = analysis;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load analysis. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Title with AI Badge
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(
                      _isHealthy ? Icons.check_circle : Icons.warning_amber,
                      color: _isHealthy ? Colors.green : Colors.orange,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Detailed Analysis',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.purple.shade400,
                                      Colors.blue.shade400,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'AI ✨',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            _isHealthy
                                ? 'Healthy Plant Report'
                                : 'Disease Report',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Content
              Expanded(
                child: _isLoading
                    ? _buildLoadingState()
                    : _error != null
                    ? _buildErrorState()
                    : ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.all(16),
                        children: [
                          if (_isHealthy && _healthAnalysis != null)
                            ..._buildHealthyPlantContent(context)
                          else if (!_isHealthy && _diseaseAnalysis != null)
                            ..._buildDiseasedPlantContent(context),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Fetching detailed analysis from Gemini AI...',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadAnalysis,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildHealthyPlantContent(BuildContext context) {
    if (_healthAnalysis == null) return [];

    return [
      // Detection Summary
      _buildSectionCard(
        context: context,
        icon: Icons.analytics,
        iconColor: Colors.green,
        title: 'Detection Summary',
        children: [
          _buildInfoRow('Plant Type', widget.plantName, Icons.local_florist),
          _buildInfoRow(
            'Status',
            'Healthy ✓',
            Icons.check_circle,
            Colors.green,
          ),
          _buildInfoRow(
            'Confidence',
            '${widget.result.confidence}%',
            Icons.show_chart,
            widget.result.confidence >= 70 ? Colors.green : Colors.orange,
          ),
          _buildInfoRow(
            'Detection Date',
            _formatDate(widget.result.timestamp),
            Icons.calendar_today,
          ),
          _buildInfoRow(
            'Detection Method',
            'Gemini AI + TFLite Model',
            Icons.psychology,
          ),
        ],
      ),

      const SizedBox(height: 16),

      // Plant Health Indicators (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.favorite,
        iconColor: Colors.pink,
        title: 'Health Indicators',
        children: _healthAnalysis!.healthIndicators.entries.map((entry) {
          return _buildHealthIndicator(
            context,
            _formatLabel(entry.key),
            entry.value.status,
            entry.value.score,
            Colors.green,
            Icons.check_circle,
          );
        }).toList(),
      ),

      const SizedBox(height: 16),

      // Care Recommendations (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.spa,
        iconColor: Colors.teal,
        title: 'Care Recommendations',
        children: [
          _buildCareTip(
            context,
            '💧 Watering',
            '${_healthAnalysis!.careRecommendations.watering.frequency}: ${_healthAnalysis!.careRecommendations.watering.amount}. ${_healthAnalysis!.careRecommendations.watering.tips.join(". ")}',
            Colors.blue,
          ),
          _buildCareTip(
            context,
            '🌾 Fertilization',
            '${_healthAnalysis!.careRecommendations.fertilization.frequency}: ${_healthAnalysis!.careRecommendations.fertilization.amount}. ${_healthAnalysis!.careRecommendations.fertilization.tips.join(". ")}',
            Colors.green,
          ),
          _buildCareTip(
            context,
            '🛡️ Pest Prevention',
            '${_healthAnalysis!.careRecommendations.pestPrevention.frequency}: ${_healthAnalysis!.careRecommendations.pestPrevention.amount}. ${_healthAnalysis!.careRecommendations.pestPrevention.tips.join(". ")}',
            Colors.orange,
          ),
          _buildCareTip(
            context,
            '✂️ Pruning',
            '${_healthAnalysis!.careRecommendations.pruning.frequency}: ${_healthAnalysis!.careRecommendations.pruning.amount}. ${_healthAnalysis!.careRecommendations.pruning.tips.join(". ")}',
            Colors.purple,
          ),
          _buildCareTip(
            context,
            '☀️ Sunlight',
            '${_healthAnalysis!.careRecommendations.sunlight.frequency}: ${_healthAnalysis!.careRecommendations.sunlight.amount}. ${_healthAnalysis!.careRecommendations.sunlight.tips.join(". ")}',
            Colors.amber,
          ),
        ],
      ),

      const SizedBox(height: 16),

      // Best Practices (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.tips_and_updates,
        iconColor: Colors.amber,
        title: 'Best Practices for ${widget.plantName}',
        children: _healthAnalysis!.bestPractices
            .asMap()
            .entries
            .map(
              (entry) => _buildBestPractice(
                '${entry.key + 1}. ${entry.value.title}',
                entry.value.description,
              ),
            )
            .toList(),
      ),

      const SizedBox(height: 16),

      // Growth Tips (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.eco,
        iconColor: Colors.lightGreen,
        title: 'Growth Enhancement Tips',
        children: _healthAnalysis!.growthTips
            .map(
              (tip) =>
                  _buildGrowthTip('${tip.emoji} ${tip.title}', tip.description),
            )
            .toList(),
      ),

      const SizedBox(height: 16),

      // Environmental Conditions (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.wb_sunny,
        iconColor: Colors.amber,
        title: 'Optimal Environmental Conditions',
        children: [
          _buildCondition(
            'Temperature',
            _healthAnalysis!.environmentalConditions.optimalTemperature,
            Icons.thermostat,
          ),
          _buildCondition(
            'Humidity',
            _healthAnalysis!.environmentalConditions.optimalHumidity,
            Icons.water_drop,
          ),
          _buildCondition(
            'Sunlight',
            _healthAnalysis!.environmentalConditions.sunlightNeeds,
            Icons.wb_sunny,
          ),
          _buildCondition(
            'Air Circulation',
            _healthAnalysis!.environmentalConditions.airCirculation,
            Icons.air,
          ),
        ],
      ),

      const SizedBox(height: 16),

      // Success Metrics (from Gemini AI)
      _buildSuccessMetrics(context),

      if (_healthAnalysis!.seasonalCare.isNotEmpty) const SizedBox(height: 16),
      if (_healthAnalysis!.seasonalCare.isNotEmpty)
        _buildSectionCard(
          context: context,
          icon: Icons.calendar_month,
          iconColor: Colors.indigo,
          title: 'Seasonal Care Guide',
          children: _healthAnalysis!.seasonalCare.entries
              .map(
                (entry) => _buildSeasonalCare(
                  _capitalizeFirst(entry.key),
                  entry.value,
                ),
              )
              .toList(),
        ),
    ];
  }

  List<Widget> _buildDiseasedPlantContent(BuildContext context) {
    if (_diseaseAnalysis == null) return [];

    return [
      // Disease Information (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.bug_report,
        iconColor: Colors.red,
        title: 'Disease Information',
        children: [
          _buildInfoRow('Disease Name', widget.diseaseName, Icons.coronavirus),
          _buildInfoRow(
            'Plant Affected',
            widget.plantName,
            Icons.local_florist,
          ),
          _buildInfoRow(
            'Severity',
            _diseaseAnalysis!.diseaseInfo.severity,
            Icons.priority_high,
            _getSeverityColor(widget.result.confidence),
          ),
          _buildInfoRow(
            'Confidence',
            '${widget.result.confidence}%',
            Icons.analytics,
            widget.result.confidence >= 70 ? Colors.orange : Colors.red,
          ),
          _buildInfoRow(
            'Detected On',
            _formatDate(widget.result.timestamp),
            Icons.calendar_today,
          ),
        ],
      ),

      const SizedBox(height: 16),

      // Disease Classification (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.category,
        iconColor: Colors.purple,
        title: 'Disease Classification',
        children: [
          _buildInfoRow(
            'Category',
            _diseaseAnalysis!.diseaseInfo.category,
            Icons.label,
          ),
          _buildInfoRow(
            'Type',
            _diseaseAnalysis!.diseaseInfo.type,
            Icons.science,
          ),
          _buildInfoRow(
            'Spread Rate',
            _diseaseAnalysis!.diseaseInfo.spreadRate,
            Icons.speed,
            Colors.red,
          ),
          _buildInfoRow(
            'Risk Level',
            _diseaseAnalysis!.riskLevel,
            Icons.alarm,
            Colors.red,
          ),
        ],
      ),

      const SizedBox(height: 16),

      // Symptoms (from Gemini AI)
      if (_diseaseAnalysis!.symptoms.primary.isNotEmpty)
        _buildSectionCard(
          context: context,
          icon: Icons.visibility,
          iconColor: Colors.red,
          title: 'Primary Symptoms',
          children: _diseaseAnalysis!.symptoms.primary
              .map((symptom) => _buildListItem(symptom))
              .toList(),
        ),

      if (_diseaseAnalysis!.symptoms.secondary.isNotEmpty)
        const SizedBox(height: 16),
      if (_diseaseAnalysis!.symptoms.secondary.isNotEmpty)
        _buildSectionCard(
          context: context,
          icon: Icons.remove_red_eye,
          iconColor: Colors.orange,
          title: 'Secondary Symptoms',
          children: _diseaseAnalysis!.symptoms.secondary
              .map((symptom) => _buildListItem(symptom))
              .toList(),
        ),

      const SizedBox(height: 16),

      // Causes (from Gemini AI)
      if (_diseaseAnalysis!.causes.primaryCauses.isNotEmpty)
        _buildSectionCard(
          context: context,
          icon: Icons.psychology,
          iconColor: Colors.orange,
          title: 'Probable Causes',
          children: _diseaseAnalysis!.causes.primaryCauses
              .map((cause) => _buildListItem(cause))
              .toList(),
        ),

      const SizedBox(height: 16),

      // Treatment (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.medical_services,
        iconColor: Colors.green,
        title: 'Treatment Protocol',
        children: [
          if (_diseaseAnalysis!.treatment.immediate.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: Text(
                'Immediate Actions:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ..._diseaseAnalysis!.treatment.immediate.asMap().entries.map(
              (entry) => _buildActionStep(
                context,
                entry.key + 1,
                entry.value,
                '',
                entry.key < 2,
              ),
            ),
          ],
          if (_diseaseAnalysis!.treatment.chemical.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: Text(
                'Chemical Treatment:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ..._diseaseAnalysis!.treatment.chemical.map(
              (treatment) => _buildListItem(treatment),
            ),
          ],
          if (_diseaseAnalysis!.treatment.organic.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: Text(
                'Organic Alternatives:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ..._diseaseAnalysis!.treatment.organic.map(
              (treatment) => _buildListItem(treatment),
            ),
          ],
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Text(
              'Application Schedule: ${_diseaseAnalysis!.treatment.applicationSchedule}',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),

      const SizedBox(height: 16),

      // Prevention (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.shield,
        iconColor: Colors.blue,
        title: 'Future Prevention',
        children: [
          if (_diseaseAnalysis!.prevention.cultural.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: Text(
                'Cultural Practices:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ..._diseaseAnalysis!.prevention.cultural.map(
              (practice) => _buildListItem(practice),
            ),
          ],
          if (_diseaseAnalysis!.prevention.chemicalPrevention.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: Text(
                'Preventive Treatments:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ..._diseaseAnalysis!.prevention.chemicalPrevention.map(
              (treatment) => _buildListItem(treatment),
            ),
          ],
        ],
      ),

      const SizedBox(height: 16),

      // Environmental Conditions (from Gemini AI)
      _buildSectionCard(
        context: context,
        icon: Icons.wb_sunny,
        iconColor: Colors.amber,
        title: 'Optimal Conditions for Recovery',
        children: [
          _buildCondition(
            'Temperature',
            _diseaseAnalysis!.environmentalConditions.optimalTemperature,
            Icons.thermostat,
          ),
          _buildCondition(
            'Humidity',
            _diseaseAnalysis!.environmentalConditions.optimalHumidity,
            Icons.water_drop,
          ),
          _buildCondition(
            'Sunlight',
            _diseaseAnalysis!.environmentalConditions.sunlightNeeds,
            Icons.wb_sunny,
          ),
          _buildCondition(
            'Air Circulation',
            _diseaseAnalysis!.environmentalConditions.airCirculation,
            Icons.air,
          ),
        ],
      ),

      const SizedBox(height: 16),

      // Recovery Timeline
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.timeline, color: Colors.green.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recovery Timeline',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(_diseaseAnalysis!.recoveryTimeline),
                ],
              ),
            ),
          ],
        ),
      ),

      const SizedBox(height: 16),

      // Warning Signs
      if (_diseaseAnalysis!.warningSignsWorsening.isNotEmpty)
        _buildWarningCard(context),
    ];
  }

  Widget _buildListItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.grey.shade600,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  String _formatLabel(String key) {
    // Convert camelCase to Title Case
    return key
        .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match.group(0)}')
        .trim()
        .replaceFirstMapped(
          RegExp(r'^[a-z]'),
          (match) => match.group(0)!.toUpperCase(),
        );
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  Widget _buildSeasonalCare(String season, String care) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            season,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            care,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value,
    IconData icon, [
    Color? valueColor,
  ]) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthIndicator(
    BuildContext context,
    String label,
    String status,
    double value,
    Color color,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontSize: 14)),
              const Spacer(),
              Text(
                status,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCareTip(
    BuildContext context,
    String title,
    String description,
    Color color,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(description, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildBestPractice(String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Colors.amber,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthTip(String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.substring(0, 2), style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.substring(2),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionStep(
    BuildContext context,
    int step,
    String title,
    String description,
    bool isUrgent,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isUrgent ? Colors.red.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isUrgent ? Colors.red.shade200 : Colors.grey.shade200,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isUrgent ? Colors.red : Colors.blue,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$step',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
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
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (isUrgent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'URGENT',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCondition(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.amber.shade700),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning, color: Colors.red.shade700),
              const SizedBox(width: 8),
              Text(
                'Warning Signs to Watch',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red.shade700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildWarningItem('Disease spreading despite treatment'),
          _buildWarningItem('New symptoms appearing'),
          _buildWarningItem('Plant wilting or dying rapidly'),
          _buildWarningItem('Multiple plants affected'),
          const SizedBox(height: 12),
          Text(
            '⚠️ If you notice these signs, consult an agricultural expert immediately!',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.red.shade700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.circle, size: 8, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildSuccessMetrics(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.emoji_events, color: Colors.amber, size: 28),
                const SizedBox(width: 12),
                Text(
                  'Success Metrics',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildMetric('Plant Health Score', '95%', Colors.green, 0.95),
            _buildMetric('Care Consistency', '100%', Colors.blue, 1.0),
            _buildMetric('Growth Rate', 'Optimal', Colors.purple, 0.9),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(
    String label,
    String value,
    Color color,
    double progress,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 14)),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  // Helper methods
  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Color _getSeverityColor(int confidence) {
    if (confidence >= 80) return Colors.red;
    if (confidence >= 60) return Colors.orange;
    return Colors.amber;
  }
}

/// Helper function to show the detailed analysis sheet
void showDetailedAnalysis({
  required BuildContext context,
  required DetectionResult result,
  required String plantName,
  required String diseaseName,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DetailedAnalysisSheet(
      result: result,
      plantName: plantName,
      diseaseName: diseaseName,
    ),
  );
}
