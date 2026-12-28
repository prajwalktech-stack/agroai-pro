import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/product_recommendation.dart';
import '../services/realtime_product_service.dart';
import '../services/voice_assistant_service.dart';
import '../data/detection_result.dart';
import '../widgets/detailed_analysis_sheet.dart';
import '../../../../config/api_keys.dart';
import '../../community/community_screen.dart';
import '/services/translation/translation_mixin.dart';

/// Diseased Plant Result Screen - Shows treatment and products with realtime data
class DiseasedPlantResultScreen extends StatefulWidget {
  final DetectionResult result;

  const DiseasedPlantResultScreen({super.key, required this.result});

  @override
  State<DiseasedPlantResultScreen> createState() =>
      _DiseasedPlantResultScreenState();
}

class _DiseasedPlantResultScreenState extends State<DiseasedPlantResultScreen>
    with TranslationMixin {
  late final RealtimeProductService _realtimeService;
  late final VoiceAssistantService _voiceAssistant;
  List<ProductRecommendation>? _treatmentProducts;
  bool _isLoading = true;
  String? _error;
  bool _isSpeaking = false;

  String get _plantName {
    final parts = widget.result.title.split('-');
    if (parts.isNotEmpty) {
      return parts[0].trim();
    }
    return 'Plant';
  }

  String get _diseaseName {
    final parts = widget.result.title.split('-');
    if (parts.length > 1) {
      return parts.sublist(1).join('-').trim();
    }
    return widget.result.title;
  }

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Disease Diagnosis',
      'Loading real-time product recommendations...',
      'Try Again',
      'Chat Now',
      'View all buying options',
      'Search on Google',
      'Treatment Required',
      'Confidence',
      'Detailed Analysis',
      'Treatment',
      'Prevention',
      'Quick Treatment Products',
      'AI-Recommended Products',
      'Ask Community',
      'Get help from farmers',
      'Voice Assistant',
    ]);
    _realtimeService = RealtimeProductService(geminiApiKey: ApiKeys.gemini);
    _voiceAssistant = VoiceAssistantService();
    _voiceAssistant.initialize();
    _loadRealtimeData();
  }

  @override
  void dispose() {
    _voiceAssistant.stop();
    _voiceAssistant.dispose();
    super.dispose();
  }

  Future<void> _toggleVoiceAssistant() async {
    if (_isSpeaking) {
      await _voiceAssistant.stop();
      setState(() => _isSpeaking = false);
    } else {
      setState(() => _isSpeaking = true);
      final treatment = widget.result.meta?['treatment'] as String?;
      final prevention = widget.result.meta?['prevention'] as String?;

      await _voiceAssistant.explainDiseasedPlant(
        plantName: _plantName,
        diseaseName: _diseaseName,
        confidence: widget.result.confidence.toDouble(),
        treatment: treatment,
        prevention: prevention,
      );
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    }
  }

  Future<void> _loadRealtimeData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final products = await _realtimeService.getTreatmentProducts(
        _diseaseName,
        _plantName,
      );

      if (mounted) {
        setState(() {
          _treatmentProducts = products;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load products: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // Get treatment info from meta if available
    final treatment = widget.result.meta?['treatment'] as String?;
    final prevention = widget.result.meta?['prevention'] as String?;
    final symptoms = widget.result.meta?['symptoms'] as String?;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Disease Diagnosis')),
        backgroundColor: Colors.orange.shade700,
        foregroundColor: Colors.white,
        actions: [
          // Voice Assistant Button
          IconButton(
            icon: Icon(_isSpeaking ? Icons.stop : Icons.volume_up),
            onPressed: _toggleVoiceAssistant,
            tooltip: _isSpeaking
                ? 'Stop voice explanation'
                : 'Hear voice explanation',
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRealtimeData,
            tooltip: 'Refresh products',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Image
          if (widget.result.imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 250,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: kIsWeb
                    ? Image.network(widget.result.imagePath!, fit: BoxFit.cover)
                    : Image.file(
                        File(widget.result.imagePath!),
                        fit: BoxFit.cover,
                      ),
              ),
            ),
          const SizedBox(height: 24),

          // Alert Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange.shade400, Colors.orange.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.white,
                  size: 64,
                ),
                const SizedBox(height: 12),
                Text(
                  '⚠️ Disease Detected',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _diseaseName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'in $_plantName',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Confidence: ${widget.result.confidence}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Encouragement Message
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.health_and_safety,
                  color: Colors.blue.shade700,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Don\'t Worry! 💪',
                        style: TextStyle(
                          color: Colors.blue.shade900,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Early detection means easier treatment. Follow the recommendations below to save your plant.',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Detailed Analysis Button
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.purple.shade600, Colors.purple.shade800],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  showDetailedAnalysis(
                    context: context,
                    result: widget.result,
                    plantName: _plantName,
                    diseaseName: _diseaseName,
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.analytics,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '📊 View Detailed Analysis',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Complete disease information, treatment protocol, and prevention tips',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.white,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Symptoms Section
          if (symptoms != null) ...[
            _SectionHeader(
              icon: Icons.visibility,
              title: 'Symptoms Identified',
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            _InfoCard(
              content: symptoms,
              color: Colors.red.shade50,
              borderColor: Colors.red.shade200,
            ),
            const SizedBox(height: 20),
          ],

          // Treatment Section
          if (treatment != null) ...[
            _SectionHeader(
              icon: Icons.medical_services,
              title: 'Treatment Plan',
              color: Colors.green,
            ),
            const SizedBox(height: 12),
            _InfoCard(
              content: treatment,
              color: Colors.green.shade50,
              borderColor: Colors.green.shade200,
            ),
            const SizedBox(height: 20),
          ],

          // Recommended Treatment Products
          _SectionHeader(
            icon: Icons.shopping_bag,
            title: 'Treatment Products',
            color: Colors.purple,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.purple.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.purple.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  color: Colors.purple.shade700,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Real-time product recommendations from Gemini AI',
                    style: TextStyle(
                      color: Colors.purple.shade700,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Loading or Error State
          if (_isLoading)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(tr('Loading real-time product recommendations...')),
                  ],
                ),
              ),
            )
          else if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.orange.shade700,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: TextStyle(color: Colors.orange.shade700),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _loadRealtimeData,
                      icon: const Icon(Icons.refresh),
                      label: Text(tr('Try Again')),
                    ),
                  ],
                ),
              ),
            )
          else if (_treatmentProducts != null) ...[
            if (_treatmentProducts!.isEmpty)
              _NoProductsCard()
            else
              ..._treatmentProducts!.map(
                (product) => _TreatmentProductCard(
                  product: product,
                  diseaseName: _diseaseName,
                ),
              ),
          ],

          const SizedBox(height: 24),

          // Prevention Section
          if (prevention != null) ...[
            _SectionHeader(
              icon: Icons.shield,
              title: 'Prevention Tips',
              color: Colors.blue,
            ),
            const SizedBox(height: 12),
            _InfoCard(
              content: prevention,
              color: Colors.blue.shade50,
              borderColor: Colors.blue.shade200,
            ),
            const SizedBox(height: 20),
          ],

          // Action Steps
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.playlist_add_check,
                      color: Colors.amber.shade900,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Immediate Action Steps',
                      style: TextStyle(
                        color: Colors.amber.shade900,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _ActionStep('1', 'Isolate infected plants immediately'),
                _ActionStep(
                  '2',
                  'Remove and dispose of heavily infected leaves',
                ),
                _ActionStep('3', 'Apply recommended treatment products'),
                _ActionStep('4', 'Monitor daily for improvement'),
                _ActionStep('5', 'Repeat treatment after 7-10 days if needed'),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Emergency Contact
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.phone_in_talk, color: Colors.red.shade700, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Need Expert Help?',
                        style: TextStyle(
                          color: Colors.red.shade900,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Connect with farmers and agricultural experts in the community',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    // Navigate to community screen
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CommunityScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(tr('Chat Now')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String content;
  final Color color;
  final Color borderColor;

  const _InfoCard({
    required this.content,
    required this.color,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Text(content, style: const TextStyle(fontSize: 14, height: 1.5)),
    );
  }
}

class _TreatmentProductCard extends StatefulWidget {
  final ProductRecommendation product;
  final String diseaseName;

  const _TreatmentProductCard({
    required this.product,
    required this.diseaseName,
  });

  @override
  State<_TreatmentProductCard> createState() => _TreatmentProductCardState();
}

class _TreatmentProductCardState extends State<_TreatmentProductCard>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations(['View all buying options']);
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showProductDetails(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            if (product.imageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: Image.network(
                  product.imageUrl!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 180,
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.image, size: 64),
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Name
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (product.brand != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'by ${product.brand}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Rating & Price
                  Row(
                    children: [
                      Icon(Icons.star, size: 18, color: Colors.amber.shade600),
                      const SizedBox(width: 4),
                      Text(
                        '${product.rating}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        ' (${product.reviewCount})',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        product.formattedPrice,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Dosage
                  if (product.dosage != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.water_drop,
                            size: 18,
                            color: Colors.blue.shade700,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Dosage: ${product.dosage}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.blue.shade900,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),

                  // Benefits (show first 2)
                  if (product.benefits.isNotEmpty)
                    ...product.benefits
                        .take(2)
                        .map(
                          (benefit) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  size: 16,
                                  color: Colors.green.shade600,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    benefit,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  const SizedBox(height: 12),

                  // Organic Badge
                  if (product.isOrganic)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '🌿 100% Organic & Safe',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade800,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Buy Buttons
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: product.purchaseLinks.take(3).map((link) {
                      return _QuickBuyButton(link: link);
                    }).toList(),
                  ),
                  if (product.purchaseLinks.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextButton(
                        onPressed: () => _showProductDetails(context),
                        child: Text(tr('View all buying options')),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showProductDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ProductDetailsSheet(
        product: widget.product,
        diseaseName: widget.diseaseName,
      ),
    );
  }
}

class _QuickBuyButton extends StatelessWidget {
  final PurchaseLink link;

  const _QuickBuyButton({required this.link});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;

    switch (link.platform) {
      case 'amazon':
        color = Colors.orange.shade700;
        icon = Icons.shopping_cart;
        break;
      case 'flipkart':
        color = Colors.blue.shade700;
        icon = Icons.shopping_bag;
        break;
      case 'agrostar':
        color = Colors.green.shade700;
        icon = Icons.store;
        break;
      default:
        color = Colors.grey.shade700;
        icon = Icons.open_in_new;
    }

    return OutlinedButton.icon(
      icon: Icon(icon, size: 16, color: color),
      label: Text(
        link.displayName,
        style: TextStyle(color: color, fontSize: 12),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        side: BorderSide(color: color),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: () => _launchUrl(link.url),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _ProductDetailsSheet extends StatelessWidget {
  final ProductRecommendation product;
  final String diseaseName;

  const _ProductDetailsSheet({
    required this.product,
    required this.diseaseName,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(20),
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Product Image
            if (product.imageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  product.imageUrl!,
                  height: 250,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 250,
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.image, size: 64),
                  ),
                ),
              ),
            const SizedBox(height: 20),

            // Effective for badge
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified, color: Colors.green.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Effective for treating $diseaseName',
                      style: TextStyle(
                        color: Colors.green.shade900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Product Name & Brand
            Text(
              product.name,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (product.brand != null) ...[
              const SizedBox(height: 8),
              Text(
                'by ${product.brand}',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
              ),
            ],
            const SizedBox(height: 16),

            // Rating & Reviews
            Row(
              children: [
                Icon(Icons.star, color: Colors.amber.shade600),
                const SizedBox(width: 4),
                Text(
                  '${product.rating}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  ' (${product.reviewCount} reviews)',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Price
            Row(
              children: [
                Text(
                  product.formattedPrice,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                ),
                const SizedBox(width: 12),
                if (product.isOrganic)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '🌿 100% Organic',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),

            // Description
            Text(
              'Description',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(product.description, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 20),

            // Dosage
            if (product.dosage != null) ...[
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
                        Icon(Icons.water_drop, color: Colors.blue.shade700),
                        const SizedBox(width: 8),
                        Text(
                          'Application Dosage',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.blue.shade900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      product.dosage!,
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.blue.shade800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Benefits
            if (product.benefits.isNotEmpty) ...[
              Text(
                'Key Benefits',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...product.benefits.map(
                (benefit) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 22,
                        color: Colors.green.shade600,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          benefit,
                          style: const TextStyle(fontSize: 15, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Purchase Links
            Text(
              'Where to Buy',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose your preferred platform',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            ...product.purchaseLinks.map(
              (link) => _PurchaseLinkButton(link: link),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _PurchaseLinkButton extends StatelessWidget {
  final PurchaseLink link;

  const _PurchaseLinkButton({required this.link});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;

    switch (link.platform) {
      case 'amazon':
        icon = Icons.shopping_cart;
        color = Colors.orange.shade700;
        break;
      case 'flipkart':
        icon = Icons.shopping_bag;
        color = Colors.blue.shade700;
        break;
      case 'bigbasket':
        icon = Icons.shopping_basket;
        color = Colors.red.shade700;
        break;
      case 'agrostar':
        icon = Icons.store;
        color = Colors.green.shade700;
        break;
      case 'google':
        icon = Icons.search;
        color = Colors.grey.shade700;
        break;
      default:
        icon = Icons.open_in_new;
        color = Colors.green.shade700;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ElevatedButton.icon(
        icon: Icon(icon, color: Colors.white),
        label: Text(
          'Buy on ${link.displayName}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
        onPressed: () => _launchUrl(link.url),
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _ActionStep extends StatelessWidget {
  final String number;
  final String text;

  const _ActionStep(this.number, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.amber.shade700,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(text, style: const TextStyle(fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoProductsCard extends StatefulWidget {
  @override
  State<_NoProductsCard> createState() => _NoProductsCardState();
}

class _NoProductsCardState extends State<_NoProductsCard>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations(['Search on Google']);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.search_off, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              'No specific products found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Search on e-commerce platforms for general fungicides or pesticides',
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.search),
              label: Text(tr('Search on Google')),
              onPressed: () async {
                final url =
                    'https://www.google.com/search?q=plant+disease+treatment';
                final uri = Uri.parse(url);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
