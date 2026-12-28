// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';
import 'services/scholarship_service.dart';

class ScholarshipScreen extends StatefulWidget {
  const ScholarshipScreen({super.key});

  @override
  State<ScholarshipScreen> createState() => _ScholarshipScreenState();
}

class _ScholarshipScreenState extends State<ScholarshipScreen>
    with TranslationMixin {
  final ScholarshipService _scholarshipService = ScholarshipService();
  List<Scholarship> _scholarships = [];
  List<Scholarship> _filteredScholarships = [];
  bool _isLoading = false;
  String _fieldOfStudy = 'Agriculture';
  String _selectedType = 'All';
  String _searchQuery = '';
  DateTime? _lastUpdated;

  final List<String> _types = ['All', 'Government', 'Private', 'International'];

  @override
  void initState() {
    super.initState();
    _preloadScholarshipTranslations();
    _loadProfile();
  }

  void _preloadScholarshipTranslations() {
    // Screen title and actions
    tr('Scholarships');
    tr('Refresh');

    // Header section
    tr('Personalized for');
    tr('Last updated');
    tr('AI Generated');

    // Search and filter
    tr('Search scholarships...');
    tr('All');
    tr('Government');
    tr('Private');
    tr('International');

    // Results and actions
    tr('scholarships found');
    tr('Get New');
    tr('Generating personalized scholarships...');
    tr('This may take a few moments');
    tr('No scholarships found');

    // Scholarship card sections
    tr('Application Deadline');
    tr('Details');
    tr('Apply');

    // Detail dialog sections
    tr('Provider');
    tr('Type');
    tr('Amount');
    tr('Number of Awards');
    tr('Renewable');
    tr('Eligibility:');
    tr('Benefits:');
    tr('Required Documents:');
    tr('Application Process');
    tr('Selection Criteria');
    tr('Website:');
    tr('Copy URL');
    tr('Close');
    tr('Visit Website');

    // Common scholarship terms
    tr('Yes');
    tr('No');
    tr('per year');
    tr('one-time');
    tr('varies');

    // Eligible levels
    tr('Undergraduate');
    tr('Graduate');
    tr('Postgraduate');
    tr('PhD');
    tr('Master\'s');
    tr('Bachelor\'s');
    tr('Doctoral');
    tr('Research');
    tr('All Levels');

    // Scholarship types (repeated for consistency)
    tr('Merit-based');
    tr('Need-based');
    tr('Research Grant');
    tr('Fellowship');
    tr('Assistantship');
    tr('Tuition Waiver');
    tr('Full Scholarship');
    tr('Partial Scholarship');

    // Application process terms
    tr('Online Application');
    tr('Email Application');
    tr('Postal Application');
    tr('In-person Application');
    tr('Application Form');
    tr('Submit Online');
    tr('Download Form');

    // Required documents
    tr('Academic Transcripts');
    tr('Recommendation Letters');
    tr('Statement of Purpose');
    tr('Research Proposal');
    tr('CV/Resume');
    tr('Passport Copy');
    tr('Income Certificate');
    tr('Caste Certificate');
    tr('Domicile Certificate');
    tr('Aadhar Card');
    tr('Bank Details');
    tr('Passport Size Photos');
    tr('Mark Sheets');
    tr('Degree Certificates');
    tr('Identity Proof');
    tr('Address Proof');
    tr('Age Proof');
    tr('Medical Certificate');
    tr('Migration Certificate');
    tr('Transfer Certificate');
    tr('Character Certificate');

    // Eligibility criteria
    tr('Minimum GPA');
    tr('Age Limit');
    tr('Indian Citizen');
    tr('State Domicile');
    tr('Annual Family Income');
    tr('Merit Student');
    tr('First Generation Learner');
    tr('Rural Background');
    tr('Girl Student');
    tr('Minority Community');
    tr('SC/ST/OBC Category');
    tr('PWD (Persons with Disabilities)');
    tr('BPL Family');
    tr('Single Parent Family');

    // Benefits
    tr('Tuition Fee Coverage');
    tr('Hostel Fee Coverage');
    tr('Monthly Stipend');
    tr('Book Allowance');
    tr('Travel Allowance');
    tr('Laptop/Equipment Grant');
    tr('Research Grant');
    tr('Conference Funding');
    tr('Internship Support');
    tr('Living Expenses');
    tr('Health Insurance');
    tr('Mentorship Program');
    tr('Career Guidance');
    tr('Placement Assistance');

    // Selection criteria
    tr('Academic Excellence');
    tr('Research Potential');
    tr('Leadership Skills');
    tr('Community Service');
    tr('Extracurricular Activities');
    tr('Financial Need');
    tr('Interview Performance');
    tr('Written Test');
    tr('Group Discussion');
    tr('Portfolio Review');

    // Amounts
    tr('₹10,000 - ₹50,000');
    tr('₹50,000 - ₹1,00,000');
    tr('₹1,00,000 - ₹2,00,000');
    tr('₹2,00,000+');
    tr('Full Tuition');
    tr('Upto');
    tr('Maximum');
    tr('Minimum');

    // Time periods
    tr('Per Semester');
    tr('Per Year');
    tr('One Time');
    tr('Throughout Course');
    tr('Duration of Study');

    // Deadlines
    tr('Rolling Basis');
    tr('Open');
    tr('Closed');
    tr('Extended');
    tr('Soon');
    tr('January');
    tr('February');
    tr('March');
    tr('April');
    tr('May');
    tr('June');
    tr('July');
    tr('August');
    tr('September');
    tr('October');
    tr('November');
    tr('December');

    // Providers
    tr('Ministry of Education');
    tr('UGC');
    tr('ICAR');
    tr('State Government');
    tr('Central Government');
    tr('University');
    tr('College');
    tr('Private Foundation');
    tr('NGO');
    tr('Corporate');
    tr('International Organization');
    tr('Embassy');
    tr('Trust');

    // Status messages
    tr('Failed to load scholarships');
    tr('Could not open');
    tr('Copied to clipboard');
    tr('Loading...');
    tr('Error');
    tr('Success');
    tr('Try Again');

    // Field of study
    tr('Agriculture');
    tr('Agricultural Engineering');
    tr('Horticulture');
    tr('Animal Husbandry');
    tr('Veterinary Science');
    tr('Forestry');
    tr('Fisheries');
    tr('Agricultural Economics');
    tr('Agronomy');
    tr('Soil Science');
    tr('Plant Pathology');
    tr('Entomology');
    tr('Plant Breeding');
    tr('Biotechnology');

    // Additional UI elements
    tr('Number of scholarships');
    tr('Awards available');
    tr('Apply now');
    tr('Learn more');
    tr('View details');
    tr('Share');
    tr('Save');
    tr('Bookmark');
    tr('Favorite');
    tr('Compare');
    tr('Filter');
    tr('Sort by');
    tr('Relevance');
    tr('Amount');
    tr('Deadline');
    tr('Newest');
    tr('Popular');

    debugPrint('✅ Scholarship Screen: All translations preloaded');
  }

  Future<void> _loadProfile() async {
    final profile = await LocalStore.loadProfile();
    final fieldOfStudy = profile?['fieldOfStudy']?.toString() ?? 'Agriculture';

    setState(() {
      _fieldOfStudy = fieldOfStudy;
    });

    // Check if we have cached scholarships from today
    await _checkCachedScholarships();
  }

  Future<void> _checkCachedScholarships() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedDate = prefs.getString('scholarships_cache_date');
    final cachedData = prefs.getString('scholarships_cache_data');

    final today = DateTime.now().toIso8601String().split('T')[0];

    if (cachedDate == today && cachedData != null) {
      // Load from cache
      try {
        final List<dynamic> jsonList = json.decode(cachedData);
        final scholarships = jsonList
            .map((item) => Scholarship.fromJson(item as Map<String, dynamic>))
            .toList();

        setState(() {
          _scholarships = scholarships;
          _filteredScholarships = scholarships;
          _lastUpdated = cachedDate != null ? DateTime.parse(cachedDate) : null;
        });
      } catch (e) {
        // Cache corrupted, fetch new data
        await _fetchScholarships();
      }
    } else {
      // Fetch new data
      await _fetchScholarships();
    }
  }

  Future<void> _fetchScholarships() async {
    setState(() => _isLoading = true);

    try {
      final scholarships = await _scholarshipService.generateScholarships(
        _fieldOfStudy,
      );

      // Cache the results
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().split('T')[0];
      final jsonData = json.encode(
        scholarships.map((s) => s.toJson()).toList(),
      );

      await prefs.setString('scholarships_cache_date', today);
      await prefs.setString('scholarships_cache_data', jsonData);

      setState(() {
        _scholarships = scholarships;
        _filteredScholarships = scholarships;
        _lastUpdated = DateTime.now();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load scholarships: $e')),
        );
      }
    }
  }

  void _filterScholarships() {
    var filtered = _scholarships;

    // Filter by type
    if (_selectedType != 'All') {
      filtered = filtered
          .where((scholarship) => scholarship.type == _selectedType)
          .toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((scholarship) {
        final query = _searchQuery.toLowerCase();
        return scholarship.name.toLowerCase().contains(query) ||
            scholarship.provider.toLowerCase().contains(query) ||
            scholarship.description.toLowerCase().contains(query);
      }).toList();
    }

    setState(() => _filteredScholarships = filtered);
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open $url')));
      }
    }
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Scholarships')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchScholarships,
            tooltip: tr('Refresh'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Header with field of study and last updated
          Container(
            padding: const EdgeInsets.all(16),
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.school,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${tr("Personalized for")}: $_fieldOfStudy',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_lastUpdated != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.update,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${tr("Last updated")}: ${_lastUpdated!.day}/${_lastUpdated!.month}/${_lastUpdated!.year}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              size: 12,
                              color: Colors.green,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'AI Generated',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: tr('Search scholarships...'),
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
                _filterScholarships();
              },
            ),
          ),

          // Type Filter
          SizedBox(
            height: 50,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _types.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final type = _types[i];
                final isSelected = type == _selectedType;
                return FilterChip(
                  label: Text(type),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() => _selectedType = type);
                    _filterScholarships();
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // Results Count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  '${_filteredScholarships.length} ${tr("scholarships found")}',
                  style: theme.textTheme.bodySmall,
                ),
                const Spacer(),
                if (_scholarships.isNotEmpty)
                  TextButton.icon(
                    onPressed: () async {
                      // Clear cache and fetch new data
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.remove('scholarships_cache_date');
                      await prefs.remove('scholarships_cache_data');
                      await _fetchScholarships();
                    },
                    icon: const Icon(Icons.refresh, size: 16),
                    label: Text(
                      tr('Get New'),
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Scholarship List
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          tr('Generating personalized scholarships...'),
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr('This may take a few moments'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                : _filteredScholarships.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(tr('No scholarships found')),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: _fetchScholarships,
                          icon: const Icon(Icons.refresh),
                          label: Text(tr('Refresh')),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredScholarships.length,
                    itemBuilder: (ctx, i) {
                      return _buildScholarshipCard(_filteredScholarships[i]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildScholarshipCard(Scholarship scholarship) {
    final theme = Theme.of(context);
    final typeColor = _getTypeColor(scholarship.type);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with type badge
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: typeColor.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        scholarship.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: typeColor),
                      ),
                      child: Text(
                        scholarship.type,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: typeColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.business, size: 16, color: typeColor),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        scholarship.provider,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: typeColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Amount and Renewable
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.green.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.payments,
                              color: Colors.green,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                scholarship.amount,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: Colors.green.shade800,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: scholarship.renewable.toLowerCase() == 'yes'
                            ? Colors.blue.withValues(alpha: 0.1)
                            : Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: scholarship.renewable.toLowerCase() == 'yes'
                              ? Colors.blue.withValues(alpha: 0.3)
                              : Colors.grey.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            scholarship.renewable.toLowerCase() == 'yes'
                                ? Icons.refresh
                                : Icons.timer,
                            size: 20,
                            color: scholarship.renewable.toLowerCase() == 'yes'
                                ? Colors.blue
                                : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            scholarship.renewable,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  scholarship.description,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),

                // Eligible Levels
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: scholarship.eligibleLevels.map((level) {
                    return Chip(
                      label: Text(level),
                      visualDensity: VisualDensity.compact,
                      labelStyle: theme.textTheme.labelSmall,
                      backgroundColor: Colors.purple.withValues(alpha: 0.1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // Deadline
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.alarm, color: Colors.orange, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Application Deadline'),
                              style: theme.textTheme.labelSmall,
                            ),
                            Text(
                              scholarship.applicationDeadline,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.orange.shade800,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showDetailsDialog(scholarship),
                        icon: const Icon(Icons.info_outline, size: 18),
                        label: Text(tr('Details')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _openUrl(scholarship.websiteUrl),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: Text(tr('Apply')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showDetailsDialog(Scholarship scholarship) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(scholarship.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailSection(tr('Provider'), scholarship.provider),
              _buildDetailSection(tr('Type'), scholarship.type),
              _buildDetailSection(tr('Amount'), scholarship.amount),
              _buildDetailSection(
                tr('Number of Awards'),
                scholarship.numberOfScholarships,
              ),
              _buildDetailSection(tr('Renewable'), scholarship.renewable),
              const SizedBox(height: 12),
              Text(
                tr('Eligibility:'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              ...scholarship.eligibility.map(
                (req) => Padding(
                  padding: const EdgeInsets.only(left: 8, top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(req)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr('Benefits:'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              ...scholarship.benefits.map(
                (benefit) => Padding(
                  padding: const EdgeInsets.only(left: 8, top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 16,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 4),
                      Expanded(child: Text(benefit)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr('Required Documents:'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              ...scholarship.requiredDocuments.map(
                (doc) => Padding(
                  padding: const EdgeInsets.only(left: 8, top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(doc)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildDetailSection(
                tr('Application Process'),
                scholarship.applicationProcess,
              ),
              _buildDetailSection(
                tr('Selection Criteria'),
                scholarship.selectionCriteria,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    tr('Website:'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      scholarship.websiteUrl,
                      style: const TextStyle(
                        color: Colors.blue,
                        decoration: TextDecoration.underline,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 18),
                    onPressed: () => _copyToClipboard(scholarship.websiteUrl),
                    tooltip: tr('Copy URL'),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Close')),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openUrl(scholarship.websiteUrl);
            },
            child: Text(tr('Visit Website')),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailSection(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'government':
        return Colors.blue;
      case 'private':
        return Colors.purple;
      case 'international':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}
