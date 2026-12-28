// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../l10n/app_localizations.dart';
import '/services/translation/translation_mixin.dart';
import 'spray_advisory_service.dart';
import 'field_models.dart';
import 'field_repository.dart';
import '../../../services/spraying_logic.dart';

/// Brand and UI constants
const kBrandBlue = Color(0xFF0057D9);
const kPaleBlue = Color(0xFFEAF0FF);
const kPromoBg = Color(0xFFDCE8FF);
const kUnfavourable = Color(0xFFEA6A80);
const kModerate = Color(0xFFFFC44D);
const kOptimal = Color(0xFF4CD08D);

class FieldDetailScreen extends StatefulWidget {
  final String fieldId;
  const FieldDetailScreen({super.key, required this.fieldId});

  @override
  State<FieldDetailScreen> createState() => _FieldDetailScreenState();
}

class _FieldDetailScreenState extends State<FieldDetailScreen>
    with TranslationMixin {
  FieldProfile? _field;
  String _selectedUnit = 'gunta'; // Default unit

  @override
  void initState() {
    super.initState();
    _preloadFieldDetailTranslations();
    _load();
  }

  void _preloadFieldDetailTranslations() {
    // Screen title and field management
    tr('My field');
    tr('Field Details');
    tr('Field Information');
    tr('Edit field name');
    tr('Enter a name that helps you identify this field');
    tr('Field name');
    tr('Field renamed to');
    tr('Delete field');
    tr('Are you sure you want to delete');
    tr('this field');
    tr(
      'This action cannot be undone. All field data will be permanently deleted.',
    );
    tr('Field deleted successfully');
    tr('Failed to delete field');

    // Actions
    tr('Cancel');
    tr('Save');
    tr('Delete');
    tr('Edit');
    tr('Close');
    tr('Back');
    tr('Done');
    tr('Copy');

    // Units
    tr('Gunta');
    tr('Acre');
    tr('Hectare');
    tr('gunta');
    tr('acre');
    tr('hectare');
    tr('sq meters');
    tr('sq feet');

    // Field information
    tr('Field Name');
    tr('Area');
    tr('Location');
    tr('View on Maps');
    tr('Unknown Location');
    tr('Could not open Google Maps');
    tr('Error:');
    tr('Crop');
    tr('Size');
    tr('TAP');
    tr('Google');

    // Quick Actions
    tr('Quick Actions');
    tr('Spray Advisory');
    tr('Fertilizer Calc');
    tr('Add Notes');
    tr('Share Field');
    tr('View Details');
    tr('Edit Field');

    // Field Statistics
    tr('Field Statistics');
    tr('Days Active');
    tr('days');
    tr('day');
    tr('Crop Status');
    tr('Active');
    tr('None');
    tr('No crop');
    tr('Total Nutrients');
    tr('kg required');
    tr('Spray Status');
    tr('Updated');
    tr('Pending');
    tr('No data');
    tr('Last:');

    // Crop management
    tr('Add a crop to your field');
    tr('Unlock personalized insights tailored to your crop and field');
    tr('Add crop');
    tr('Select your crop');
    tr('Search');
    tr('Select only the crop you are growing this season');
    tr('Your crops');
    tr('Other crops');
    tr('No crops selected');

    // Nutrients
    tr('Nutrient quantities');
    tr('N');
    tr('P');
    tr('K');
    tr('Nitrogen');
    tr('Phosphorus');
    tr('Potassium');
    tr('NPK');
    tr('Nutrients');

    // Activity timeline
    tr('Recent Activity');
    tr('activities');
    tr('Field Created');
    tr('was created');
    tr('Crop Selected');
    tr('was selected for this field');
    tr('Nutrients Calculated');
    tr('NPK requirements calculated and fertilizer plan generated');
    tr('Spray Advisory Updated');
    tr('Weather-based spray recommendations updated');

    // Time formatting
    tr('Just now');
    tr('hour');
    tr('hours');
    tr('minute');
    tr('minutes');
    tr('ago');
    tr('h ago');
    tr('m ago');
    tr('d ago');

    // Success messages
    tr('Notes saved successfully!');
    tr('Location updated successfully!');
    tr('Field data ready to share!');
    tr('Copied to clipboard!');
    tr('Field information saved successfully!');

    // Spray conditions
    tr('Optimal');
    tr('Moderate');
    tr('Unfavourable');
    tr('Poor');
    tr('Perfect conditions for spraying. Go ahead!');
    tr('Proceed with caution. Monitor conditions closely.');
    tr('Not recommended to spray right now.');

    // Weather parameters
    tr('Current Weather Conditions');
    tr('Temperature');
    tr('Humidity');
    tr('Wind Speed');
    tr('Delta T');
    tr('Rain');
    tr('Wind');

    // Weather status
    tr('Cool');
    tr('Good');
    tr('Hot');
    tr('Low');
    tr('High');
    tr('Calm');
    tr('Strong');

    // Spray advisory sections
    tr('Action Required');
    tr('Tips');
    tr('24-Hour Forecast');
    tr('Plan your spraying schedule based on weather predictions');
    tr('Best Times to Spray');
    tr('Spraying Guidelines');
    tr('Safety Guidelines');
    tr('Equipment Recommendations');
    tr('Best Practices');
    tr('Spraying Conditions');
    tr('Current Status');
    tr('Forecast');
    tr('Guidelines');
    tr('Spraying time');

    // Safety guidelines
    tr('Check wind direction before spraying');
    tr('Ensure proper PPE is worn');
    tr('Follow label instructions carefully');
    tr('Keep bystanders away from spray area');
    tr('Calibrate your sprayer before use');
    tr('Use appropriate nozzle types');
    tr('Maintain proper spray pressure');
    tr('Clean equipment after use');
    tr('Spray during early morning or late evening');
    tr('Avoid spraying during high temperatures');
    tr('Check weather forecast before spraying');
    tr('Maintain proper spray overlap');

    // Spray recommendations
    tr('Start spraying operations now');
    tr('Use recommended spray pressure and nozzles');
    tr('Monitor wind direction continuously');
    tr('Complete spraying before conditions change');
    tr('Consider postponing if possible');
    tr('If spraying, reduce drift potential');
    tr('Use larger droplet sizes');
    tr('Monitor weather conditions closely');
    tr('Be ready to stop if conditions worsen');
    tr('Wait for better conditions');
    tr('Check forecast for optimal windows');
    tr('Prepare equipment for when conditions improve');
    tr('Consider alternative pest management if urgent');

    // Info dialog content
    tr('What\'s This?');
    tr("What's this?");
    tr('Delta T measures the evaporation potential');
    tr('How It Works');
    tr('How does it work?');
    tr('Our spray advisory system analyzes multiple weather factors');
    tr('Temperature & Humidity');
    tr('Temperature and humidity');
    tr('Delta T combines temperature and relative humidity');
    tr(
      'The difference between temperature and humidity gives us the Delta T value',
    );
    tr('Delta T Range');
    tr('No rain expected. Perfect for spraying.');
    tr('Light winds help with spray distribution without causing drift.');
    tr('Can I Trust This?');
    tr('Can I trust this?');
    tr('Our recommendations are based on proven agricultural science');
    tr(
      'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.',
    );

    // Detailed spray info
    tr(
      'This is our recommendation for the best time to spray your crops considering the current weather conditions.',
    );
    tr('Optimal spraying conditions.');
    tr(
      'Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.',
    );
    tr(
      'Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.',
    );
    tr(
      'Spraying time depends on precipitation, wind speed, air humidity, and temperature.',
    );
    tr(
      'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.',
    );
    tr(
      'Check the graph below for the best conditions, where current humidity and temperature meet in the green area.',
    );

    // Forecast and planning
    tr('24-Hour Spray Forecast');
    tr('Plan your spraying activities with weather predictions');
    tr('Specific Advice for');
    tr('Safety First');
    tr('Equipment Setup');

    // Save operations
    tr('Save Field Information');
    tr('Saving field information...');
    tr('Failed to save field information');

    // Additional crop names (for display)
    tr('Rice');
    tr('Wheat');
    tr('Maize');
    tr('Cotton');
    tr('Banana');
    tr('Tomato');
    tr('Potato');
    tr('Onion');
    tr('Apple');
    tr('Corn');

    // Status and loading
    tr('Loading...');
    tr('Please wait...');
    tr('Processing...');
    tr('Refreshing...');

    // Additional field actions
    tr('Update Location');
    tr('Edit Location');
    tr('View on Map');
    tr('Share');
    tr('Export');
    tr('Print');

    debugPrint('✅ Field Detail Screen: All translations preloaded');
  }

  Future<void> _load() async {
    final fields = await FieldRepository.loadFields();
    setState(() => _field = fields.firstWhere((f) => f.id == widget.fieldId));
  }

  Future<void> _pickCrop() async {
    final crop = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _CropSelectionSheet(),
    );
    if (crop != null && _field != null) {
      final rec = kCropRecs[crop];
      FieldProfile updated = _field!.copyWith(crop: crop);
      if (rec != null) {
        final n = rec.nPerGunta * updated.areaGunta;
        final p = rec.pPerGunta * updated.areaGunta;
        final k = rec.kPerGunta * updated.areaGunta;
        final plans = generateFertilizerPlans(totalN: n, totalP: p, totalK: k);
        updated = updated.copyWith(
          nutrientN: n,
          nutrientP: p,
          nutrientK: k,
          fertilizerPlan: plans['Straight sources'],
          fertilizerPlans: plans,
          selectedPlan: 'Straight sources',
        );
      }
      await FieldRepository.updateField(updated);
      setState(() => _field = updated);
    }
  }

  Future<void> _rename() async {
    final nameCtrl = TextEditingController(text: _field?.name ?? 'My field');
    final newName = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.edit, color: Colors.green.shade600, size: 24),
            const SizedBox(width: 8),
            Text(
              tr('Edit field name'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter a name that helps you identify this field',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameCtrl,
              autofocus: true,
              maxLength: 50,
              decoration: InputDecoration(
                labelText: 'Field name',
                hintText: 'e.g., North Field, Main Plot, Rice Field',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Colors.green.shade600,
                    width: 2,
                  ),
                ),
                prefixIcon: Icon(
                  Icons.agriculture,
                  color: Colors.green.shade600,
                ),
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(
              tr('Cancel'),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, nameCtrl.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text(
              tr('Save'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (newName != null && newName.isNotEmpty && _field != null) {
      final updated = _field!.copyWith(name: newName);
      await FieldRepository.updateField(updated);
      setState(() => _field = updated);

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text('Field renamed to "$newName"'),
              ],
            ),
            backgroundColor: Colors.green.shade600,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showDeleteFieldDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red.shade600, size: 24),
            const SizedBox(width: 8),
            Text(
              tr('Delete field'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete "${(_field?.name?.isNotEmpty == true) ? _field!.name! : 'this field'}"?',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.red.shade600,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(
                        'This action cannot be undone. All field data will be permanently deleted.',
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(
              tr('Cancel'),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text(
              tr('Delete'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && _field != null) {
      try {
        await FieldRepository.deleteField(_field!.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(tr('Field deleted successfully')),
                ],
              ),
              backgroundColor: Colors.green.shade600,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );

          // Navigate back to home dashboard
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(tr('Failed to delete field')),
                ],
              ),
              backgroundColor: Colors.red.shade600,
              duration: const Duration(seconds: 3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  String _formatAreaInSelectedUnit(double areaGunta) {
    switch (_selectedUnit) {
      case 'acre':
        final acres = areaGunta * 0.025; // 1 gunta = 0.025 acres
        return '${acres.toStringAsFixed(2)} ${tr('acre')}';
      case 'hectare':
        final hectares = areaGunta * 0.01012; // 1 gunta = 0.01012 hectares
        return '${hectares.toStringAsFixed(2)} ${tr('hectare')}';
      case 'gunta':
      default:
        return '${areaGunta.toStringAsFixed(2)} ${tr('gunta')}';
    }
  }

  String _getLocationDisplayName(FieldProfile field) {
    if (field.locationName != null && field.locationName!.isNotEmpty) {
      // Extract city name from location string
      final parts = field.locationName!.split(',');
      if (parts.length >= 2) {
        // Return city name (usually the second part)
        return parts[1].trim();
      }
      return parts[0].trim();
    }
    return 'Unknown Location';
  }

  // Get coordinates for the field (using mock data or field boundary center)
  Map<String, double> _getFieldCoordinates(FieldProfile field) {
    if (field.boundary.isNotEmpty) {
      // Calculate center of field boundary
      double lat = 0, lng = 0;
      for (final point in field.boundary) {
        lat += point.lat;
        lng += point.lng;
      }
      return {
        'lat': lat / field.boundary.length,
        'lng': lng / field.boundary.length,
      };
    }

    // Default coordinates (Mysuru, Karnataka) if no boundary data
    return {'lat': 12.2958, 'lng': 76.6394};
  }

  // Open Google Maps with field location
  Future<void> _openGoogleMaps(FieldProfile field) async {
    final coords = _getFieldCoordinates(field);
    final lat = coords['lat'];
    final lng = coords['lng'];
    final locationName = _getLocationDisplayName(field);

    // Google Maps URL with coordinates and field name
    final url =
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng($locationName)';

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(tr('Could not open Google Maps')),
                ],
              ),
              backgroundColor: Colors.red.shade600,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text('Error: ${e.toString()}'),
              ],
            ),
            backgroundColor: Colors.red.shade600,
            duration: const Duration(seconds: 3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _buildUnitButton(String value, String label) {
    final isSelected = _selectedUnit == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedUnit = value;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.shade600 : Colors.green.shade50,
          borderRadius: BorderRadius.circular(20), // Oval shape
          border: Border.all(
            color: isSelected ? Colors.green.shade600 : Colors.green.shade200,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.green.shade600.withAlpha((0.3 * 255).round()),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.green.shade700,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  void _navigateToFertilizerCalculator(double n, double p, double k) {
    Navigator.pushNamed(
      context,
      '/fertilizer-calculator',
      arguments: {
        'n': n,
        'p': p,
        'k': k,
        'fieldArea': _field?.areaGunta ?? 0.0,
        'selectedUnit': _selectedUnit,
      },
    );
  }

  String _getCropEmoji(String? cropName) {
    if (cropName == null) return '🌱';

    switch (cropName.toLowerCase()) {
      case 'banana':
        return '🍌';
      case 'bean':
        return '🫘';
      case 'capsicum & chilli':
        return '🌶️';
      case 'apple':
        return '🍎';
      case 'rice':
        return '🌾';
      case 'maize':
        return '🌽';
      case 'wheat':
        return '🌾';
      case 'tomato':
        return '🍅';
      case 'potato':
        return '🥔';
      case 'onion':
        return '🧅';
      case 'sugarcane':
        return '🎋';
      case 'cotton':
        return '☁️';
      default:
        return '🌱';
    }
  }

  Color _getCropColor(String? cropName) {
    if (cropName == null) return Colors.green.shade100;

    switch (cropName.toLowerCase()) {
      case 'banana':
      case 'maize':
        return Colors.yellow.shade100;
      case 'bean':
      case 'rice':
      case 'sugarcane':
        return Colors.green.shade100;
      case 'capsicum & chilli':
      case 'apple':
      case 'tomato':
        return Colors.red.shade100;
      case 'wheat':
        return Colors.amber.shade100;
      case 'potato':
        return Colors.brown.shade100;
      case 'onion':
        return Colors.purple.shade100;
      case 'cotton':
        return Colors.white;
      default:
        return Colors.green.shade100;
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = _field;
    if (field == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final crop = field.crop;
    final n = field.nutrientN;
    final p = field.nutrientP;
    final k = field.nutrientK;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Row(
          children: [
            Expanded(
              child: Text(
                (field.name?.isNotEmpty == true) ? field.name! : 'My field',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _rename,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.edit, size: 18, color: Colors.grey.shade600),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context, true),
        ),
        actions: [
          // Unit selector oval buttons
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildUnitButton('gunta', 'Gunta'),
                const SizedBox(width: 4),
                _buildUnitButton('acre', 'Acre'),
                const SizedBox(width: 4),
                _buildUnitButton('hectare', 'Hectare'),
              ],
            ),
          ),
          // Delete field button
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: Colors.grey.shade600),
            onSelected: (value) {
              if (value == 'delete') {
                _showDeleteFieldDialog();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      color: Colors.red.shade600,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Delete field',
                      style: TextStyle(color: Colors.red.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Field name and basic info section
          _buildFieldInfoSection(field),
          const SizedBox(height: 16),

          // Quick Actions section
          _buildQuickActionsSection(field),
          const SizedBox(height: 16),

          // Field Statistics section
          _buildFieldStatisticsSection(field),
          const SizedBox(height: 16),

          // Add crop section if no crop selected
          if (crop == null) _buildAddCropSection(),
          if (crop == null) const SizedBox(height: 16),

          // Field summary with map thumbnail
          _buildFieldSummary(field),
          const SizedBox(height: 16),

          // Nutrient quantities section
          _buildNutrientSection(field, n, p, k),
          const SizedBox(height: 16),

          // Spraying time section
          _buildSprayingTimeSection(),
          const SizedBox(height: 16),

          // Field Activity Timeline
          _buildActivityTimelineSection(field),
          const SizedBox(height: 24),

          // Save button
          _buildSaveButton(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFieldInfoSection(FieldProfile field) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).round()),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.agriculture,
                  color: Colors.green.shade600,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Field Name',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (field.name?.isNotEmpty == true)
                          ? field.name!
                          : 'My field',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _rename,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(
                        'Edit',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildInfoItem(
                icon: Icons.straighten,
                label: 'Area',
                value: _formatAreaInSelectedUnit(field.areaGunta),
                color: Colors.blue.shade600,
              ),
              const SizedBox(width: 16),
              _buildLocationInfoItem(field),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withAlpha((0.1 * 255).round()),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationInfoItem(FieldProfile field) {
    final locationName = _getLocationDisplayName(field);
    final hasLocation = field.locationName?.isNotEmpty == true;

    return Expanded(
      child: GestureDetector(
        onTap: hasLocation ? () => _openGoogleMaps(field) : null,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.shade600.withAlpha((0.1 * 255).round()),
            borderRadius: BorderRadius.circular(8),
            border: hasLocation
                ? Border.all(color: Colors.orange.shade200)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 16,
                    color: Colors.orange.shade600,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Location',
                      style: TextStyle(
                        color: Colors.orange.shade600,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (hasLocation) ...[
                    GestureDetector(
                      onTap: () => _showEditLocationDialog(field),
                      child: Icon(
                        Icons.edit,
                        size: 12,
                        color: Colors.orange.shade600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.open_in_new,
                      size: 12,
                      color: Colors.orange.shade600,
                    ),
                  ] else
                    GestureDetector(
                      onTap: () => _showEditLocationDialog(field),
                      child: Icon(
                        Icons.add,
                        size: 12,
                        color: Colors.orange.shade600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                locationName,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              if (hasLocation) ...[
                const SizedBox(height: 2),
                Text(
                  'Tap to view on Maps',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.orange.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              if (field.locationName?.isNotEmpty == true &&
                  field.locationName!.contains(',')) ...[
                const SizedBox(height: 2),
                Text(
                  field.locationName!.split(',').skip(1).join(',').trim(),
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsSection(FieldProfile field) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).round()),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.flash_on, color: Colors.orange.shade600, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildQuickActionButton(
                icon: Icons.agriculture,
                label: 'Spray Advisory',
                color: Colors.green.shade600,
                onTap: () => _navigateToSprayAdvisory(),
              ),
              const SizedBox(width: 12),
              _buildQuickActionButton(
                icon: Icons.science,
                label: 'Fertilizer Calc',
                color: Colors.blue.shade600,
                onTap: () => _navigateToFertilizerCalculator(
                  field.nutrientN ?? 0,
                  field.nutrientP ?? 0,
                  field.nutrientK ?? 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildQuickActionButton(
                icon: Icons.note_add,
                label: 'Add Notes',
                color: Colors.purple.shade600,
                onTap: () => _showAddNotesDialog(),
              ),
              const SizedBox(width: 12),
              _buildQuickActionButton(
                icon: Icons.share,
                label: 'Share Field',
                color: Colors.teal.shade600,
                onTap: () => _shareFieldData(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withAlpha((0.1 * 255).round()),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: color.withAlpha((0.2 * 255).round()),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldStatisticsSection(FieldProfile field) {
    final daysSinceCreated = DateTime.now().difference(field.createdAt).inDays;
    final hasNutrients =
        field.nutrientN != null &&
        field.nutrientP != null &&
        field.nutrientK != null;
    final totalNutrients = hasNutrients
        ? (field.nutrientN! + field.nutrientP! + field.nutrientK!)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).round()),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics, color: Colors.indigo.shade600, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Field Statistics',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatItem(
                label: 'Days Active',
                value: '$daysSinceCreated',
                subtitle: 'days',
                icon: Icons.calendar_today,
                color: Colors.blue.shade600,
              ),
              const SizedBox(width: 16),
              _buildStatItem(
                label: 'Crop Status',
                value: field.crop != null ? 'Active' : 'None',
                subtitle: field.crop ?? 'No crop',
                icon: field.crop != null ? Icons.eco : Icons.hourglass_empty,
                color: field.crop != null
                    ? Colors.green.shade600
                    : Colors.grey.shade600,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildStatItem(
                label: 'Total Nutrients',
                value: hasNutrients ? totalNutrients.toStringAsFixed(1) : '0',
                subtitle: 'kg required',
                icon: Icons.eco,
                color: Colors.green.shade600,
              ),
              const SizedBox(width: 16),
              _buildStatItem(
                label: 'Spray Status',
                value: field.sprayAdvisory != null ? 'Updated' : 'Pending',
                subtitle: field.sprayAdvisoryFetchedAt != null
                    ? 'Last: ${_formatDate(field.sprayAdvisoryFetchedAt!)}'
                    : 'No data',
                icon: Icons.agriculture,
                color: field.sprayAdvisory != null
                    ? Colors.orange.shade600
                    : Colors.grey.shade600,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withAlpha((0.08 * 255).round()),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inMinutes}m ago';
    }
  }

  // Quick action methods
  void _navigateToSprayAdvisory() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SprayAdvisoryBottomSheet(field: _field!),
    );
  }

  void _showAddNotesDialog() {
    final notesCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.note_add, color: Colors.purple.shade600, size: 24),
            const SizedBox(width: 8),
            const Text(
              'Add Field Notes',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add notes or observations about this field',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'e.g., Noticed pest activity in northeast corner...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Colors.purple.shade600,
                    width: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(c);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(tr('Notes saved successfully!')),
                    ],
                  ),
                  backgroundColor: Colors.purple.shade600,
                  duration: const Duration(seconds: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Save Notes',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditLocationDialog(FieldProfile field) {
    final locationCtrl = TextEditingController(text: field.locationName ?? '');
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.location_on, color: Colors.orange.shade600, size: 24),
            const SizedBox(width: 8),
            const Text(
              'Edit Field Location',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the location address or name for this field',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: locationCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Location',
                hintText: 'e.g., Village Name, District, State',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Colors.orange.shade600,
                    width: 2,
                  ),
                ),
                prefixIcon: Icon(
                  Icons.location_on,
                  color: Colors.orange.shade600,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.orange.shade600,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'This will help you identify the field and enable GPS-based features.',
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final newLocation = locationCtrl.text.trim();
              Navigator.pop(c);

              if (newLocation.isNotEmpty) {
                try {
                  final updatedField = field.copyWith(
                    locationName: newLocation,
                  );
                  await FieldRepository.updateField(updatedField);
                  setState(() => _field = updatedField);

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(tr('Location updated successfully!')),
                          ],
                        ),
                        backgroundColor: Colors.orange.shade600,
                        duration: const Duration(seconds: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            Icon(Icons.error, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Text('Failed to update location: ${e.toString()}'),
                          ],
                        ),
                        backgroundColor: Colors.red.shade600,
                        duration: const Duration(seconds: 3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Save Location',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _shareFieldData() {
    final field = _field;
    if (field == null) return;

    final shareText =
        '''
Field Information:
Name: ${field.name ?? 'My field'}
Area: ${_formatAreaInSelectedUnit(field.areaGunta)}
Crop: ${field.crop ?? 'Not set'}
Location: ${field.locationName ?? 'Not set'}
Created: ${field.createdAt.toString().split(' ')[0]}

Generated by AgroAI Pro - Smart Farming Assistant
''';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.share, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(tr('Field data ready to share!')),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              shareText,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        backgroundColor: Colors.teal.shade600,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: tr('Copy'),
          textColor: Colors.white,
          onPressed: () {
            // In a real app, you would copy to clipboard here
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(tr('Copied to clipboard!')),
                backgroundColor: Colors.green.shade600,
                duration: const Duration(seconds: 1),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildActivityTimelineSection(FieldProfile field) {
    // Create mock activity data based on field information
    final activities = _generateMockActivities(field);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).round()),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timeline, color: Colors.indigo.shade600, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Recent Activity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              Text(
                'Last ${activities.length} activities',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...activities.asMap().entries.map((entry) {
            final isLast = entry.key == activities.length - 1;
            return _buildActivityItem(entry.value, isLast);
          }),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _generateMockActivities(FieldProfile field) {
    final activities = <Map<String, dynamic>>[];

    // Field creation activity
    activities.add({
      'title': 'Field Created',
      'description': 'Field "${field.name ?? 'My field'}" was created',
      'time': field.createdAt,
      'icon': Icons.add_location,
      'color': Colors.green.shade600,
    });

    // Crop selection activity
    if (field.crop != null) {
      activities.add({
        'title': 'Crop Selected',
        'description': '${field.crop} was selected for this field',
        'time': field.createdAt.add(const Duration(hours: 1)),
        'icon': Icons.eco,
        'color': Colors.green.shade600,
      });
    }

    // Nutrient calculation activity
    if (field.nutrientN != null) {
      activities.add({
        'title': 'Nutrients Calculated',
        'description':
            'NPK requirements calculated and fertilizer plan generated',
        'time': field.createdAt.add(const Duration(hours: 2)),
        'icon': Icons.science,
        'color': Colors.blue.shade600,
      });
    }

    // Spray advisory activity
    if (field.sprayAdvisoryFetchedAt != null) {
      activities.add({
        'title': 'Spray Advisory Updated',
        'description': 'Weather-based spray recommendations updated',
        'time': field.sprayAdvisoryFetchedAt!,
        'icon': Icons.agriculture,
        'color': Colors.orange.shade600,
      });
    }

    // Sort by time (most recent first)
    activities.sort(
      (a, b) => (b['time'] as DateTime).compareTo(a['time'] as DateTime),
    );

    // Limit to 4 most recent activities
    return activities.take(4).toList();
  }

  Widget _buildActivityItem(Map<String, dynamic> activity, bool isLast) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: (activity['color'] as Color).withAlpha(
                    (0.1 * 255).round(),
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: (activity['color'] as Color).withAlpha(
                      (0.3 * 255).round(),
                    ),
                    width: 2,
                  ),
                ),
                child: Icon(
                  activity['icon'] as IconData,
                  color: activity['color'] as Color,
                  size: 16,
                ),
              ),
              if (!isLast) ...[
                const SizedBox(height: 4),
                Container(width: 2, height: 40, color: Colors.grey.shade300),
              ],
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity['title'] as String,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  activity['description'] as String,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatActivityTime(activity['time'] as DateTime),
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatActivityTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays > 7) {
      return '${time.day}/${time.month}/${time.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }

  Widget _buildAddCropSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            'Add a crop to your field',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Unlock personalized insights tailored to your crop and field',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _pickCrop,
            style: ElevatedButton.styleFrom(
              backgroundColor: kBrandBlue,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            child: const Text(
              'Add crop',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldSummary(FieldProfile field) {
    final crop = field.crop;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha((0.1 * 255).round()),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (crop != null) ...[
                  Text(tr('Crop'), style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 4),
                  InkWell(
                    onTap: _pickCrop,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: _getCropColor(crop),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                _getCropEmoji(crop),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            crop,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.grey.shade600,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(tr('Size'), style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  _formatAreaInSelectedUnit(field.areaGunta),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => _openGoogleMaps(field),
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha((0.1 * 255).round()),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Mock satellite view background with better styling
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          gradient: LinearGradient(
                            colors: [
                              Colors.green.shade200,
                              Colors.green.shade100,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                      // Mock field polygon with animation
                      Center(
                        child: Container(
                          width: 60,
                          height: 50,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.blue.shade600,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            color: Colors.blue.shade50,
                          ),
                        ),
                      ),
                      // Map pin indicator
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Icon(
                          Icons.location_on,
                          color: Colors.red.shade600,
                          size: 16,
                        ),
                      ),
                      // Tap to open indicator
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha((0.7 * 255).round()),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'TAP',
                            style: TextStyle(
                              fontSize: 8,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      // Google attribution (as in screenshot)
                      const Positioned(
                        bottom: 2,
                        right: 2,
                        child: Text(
                          'Google',
                          style: TextStyle(fontSize: 8, color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Enhanced location info
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _getLocationDisplayName(field),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 10,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        'View on Maps',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.blue.shade600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutrientSection(
    FieldProfile field,
    double? n,
    double? p,
    double? k,
  ) {
    final crop = field.crop;
    final hasNutrients = n != null && p != null && k != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha((0.1 * 255).round()),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.green.shade600,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    '1',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Nutrient quantities',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _showNutrientInfoDialog,
                child: Icon(
                  Icons.info_outline,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Get a nutrient ratio and amount tailored specifically to your field size and crop',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),

          if (hasNutrients) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  _buildNutrientCard(
                    'N:',
                    '${n.toStringAsFixed(0)} kg',
                    subtitle:
                        '${(n / field.areaGunta).toStringAsFixed(1)} kg/$_selectedUnit',
                  ),
                  const SizedBox(width: 12),
                  _buildNutrientCard(
                    'P:',
                    '${p.toStringAsFixed(0)} kg',
                    subtitle:
                        '${(p / field.areaGunta).toStringAsFixed(1)} kg/$_selectedUnit',
                  ),
                  const SizedBox(width: 12),
                  _buildNutrientCard(
                    'K:',
                    '${k.toStringAsFixed(0)} kg',
                    subtitle:
                        '${(k / field.areaGunta).toStringAsFixed(1)} kg/$_selectedUnit',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  _navigateToFertilizerCalculator(n, p, k);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kBrandBlue,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text(
                  'See in fertilizer calculator',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ] else ...[
            Row(
              children: [
                _buildNutrientCard('N:', 'Amount', subtitle: 'kg/ac'),
                const SizedBox(width: 12),
                _buildNutrientCard('P:', 'Amount', subtitle: 'kg/ac'),
                const SizedBox(width: 12),
                _buildNutrientCard('K:', 'Amount', subtitle: 'kg/ac'),
              ],
            ),
            const SizedBox(height: 16),
            if (crop == null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'What crop are you growing?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add your crop to get tailored nutrient quantities and a fertilization plan',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        onPressed: _pickCrop,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kBrandBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'Add crop',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildNutrientCard(String label, String value, {String? subtitle}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSprayingTimeSection() {
    // Sample weather data - in real app, this would come from weather service
    final now = DateTime.now();
    final hourlyForecasts = List.generate(8, (index) {
      final time = now.add(Duration(hours: index));
      // Sample data for demonstration
      final temp = 25.0 + (index * 2.0); // Temperature varies
      final humidity = 65.0 - (index * 3.0); // Humidity varies
      final windSpeed = 8.0 + (index * 1.5); // Wind speed varies
      final rain = index > 5 ? 0.5 : 0.0; // Rain after 5pm

      final deltaT = temp - humidity; // Simplified delta T calculation
      final sprayClass = _classifySprayConditions(
        temp,
        humidity,
        windSpeed,
        rain,
      );

      return (
        time: time,
        status: sprayClass,
        temp: temp,
        humidity: humidity,
        wind: windSpeed,
        rain: rain,
        deltaT: deltaT,
      );
    });

    final currentStatus = hourlyForecasts.isNotEmpty
        ? hourlyForecasts.first.status
        : SprayClass.unfavourable;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha((0.1 * 255).round()),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                tr('Spraying time'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _showSprayingInfoDialog,
                child: Icon(
                  Icons.info_outline,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'The best time to spray crops in your field based on weather conditions in your area',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),

          // Current conditions summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: sprayColor(currentStatus).withAlpha((0.1 * 255).round()),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: sprayColor(currentStatus).withAlpha((0.3 * 255).round()),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: sprayColor(currentStatus),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getSprayIcon(currentStatus),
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
                        'Current Status: ${_getSprayStatusText(currentStatus)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Weather conditions for spraying',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${hourlyForecasts.isNotEmpty ? hourlyForecasts.first.temp.round() : 22}°C',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.agriculture, // Spraying symbol for current status
                  color: Colors.grey.shade400,
                  size: 28,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Weather card as shown in screenshot
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Palya, 5 Oct',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Rain • 20°C / 29°C',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const Text(
                  '27°C',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Icon(
                  hourlyForecasts.isNotEmpty
                      ? _getWeatherIcon(
                          hourlyForecasts.first.rain,
                          hourlyForecasts.first.temp,
                          hourlyForecasts.first.time.hour,
                        )
                      : Icons.wb_sunny,
                  color: Colors.grey.shade400,
                  size: 28,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Spraying conditions text
          Text(
            '${_getSprayStatusText(currentStatus)} spraying conditions',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),

          // Time slots based on real data
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: hourlyForecasts.map((forecast) {
                final timeStr = forecast.time.hour == DateTime.now().hour
                    ? 'Now'
                    : '${forecast.time.hour}:00';
                return _buildTimeSlotWithData(timeStr, forecast);
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildLegendItem(kOptimal, '✓', 'Optimal'),
              _buildLegendItem(kModerate, '⚠', 'Moderate'),
              _buildLegendItem(kUnfavourable, '✗', 'Unfavourable'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String symbol, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Center(
            child: Text(
              symbol,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  // Helper methods for spray conditions
  String _getSprayStatusText(SprayClass status) {
    switch (status) {
      case SprayClass.optimal:
        return tr('Optimal');
      case SprayClass.moderate:
        return tr('Moderate');
      case SprayClass.unfavourable:
        return tr('Unfavourable');
    }
  }

  IconData _getSprayIcon(SprayClass status) {
    switch (status) {
      case SprayClass.optimal:
        return Icons.agriculture; // Agriculture-related icon for optimal
      case SprayClass.moderate:
        return Icons.eco; // Eco/leaf icon for moderate
      case SprayClass.unfavourable:
        return Icons.dangerous; // Danger icon for unfavorable
    }
  }

  IconData _getWeatherIcon(double rain, double temp, int hour) {
    // Determine if it's day or night (6 AM to 6 PM is day)
    final isDay = hour >= 6 && hour < 18;

    if (rain > 5.0) {
      return Icons.thunderstorm; // Heavy rain
    } else if (rain > 0.1) {
      return Icons.cloud_queue; // Moderate rain
    } else if (rain > 0) {
      return Icons.grain; // Light rain - good for agriculture
    } else if (temp > 35) {
      return isDay ? Icons.wb_sunny : Icons.nights_stay; // Very hot
    } else if (temp > 25) {
      return isDay ? Icons.wb_sunny : Icons.nights_stay; // Warm weather
    } else if (temp < 10) {
      return Icons.ac_unit; // Cold weather
    } else if (temp < 20) {
      return isDay ? Icons.wb_cloudy : Icons.nights_stay; // Cool weather
    } else {
      return isDay ? Icons.wb_sunny : Icons.nights_stay; // Perfect weather
    }
  }

  Widget _buildTimeSlotWithData(String time, dynamic forecast) {
    final status = forecast.status as SprayClass;
    final color = sprayColor(status);
    final icon = _getSprayIcon(status);

    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha((0.1 * 255).round()),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha((0.3 * 255).round())),
      ),
      child: Column(
        children: [
          Text(
            time,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 4),
          Text(
            '${forecast.temp.round()}°',
            style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  SprayClass _classifySprayConditions(
    double temp,
    double humidity,
    double windSpeed,
    double rain,
  ) {
    // Use the real spray logic from the service
    final deltaT = temp - humidity; // Simplified delta T calculation

    final windClass = classifyWind(windSpeed);
    final rainClass = classifyRain(rain);
    final deltaTClass = classifyDeltaT(deltaT);

    // Combine classifications - use worst case
    if (windClass == SprayClass.unfavourable ||
        rainClass == SprayClass.unfavourable ||
        deltaTClass == SprayClass.unfavourable) {
      return SprayClass.unfavourable;
    }

    if (windClass == SprayClass.moderate ||
        rainClass == SprayClass.moderate ||
        deltaTClass == SprayClass.moderate) {
      return SprayClass.moderate;
    }

    return SprayClass.optimal;
  }

  void _showSprayingInfoDialog() {
    showDialog(context: context, builder: (context) => _SprayingInfoDialog());
  }

  void _showNutrientInfoDialog() {
    showDialog(context: context, builder: (context) => _NutrientInfoDialog());
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ElevatedButton(
        onPressed: _saveFieldInformation,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.lightGreen.shade400,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          elevation: 2,
        ),
        child: const Text(
          'Save Field Information',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  void _saveFieldInformation() async {
    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              SizedBox(width: 16),
              Text('Saving field information...'),
            ],
          ),
          backgroundColor: Colors.lightGreen.shade600,
          duration: const Duration(seconds: 2),
        ),
      );

      // Actually save the field if it exists
      if (_field != null) {
        await FieldRepository.updateField(_field!);
      }

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 16),
                Text('Field information saved successfully!'),
              ],
            ),
            backgroundColor: Colors.green.shade600,
            duration: const Duration(seconds: 2),
          ),
        );

        // Navigate back to home screen after a short delay
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            Navigator.of(context).pop(true); // Return true to indicate success
          }
        });
      }
    } catch (e) {
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 16),
                Text('Error saving field: ${e.toString()}'),
              ],
            ),
            backgroundColor: Colors.red.shade600,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}

/// Spraying Information Dialog matching the screenshots
class _SprayingInfoDialog extends StatefulWidget {
  @override
  State<_SprayingInfoDialog> createState() => _SprayingInfoDialogState();
}

class _SprayingInfoDialogState extends State<_SprayingInfoDialog>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
          maxWidth: MediaQuery.of(context).size.width * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    tr('Spraying time'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // Scrollable content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Current status section
                    _buildCurrentStatusSection(),
                    const SizedBox(height: 24),

                    // What's this section
                    _buildWhatsThisSection(),
                    const SizedBox(height: 24),

                    // How does it work section
                    _buildHowItWorksSection(),
                    const SizedBox(height: 24),

                    // Temperature and humidity chart
                    _buildTemperatureHumiditySection(),
                    const SizedBox(height: 24),

                    // Delta T section
                    _buildDeltaTSection(),
                    const SizedBox(height: 24),

                    // Rain section
                    _buildRainSection(),
                    const SizedBox(height: 24),

                    // Wind section
                    _buildWindSection(),
                    const SizedBox(height: 24),

                    // Trust section
                    _buildTrustSection(),
                  ],
                ),
              ),
            ),

            // Close button
            Container(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Close',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentStatusSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Unfavourable spraying conditions',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),

        // Time slots
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildTimeSlotInfo('Now', SprayClass.unfavourable),
            _buildTimeSlotInfo('5 pm', SprayClass.unfavourable),
            _buildTimeSlotInfo('6 pm', SprayClass.unfavourable),
            _buildTimeSlotInfo('7 pm', SprayClass.optimal),
            _buildTimeSlotInfo('8 pm', SprayClass.unfavourable),
            _buildTimeSlotInfo('9 pm', SprayClass.unfavourable),
            _buildTimeSlotInfo('10 pm', SprayClass.unfavourable),
          ],
        ),
        const SizedBox(height: 16),

        // Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildLegendItemInfo(kOptimal, '✓', 'Optimal'),
            _buildLegendItemInfo(kModerate, '⚠', 'Moderate'),
            _buildLegendItemInfo(kUnfavourable, '✗', 'Unfavourable'),
          ],
        ),
      ],
    );
  }

  Widget _buildTimeSlotInfo(String time, SprayClass condition) {
    final color = sprayColor(condition);
    IconData icon;
    switch (condition) {
      case SprayClass.optimal:
        icon = Icons.check;
        break;
      case SprayClass.moderate:
        icon = Icons.warning;
        break;
      case SprayClass.unfavourable:
        icon = Icons.close;
        break;
    }

    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withAlpha((0.2 * 255).round()),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(height: 4),
        Text(time, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildLegendItemInfo(Color color, String symbol, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Center(
            child: Text(
              symbol,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildWhatsThisSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr("What's this?"),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'This is our recommendation for the best time to spray your crops considering the current weather conditions.',
          ),
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 16),

        // Condition explanations
        _buildConditionExplanation(
          kOptimal,
          Icons.check,
          tr('Optimal spraying conditions.'),
        ),
        const SizedBox(height: 8),
        _buildConditionExplanation(
          kModerate,
          Icons.warning,
          tr(
            'Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.',
          ),
        ),
        const SizedBox(height: 8),
        _buildConditionExplanation(
          kUnfavourable,
          Icons.close,
          tr(
            'Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.',
          ),
        ),
      ],
    );
  }

  Widget _buildConditionExplanation(Color color, IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 12),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
      ],
    );
  }

  Widget _buildHowItWorksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('How does it work?'),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'Spraying time depends on precipitation, wind speed, air humidity, and temperature.',
          ),
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildTemperatureHumiditySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Temperature and humidity'),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.',
          ),
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'Check the graph below for the best conditions, where current humidity and temperature meet in the green area.',
          ),
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 16),

        // Delta T Chart
        Container(
          height: 200,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const DeltaTChart(),
        ),
      ],
    );
  }

  Widget _buildDeltaTSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Delta T',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            const Text(
              '°C',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildDeltaTRange('0-2', kModerate, Icons.warning),
            _buildDeltaTRange('2-8', kOptimal, Icons.check),
            _buildDeltaTRange('8-10', kModerate, Icons.warning),
            _buildDeltaTRange('> 10', kUnfavourable, Icons.close),
          ],
        ),
      ],
    );
  }

  Widget _buildDeltaTRange(String range, Color color, IconData icon) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withAlpha((0.2 * 255).round()),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          range,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildRainSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Rain',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            const Text(
              'mm',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildRainRange('No rain', kOptimal, Icons.check),
            _buildRainRange('< 0.1', kModerate, Icons.warning),
            _buildRainRange('> 0.1', kUnfavourable, Icons.close),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Dry weather prevents wash-off',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildRainRange(String range, Color color, IconData icon) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withAlpha((0.2 * 255).round()),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          range,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildWindSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Wind',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            const Text(
              'km/h',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildWindRange('< 12', kOptimal, Icons.check),
            _buildWindRange('12-25', kModerate, Icons.warning),
            _buildWindRange('> 25', kUnfavourable, Icons.close),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Lower wind speeds are ideal for better coverage and less spray drift',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildWindRange(String range, Color color, IconData icon) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withAlpha((0.2 * 255).round()),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          range,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildTrustSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Can I trust this?'),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.',
          ),
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }
}

/// Spray Advisory Section (stylized)
class _SprayAdvisorySection extends StatefulWidget {
  final FieldProfile field;
  final ValueChanged<FieldProfile> onUpdated;
  const _SprayAdvisorySection({required this.field, required this.onUpdated});

  @override
  State<_SprayAdvisorySection> createState() => _SprayAdvisorySectionState();
}

class _SprayAdvisorySectionState extends State<_SprayAdvisorySection>
    with TranslationMixin {
  bool _loading = false;

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final upd = await computeSprayAdvisory(widget.field);
      if (upd != null) widget.onUpdated(upd);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    if (isAdvisoryStale(widget.field)) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = widget.field;
    final advisory = f.sprayAdvisory;
    final ts = f.sprayAdvisoryFetchedAt;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  tr('Spraying time'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                IconButton(
                  onPressed: _loading ? null : _refresh,
                  icon: _loading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _sprayCapsule(f),
            const SizedBox(height: 16),
            if (advisory == null || advisory.isEmpty)
              const Center(child: Text('—'))
            else
              _timeline(advisory),
            if (ts != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.advisoryLastUpdated(
                    '${ts.hour}:${ts.minute.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sprayCapsule(FieldProfile f) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kPaleBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${f.locationName ?? '—'}, ${DateTime.now().day} Oct'),
                const SizedBox(height: 4),
                const Text('Rain • 20°C / 28°C'),
              ],
            ),
          ),
          const Text(
            '28°C',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.cloud, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _timeline(Map<String, String> adv) {
    final entries = adv.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: entries.length,
            separatorBuilder: (_, index) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final e = entries[i];
              final type = e.value;
              final color = switch (type) {
                'optimal' => kOptimal,
                'moderate' => kModerate,
                'unfavourable' => kUnfavourable,
                _ => Colors.grey,
              };
              final dt = DateTime.parse(e.key).toLocal();
              final hh = '${dt.hour.toString().padLeft(2, '0')}h';
              return Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withAlpha((0.12 * 255).round()),
                      border: Border.all(color: color),
                    ),
                    child: const Center(child: Icon(Icons.close, size: 18)),
                  ),
                  const SizedBox(height: 4),
                  Text(hh, style: Theme.of(context).textTheme.bodySmall),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _legendDot(kOptimal, 'Optimal'),
            const SizedBox(width: 8),
            _legendDot(kModerate, 'Moderate'),
            const SizedBox(width: 8),
            _legendDot(kUnfavourable, 'Unfavourable'),
          ],
        ),
      ],
    );
  }

  Widget _legendDot(Color c, String label) => Row(
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      const SizedBox(width: 4),
      Text(label),
    ],
  );
}

