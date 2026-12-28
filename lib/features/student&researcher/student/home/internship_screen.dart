// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';
import 'services/internship_service.dart';

class InternshipScreen extends StatefulWidget {
  const InternshipScreen({super.key});

  @override
  State<InternshipScreen> createState() => _InternshipScreenState();
}

class _InternshipScreenState extends State<InternshipScreen>
    with TranslationMixin {
  final InternshipService _internshipService = InternshipService();
  List<Internship> _internships = [];
  List<Internship> _filteredInternships = [];
  bool _isLoading = false;
  String _fieldOfStudy = 'Agriculture';
  String _selectedCategory = 'All';
  String _searchQuery = '';
  DateTime? _lastUpdated;

  final List<String> _categories = [
    'All',
    'Research',
    'Field Work',
    'Data Analysis',
    'Extension',
    'Policy',
    'Technology',
  ];

  @override
  void initState() {
    super.initState();
    _preloadInternshipTranslations();
    _loadProfile();
  }

  /// Preload all translations for Internship Screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadInternshipTranslations() {
    // Screen titles and headers
    tr('Internship Opportunities');
    tr('Refresh');
    tr('Personalized for');
    tr('Last updated');
    tr('AI Generated');

    // Search and filter
    tr('Search internships...');
    tr('All');
    tr('Research');
    tr('Field Work');
    tr('Data Analysis');
    tr('Extension');
    tr('Policy');
    tr('Technology');

    // Status messages
    tr('opportunities found');
    tr('Get New');
    tr('Generating personalized internships...');
    tr('This may take a few moments');
    tr('No internships found');
    tr('Failed to load internships: {error}');

    // Internship details
    tr('Required Skills:');
    tr('Apply by');
    tr('Details');
    tr('Apply');
    tr('Apply Now');
    tr('Close');

    // Contact actions
    tr('Could not open email client');
    tr('Copied to clipboard');
    tr('Copy email');

    // Dialog sections
    tr('Organization');
    tr('Location');
    tr('Duration');
    tr('Stipend');
    tr('Type');
    tr('Category');
    tr('Requirements:');
    tr('Benefits:');
    tr('Contact:');

    // Internship types
    tr('Remote');
    tr('On-Site');
    tr('Hybrid');
    tr('Full-time');
    tr('Part-time');
    tr('Flexible');

    // Categories
    tr('Research Internship');
    tr('Field Internship');
    tr('Data Internship');
    tr('Extension Internship');
    tr('Policy Internship');
    tr('Technology Internship');

    // Duration options
    tr('1-2 months');
    tr('3-6 months');
    tr('6-12 months');
    tr('Summer');
    tr('Winter');
    tr('Full Year');

    // Stipend ranges
    tr('Unpaid');
    tr('Paid');
    tr('Stipend Available');
    tr('Competitive Stipend');
    tr('Based on Experience');

    // Skills categories
    tr('Technical Skills');
    tr('Soft Skills');
    tr('Languages');
    tr('Certifications');
    tr('Experience Required');

    // Common skills
    tr('Research');
    tr('Data Analysis');
    tr('Communication');
    tr('Teamwork');
    tr('Problem Solving');
    tr('Critical Thinking');
    tr('Time Management');
    tr('Leadership');

    // Benefits
    tr('Learning Opportunity');
    tr('Certificate');
    tr('Recommendation Letter');
    tr('Networking');
    tr('Hands-on Experience');
    tr('Mentorship');
    tr('Career Growth');

    // Application status
    tr('Open');
    tr('Closing Soon');
    tr('Closed');
    tr('Applications Accepted');
    tr('Limited Slots');
    tr('Apply Today');

    // Field of study
    tr('Agriculture');
    tr('Agricultural Engineering');
    tr('Horticulture');
    tr('Agronomy');
    tr('Plant Science');
    tr('Soil Science');
    tr('Food Technology');
    tr('Agricultural Economics');

    // Organization types
    tr('Government');
    tr('Private');
    tr('NGO');
    tr('Research Institute');
    tr('University');
    tr('Startup');
    tr('Corporate');

    // Locations
    tr('Multiple Locations');
    tr('Work from Home');
    tr('Field Location');
    tr('Urban');
    tr('Rural');
    tr('International');

    // Requirements
    tr('Education');
    tr('Minimum Qualification');
    tr('Preferred Qualification');
    tr('Years of Experience');
    tr('Age Limit');
    tr('Eligibility');

    // Application process
    tr('How to Apply');
    tr('Application Steps');
    tr('Selection Process');
    tr('Documents Required');
    tr('Resume/CV');
    tr('Cover Letter');
    tr('Recommendation Letters');
    tr('Portfolio');
    tr('Transcripts');

    // Timeline
    tr('Application Deadline');
    tr('Start Date');
    tr('End Date');
    tr('Flexible Dates');
    tr('Immediate Joining');
    tr('Rolling Basis');

    // Filters
    tr('Filter by');
    tr('Sort by');
    tr('Most Recent');
    tr('Deadline');
    tr('Stipend');
    tr('Duration');
    tr('Location');
    tr('Clear Filters');

    // Empty states
    tr('No results match your filters');
    tr('Try adjusting your search criteria');
    tr('Loading internships...');
    tr('Fetching latest opportunities...');

    // Actions
    tr('Save');
    tr('Share');
    tr('Bookmark');
    tr('Remove Bookmark');
    tr('View Saved');
    tr('Export');

    // Success messages
    tr('Application submitted successfully');
    tr('Bookmarked');
    tr('Removed from bookmarks');
    tr('Shared successfully');

    // Error messages
    tr('Failed to load');
    tr('Try again');
    tr('Network error');
    tr('No internet connection');
    tr('Something went wrong');

    // Help text
    tr('Personalized internships based on your field of study');
    tr('Updated daily with new opportunities');
    tr('Apply directly through email');
    tr('Save internships for later');
    tr('Get notifications for new opportunities');

    debugPrint('✅ Internship Screen: All translations preloaded');
  }

  Future<void> _loadProfile() async {
    final profile = await LocalStore.loadProfile();
    final fieldOfStudy = profile?['fieldOfStudy']?.toString() ?? 'Agriculture';

    setState(() {
      _fieldOfStudy = fieldOfStudy;
    });

    // Check if we have cached internships from today
    await _checkCachedInternships();
  }

  Future<void> _checkCachedInternships() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedDate = prefs.getString('internships_cache_date');
    final cachedData = prefs.getString('internships_cache_data');

    final today = DateTime.now().toIso8601String().split('T')[0];

    if (cachedDate == today && cachedData != null) {
      // Load from cache
      try {
        final List<dynamic> jsonList = json.decode(cachedData);
        final internships = jsonList
            .map((item) => Internship.fromJson(item as Map<String, dynamic>))
            .toList();

        setState(() {
          _internships = internships;
          _filteredInternships = internships;
          _lastUpdated = cachedDate != null ? DateTime.parse(cachedDate) : null;
        });
      } catch (e) {
        // Cache corrupted, fetch new data
        await _fetchInternships();
      }
    } else {
      // Fetch new data
      await _fetchInternships();
    }
  }

  Future<void> _fetchInternships() async {
    setState(() => _isLoading = true);

    try {
      final internships = await _internshipService.generateInternships(
        _fieldOfStudy,
      );

      // Cache the results
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().split('T')[0];
      final jsonData = json.encode(internships.map((i) => i.toJson()).toList());

      await prefs.setString('internships_cache_date', today);
      await prefs.setString('internships_cache_data', jsonData);

      setState(() {
        _internships = internships;
        _filteredInternships = internships;
        _lastUpdated = DateTime.now();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load internships: $e')),
        );
      }
    }
  }

  void _filterInternships() {
    var filtered = _internships;

    // Filter by category
    if (_selectedCategory != 'All') {
      filtered = filtered
          .where((internship) => internship.category == _selectedCategory)
          .toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((internship) {
        final query = _searchQuery.toLowerCase();
        return internship.title.toLowerCase().contains(query) ||
            internship.organization.toLowerCase().contains(query) ||
            internship.location.toLowerCase().contains(query) ||
            internship.description.toLowerCase().contains(query);
      }).toList();
    }

    setState(() => _filteredInternships = filtered);
  }

  Future<void> _sendEmail(String email, String subject) async {
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      query: 'subject=${Uri.encodeComponent(subject)}',
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open email client')));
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
        title: Text(tr('Internship Opportunities')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchInternships,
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
                hintText: tr('Search internships...'),
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
                _filterInternships();
              },
            ),
          ),

          // Category Filter
          SizedBox(
            height: 50,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final category = _categories[i];
                final isSelected = category == _selectedCategory;
                return FilterChip(
                  label: Text(category),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() => _selectedCategory = category);
                    _filterInternships();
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
                  '${_filteredInternships.length} ${tr("opportunities found")}',
                  style: theme.textTheme.bodySmall,
                ),
                const Spacer(),
                if (_internships.isNotEmpty)
                  TextButton.icon(
                    onPressed: () async {
                      // Clear cache and fetch new data
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.remove('internships_cache_date');
                      await prefs.remove('internships_cache_data');
                      await _fetchInternships();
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

          // Internship List
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          tr('Generating personalized internships...'),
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
                : _filteredInternships.isEmpty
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
                        Text(tr('No internships found')),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: _fetchInternships,
                          icon: const Icon(Icons.refresh),
                          label: Text(tr('Refresh')),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredInternships.length,
                    itemBuilder: (ctx, i) {
                      return _buildInternshipCard(_filteredInternships[i]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildInternshipCard(Internship internship) {
    final theme = Theme.of(context);
    final typeColor = _getTypeColor(internship.type);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with organization badge
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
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
                        internship.title,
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
                        color: typeColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        internship.type,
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
                    Icon(
                      Icons.business,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        internship.organization,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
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
                // Location, Duration, Stipend
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoChip(
                        Icons.location_on,
                        internship.location,
                        Colors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoChip(
                        Icons.schedule,
                        internship.duration,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildInfoChip(
                        Icons.payments,
                        internship.stipend,
                        Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Description
                Text(internship.description, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),

                // Skills
                Text(
                  tr('Required Skills:'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: internship.skills.map((skill) {
                    return Chip(
                      label: Text(skill),
                      visualDensity: VisualDensity.compact,
                      labelStyle: theme.textTheme.labelSmall,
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
                      Text(
                        '${tr("Apply by")}: ${internship.applicationDeadline}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.orange.shade800,
                          fontWeight: FontWeight.bold,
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
                        onPressed: () => _showDetailsDialog(internship),
                        icon: const Icon(Icons.info_outline, size: 18),
                        label: Text(tr('Details')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _sendEmail(
                          internship.contactEmail,
                          'Application for ${internship.title}',
                        ),
                        icon: const Icon(Icons.send, size: 18),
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

  Widget _buildInfoChip(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _showDetailsDialog(Internship internship) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(internship.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailSection(tr('Organization'), internship.organization),
              _buildDetailSection(tr('Location'), internship.location),
              _buildDetailSection(tr('Duration'), internship.duration),
              _buildDetailSection(tr('Stipend'), internship.stipend),
              _buildDetailSection(tr('Type'), internship.type),
              _buildDetailSection(tr('Category'), internship.category),
              const SizedBox(height: 12),
              Text(
                tr('Requirements:'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              ...internship.requirements.map(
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
              ...internship.benefits.map(
                (benefit) => Padding(
                  padding: const EdgeInsets.only(left: 8, top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(benefit)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    tr('Contact:'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      internship.contactEmail,
                      style: const TextStyle(color: Colors.blue),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 18),
                    onPressed: () => _copyToClipboard(internship.contactEmail),
                    tooltip: tr('Copy email'),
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
              _sendEmail(
                internship.contactEmail,
                'Application for ${internship.title}',
              );
            },
            child: Text(tr('Apply Now')),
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
            width: 80,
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
      case 'remote':
        return Colors.green;
      case 'on-site':
        return Colors.blue;
      case 'hybrid':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}