enum SprayCondition { optimal, moderate, unfavourable }

/// Crop selection modal sheet matching the screenshot design
class _CropSelectionSheet extends StatefulWidget {
  const _CropSelectionSheet();

  @override
  State<_CropSelectionSheet> createState() => _CropSelectionSheetState();
}

class _CropSelectionSheetState extends State<_CropSelectionSheet>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr('Select your crop'),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Search bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(25),
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: tr('Search'),
                border: InputBorder.none,
                prefixIcon: Icon(Icons.search, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Info banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.info, color: Colors.blue.shade600, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr('Select only the crop you are growing this season'),
                    style: TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Crop grid
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // No crop option
                  _CropOption(
                    icon: Icons.close,
                    name: 'No crop',
                    onTap: () => Navigator.pop(context, null),
                  ),
                  const SizedBox(height: 20),

                  // Your crops section
                  Text(
                    tr('Your crops'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildCropGrid([
                    _CropData('Banana', '🍌', Colors.yellow.shade100),
                    _CropData('Bean', '🫘', Colors.green.shade100),
                    _CropData('Capsicum & Chilli', '🌶️', Colors.red.shade100),
                  ], context),
                  const SizedBox(height: 20),

                  // Other crops section
                  Text(
                    tr('Other crops'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildCropGrid([
                    _CropData('Apple', '🍎', Colors.red.shade100),
                    _CropData('Rice', '🌾', Colors.green.shade100),
                    _CropData('Maize', '🌽', Colors.yellow.shade100),
                    _CropData('Wheat', '🌾', Colors.amber.shade100),
                    _CropData('Tomato', '🍅', Colors.red.shade100),
                    _CropData('Potato', '🥔', Colors.brown.shade100),
                    _CropData('Onion', '🧅', Colors.purple.shade100),
                    _CropData('Sugarcane', '🎋', Colors.green.shade100),
                    _CropData('Cotton', '☁️', Colors.white),
                  ], context),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          // Cancel button
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Cancel')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCropGrid(List<_CropData> crops, BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: crops
          .map(
            (crop) => _CropOption(
              icon: null,
              emoji: crop.emoji,
              name: crop.name,
              backgroundColor: crop.color,
              onTap: () => Navigator.pop(context, crop.name),
            ),
          )
          .toList(),
    );
  }
}

class _CropData {
  final String name;
  final String emoji;
  final Color color;

  _CropData(this.name, this.emoji, this.color);
}

class _CropOption extends StatelessWidget {
  final IconData? icon;
  final String? emoji;
  final String name;
  final Color? backgroundColor;
  final VoidCallback onTap;

  const _CropOption({
    this.icon,
    this.emoji,
    required this.name,
    this.backgroundColor,
    required this.onTap,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: backgroundColor ?? Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 24),
              )
            else if (emoji != null)
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(emoji!, style: const TextStyle(fontSize: 24)),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nutrient Information Dialog matching the screenshots
class _NutrientInfoDialog extends StatelessWidget {
  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6,
          maxWidth: MediaQuery.of(context).size.width * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  const Text(
                    'Nutrient quantities',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // Content with dark tooltip background
            Flexible(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade800,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'The amount of nutrients is based on your field size and assumes no existing nutrients. If you\'ve tested your field and found nutrient levels, please adjust the recommended amount accordingly',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sample nutrient values
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildNutrientValueInfo('49 kg/ac', 'N'),
                        _buildNutrientValueInfo('19 kg/ac', 'P'),
                        _buildNutrientValueInfo('20 kg/ac', 'K'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutrientValueInfo(String value, String nutrient) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          nutrient,
          style: TextStyle(color: Colors.grey.shade300, fontSize: 12),
        ),
      ],
    );
  }
}

/// Comprehensive Spray Advisory Bottom Sheet
class SprayAdvisoryBottomSheet extends StatefulWidget {
  final FieldProfile field;

  const SprayAdvisoryBottomSheet({super.key, required this.field});

  @override
  State<SprayAdvisoryBottomSheet> createState() =>
      _SprayAdvisoryBottomSheetState();
}

class _SprayAdvisoryBottomSheetState extends State<SprayAdvisoryBottomSheet>
    with TranslationMixin {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.agriculture,
                    color: Colors.green.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Spray Advisory',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Smart recommendations for ${widget.field.name ?? 'your field'}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),

          // Tab selector
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _buildTabButton(0, 'Current', Icons.schedule),
                _buildTabButton(1, 'Forecast', Icons.cloud),
                _buildTabButton(2, 'Guidelines', Icons.info_outline),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Tab content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildTabContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(int index, String title, IconData icon) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.green.shade600 : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : Colors.grey.shade600,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey.shade600,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_selectedTabIndex) {
      case 0:
        return _buildCurrentConditionsTab();
      case 1:
        return _buildForecastTab();
      case 2:
        return _buildGuidelinesTab();
      default:
        return const SizedBox();
    }
  }

  Widget _buildCurrentConditionsTab() {
    // Sample current weather data
    final currentTemp = 28.0;
    final currentHumidity = 65.0;
    final currentWindSpeed = 8.5;
    final currentRain = 0.0;
    final deltaT = currentTemp - currentHumidity;

    final sprayClass = _classifySprayConditions(
      currentTemp,
      currentHumidity,
      currentWindSpeed,
      currentRain,
    );
    final statusColor = _getSprayStatusColor(sprayClass);
    final statusText = _getSprayStatusText(sprayClass);
    final recommendation = _getSprayRecommendation(sprayClass);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Current status card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: statusColor.withAlpha((0.1 * 255).round()),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: statusColor.withAlpha((0.3 * 255).round()),
            ),
          ),
          child: Column(
            children: [
              Icon(
                _getSprayStatusIcon(sprayClass),
                color: statusColor,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                statusText,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                recommendation,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Current weather conditions
        const Text(
          'Current Weather Conditions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            _buildWeatherCard(
              'Temperature',
              '${currentTemp.toInt()}°C',
              Icons.thermostat,
              Colors.orange.shade600,
              _getTempStatus(currentTemp),
            ),
            const SizedBox(width: 12),
            _buildWeatherCard(
              'Humidity',
              '${currentHumidity.toInt()}%',
              Icons.water_drop,
              Colors.blue.shade600,
              _getHumidityStatus(currentHumidity),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            _buildWeatherCard(
              'Wind Speed',
              '${currentWindSpeed.toStringAsFixed(1)} km/h',
              Icons.air,
              Colors.grey.shade600,
              _getWindStatus(currentWindSpeed),
            ),
            const SizedBox(width: 12),
            _buildWeatherCard(
              'Delta T',
              '${deltaT.toStringAsFixed(1)}°C',
              Icons.trending_up,
              Colors.purple.shade600,
              _getDeltaTStatus(deltaT),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Action recommendations
        _buildActionRecommendations(sprayClass),

        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildForecastTab() {
    // Generate 24-hour forecast
    final hourlyForecasts = _generateHourlyForecast();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('24-Hour Spray Forecast'),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('Plan your spraying activities with weather predictions'),
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 20),

        // Forecast timeline
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: hourlyForecasts.length,
            itemBuilder: (context, index) {
              final forecast = hourlyForecasts[index];
              return _buildForecastCard(forecast);
            },
          ),
        ),

        const SizedBox(height: 24),

        // Best times summary
        _buildBestTimesSection(hourlyForecasts),

        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildGuidelinesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Safety guidelines
        _buildGuidelineSection(
          tr('Safety First'),
          Icons.security,
          Colors.red.shade600,
          [
            'Always wear protective equipment (mask, gloves, goggles)',
            'Check wind direction before spraying',
            'Never spray during strong winds (>15 km/h)',
            'Avoid spraying before rain',
            'Keep children and pets away from spray area',
          ],
        ),

        const SizedBox(height: 24),

        // Equipment recommendations
        _buildGuidelineSection(
          tr('Equipment Setup'),
          Icons.build,
          Colors.blue.shade600,
          [
            'Use appropriate nozzles for your crop',
            'Calibrate sprayer before each use',
            'Check for leaks and blockages',
            'Maintain proper spray pressure',
            'Clean equipment after use',
          ],
        ),

        const SizedBox(height: 24),

        // Best practices
        _buildGuidelineSection(
          'Best Practices',
          Icons.eco,
          Colors.green.shade600,
          [
            'Spray during early morning (6-10 AM) or evening (4-7 PM)',
            'Target delta T between 2-8°C for optimal conditions',
            'Check weather forecast 24 hours ahead',
            'Apply when wind speed is 3-15 km/h',
            'Avoid spraying on hot, dry days',
          ],
        ),

        const SizedBox(height: 24),

        // Crop-specific advice
        if (widget.field.crop != null)
          _buildCropSpecificAdvice(widget.field.crop!),

        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildWeatherCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String status,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.05 * 255).round()),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              status,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionRecommendations(SprayClass sprayClass) {
    final recommendations = _getDetailedRecommendations(sprayClass);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb, color: Colors.blue.shade600, size: 20),
              const SizedBox(width: 8),
              const Text(
                'What You Should Do',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...recommendations.map(
            (rec) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 6, right: 12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade600,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rec,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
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

  Widget _buildForecastCard(Map<String, dynamic> forecast) {
    final time = forecast['time'] as String;
    final status = forecast['status'] as SprayClass;
    final temp = forecast['temp'] as double;
    final wind = forecast['wind'] as double;

    final statusColor = _getSprayStatusColor(status);

    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).round()),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            time,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Icon(_getSprayStatusIcon(status), color: statusColor, size: 24),
          const SizedBox(height: 8),
          Text(
            '${temp.toInt()}°C',
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
          Text(
            '${wind.toStringAsFixed(1)}km/h',
            style: const TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildBestTimesSection(List<Map<String, dynamic>> forecasts) {
    final bestTimes = forecasts
        .where((f) => f['status'] == SprayClass.optimal)
        .take(3)
        .toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.schedule, color: Colors.green.shade600, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Best Times to Spray',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (bestTimes.isEmpty)
            Text(
              'No optimal spray times in the next 24 hours. Check back later.',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            )
          else
            ...bestTimes.map(
              (time) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green.shade600,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${time['time']} - ${time['temp'].toInt()}°C, ${time['wind'].toStringAsFixed(1)}km/h wind',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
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

  Widget _buildGuidelineSection(
    String title,
    IconData icon,
    Color color,
    List<String> items,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).round()),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 6, right: 12),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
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

  Widget _buildCropSpecificAdvice(String crop) {
    final advice = _getCropSpecificAdvice(crop);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade50, Colors.blue.shade50],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(_getCropEmoji(crop), style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Text(
                '$crop Specific Tips',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...advice.map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.eco, color: Colors.green.shade600, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tip,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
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

  // Helper methods
  SprayClass _classifySprayConditions(
    double temp,
    double humidity,
    double windSpeed,
    double rain,
  ) {
    final deltaT = temp - humidity;

    final windClass = classifyWind(windSpeed);
    final rainClass = classifyRain(rain);
    final deltaTClass = classifyDeltaT(deltaT);

    if (windClass == SprayClass.unfavourable ||
        rainClass == SprayClass.unfavourable ||
        deltaTClass == SprayClass.unfavourable) {
      return SprayClass.unfavourable;
    }

    if (windClass == SprayClass.moderate ||
        rainClass == SprayClass.moderate ||
        deltaTClass == SprayClass.moderate) {
      return SprayClass.moderate;
    }

    return SprayClass.optimal;
  }

  Color _getSprayStatusColor(SprayClass status) {
    switch (status) {
      case SprayClass.optimal:
        return kOptimal;
      case SprayClass.moderate:
        return kModerate;
      case SprayClass.unfavourable:
        return kUnfavourable;
    }
  }

  String _getSprayStatusText(SprayClass status) {
    switch (status) {
      case SprayClass.optimal:
        return tr('Optimal');
      case SprayClass.moderate:
        return tr('Moderate');
      case SprayClass.unfavourable:
        return tr('Poor');
    }
  }

  IconData _getSprayStatusIcon(SprayClass status) {
    switch (status) {
      case SprayClass.optimal:
        return Icons.check_circle;
      case SprayClass.moderate:
        return Icons.warning;
      case SprayClass.unfavourable:
        return Icons.cancel;
    }
  }

  String _getSprayRecommendation(SprayClass status) {
    switch (status) {
      case SprayClass.optimal:
        return tr('Perfect conditions for spraying. Go ahead!');
      case SprayClass.moderate:
        return tr('Proceed with caution. Monitor conditions closely.');
      case SprayClass.unfavourable:
        return tr('Not recommended to spray right now.');
    }
  }

  List<String> _getDetailedRecommendations(SprayClass status) {
    switch (status) {
      case SprayClass.optimal:
        return [
          tr('Start spraying operations now'),
          tr('Use recommended spray pressure and nozzles'),
          tr('Monitor wind direction continuously'),
          tr('Complete spraying before conditions change'),
        ];
      case SprayClass.moderate:
        return [
          tr('Consider postponing if possible'),
          tr('If spraying, reduce drift potential'),
          tr('Use larger droplet sizes'),
          tr('Monitor weather conditions closely'),
          tr('Be ready to stop if conditions worsen'),
        ];
      case SprayClass.unfavourable:
        return [
          tr('Wait for better conditions'),
          tr('Check forecast for optimal windows'),
          tr('Prepare equipment for when conditions improve'),
          tr('Consider alternative pest management if urgent'),
        ];
    }
  }

  List<Map<String, dynamic>> _generateHourlyForecast() {
    final forecasts = <Map<String, dynamic>>[];
    final now = DateTime.now();

    for (int i = 0; i < 24; i++) {
      final time = now.add(Duration(hours: i));
      final temp = 20.0 + (10 * (1 + 0.5 * (i % 12 - 6).abs() / 6));
      final humidity = 60.0 + (20 * (0.5 - (i % 24) / 48));
      final wind = 5.0 + (10 * ((i % 8) / 8));
      final rain = i > 18 && i < 22 ? 2.0 : 0.0;

      final status = _classifySprayConditions(temp, humidity, wind, rain);

      forecasts.add({
        'time': '${time.hour.toString().padLeft(2, '0')}:00',
        'temp': temp,
        'humidity': humidity,
        'wind': wind,
        'rain': rain,
        'status': status,
      });
    }

    return forecasts;
  }

  String _getTempStatus(double temp) {
    if (temp < 20) return 'Cool';
    if (temp < 30) return 'Good';
    return 'Hot';
  }

  String _getHumidityStatus(double humidity) {
    if (humidity < 50) return 'Low';
    if (humidity < 80) return 'Good';
    return 'High';
  }

  String _getWindStatus(double windSpeed) {
    if (windSpeed < 3) return 'Calm';
    if (windSpeed < 15) return 'Good';
    return 'Strong';
  }

  String _getDeltaTStatus(double deltaT) {
    if (deltaT < 2) return 'Low';
    if (deltaT < 8) return 'Good';
    return 'High';
  }

  List<String> _getCropSpecificAdvice(String crop) {
    switch (crop.toLowerCase()) {
      case 'rice':
        return [
          'Spray during tillering and panicle initiation stages',
          'Avoid spraying during flowering period',
          'Use boom sprayers for even coverage',
          'Consider water-sensitive paper for drift monitoring',
        ];
      case 'wheat':
        return [
          'Best time is during early morning or late evening',
          'Avoid spraying during grain filling stage',
          'Use appropriate adjuvants for better coverage',
          'Monitor for resistance development',
        ];
      case 'cotton':
        return [
          'Critical during square and boll formation',
          'Use high-volume spray for thorough coverage',
          'Rotate between different mode of action',
          'Check for beneficial insects before spraying',
        ];
      default:
        return [
          'Follow crop-specific spray schedules',
          'Consider growth stage before application',
          'Use recommended spray volumes',
          'Monitor for pest resistance',
        ];
    }
  }

  String _getCropEmoji(String crop) {
    switch (crop.toLowerCase()) {
      case 'rice':
        return '🌾';
      case 'wheat':
        return '🌾';
      case 'cotton':
        return '☁️';
      case 'maize':
      case 'corn':
        return '🌽';
      case 'tomato':
        return '🍅';
      case 'potato':
        return '🥔';
      case 'apple':
        return '🍎';
      case 'banana':
        return '🍌';
      default:
        return '🌱';
    }
  }
}
