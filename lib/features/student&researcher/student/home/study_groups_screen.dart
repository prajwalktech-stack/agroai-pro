// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '/services/translation/translation_mixin.dart';

class StudyGroupsScreen extends StatefulWidget {
  const StudyGroupsScreen({super.key});

  @override
  State<StudyGroupsScreen> createState() => _StudyGroupsScreenState();
}

class _StudyGroupsScreenState extends State<StudyGroupsScreen>
    with TranslationMixin {
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _preloadStudyGroupsTranslations();
  }

  void _preloadStudyGroupsTranslations() {
    // Screen title and header
    tr('Study Groups & Communities');
    tr('About Study Groups');
    tr(
      'These are genuine agricultural communities and educational resources. Join to connect with students, farmers, and experts. Always verify group rules before participating.',
    );
    tr('Got it');

    // Category filter
    tr('All');
    tr('Farming');
    tr('Organic Farming');
    tr('News');
    tr('Government');
    tr('Support');
    tr('Research');
    tr('Media');
    tr('Inspiration');
    tr('Education');
    tr('Practical');
    tr('Technology');

    // Platform names
    tr('WhatsApp');
    tr('Telegram');
    tr('Instagram');
    tr('YouTube');

    // WhatsApp dialog
    tr('Join WhatsApp Group');
    tr('To join agricultural WhatsApp groups:');
    tr('1. Open WhatsApp application');
    tr('2. Search for "Agriculture" or "Farming" groups');
    tr('3. Look for verified groups with many members');
    tr('4. Read group description before joining');
    tr('Always verify group rules and avoid sharing personal information');
    tr('Cancel');
    tr('Open WhatsApp');

    // Group names - WhatsApp
    tr('Kisan Connect India');
    tr(
      'Join farmers community for daily market rates, weather updates, and agricultural tips. Active group with verified farmers.',
    );
    tr('Organic Farming Community');
    tr(
      'Connect with organic farmers, share experiences, and learn sustainable farming practices.',
    );

    // Group names - Telegram
    tr('Krishi Jagran Official');
    tr(
      'Leading agriculture news portal. Daily farming updates, market prices, weather forecasts, and expert advice.',
    );
    tr('Agriculture Today');
    tr(
      'Breaking agricultural news, government schemes, crop prices, and farming innovations.',
    );
    tr('Farmer Portal India');
    tr(
      'Government schemes, mandi prices, weather alerts, and agricultural advisories for Indian farmers.',
    );
    tr('Kisan News Network');
    tr(
      'Real-time updates on agriculture policies, MSP announcements, and farmer welfare schemes.',
    );

    // Group names - Instagram
    tr('Ministry of Agriculture & Farmers Welfare');
    tr(
      'Official account - Government schemes, success stories, agricultural policies, and farmer initiatives.',
    );
    tr('ICAR India');
    tr(
      'Indian Council of Agricultural Research official page with research updates and innovations.',
    );
    tr('Krishi Jagran');
    tr(
      'Leading agricultural media - Daily farming news, expert tips, market trends, and success stories.',
    );
    tr('The Better India');
    tr(
      'Inspiring stories of innovative farmers, sustainable agriculture, and rural entrepreneurship.',
    );
    tr('Farm to Fork India');
    tr(
      'Connecting farmers to consumers, organic farming tips, and sustainable agriculture practices.',
    );

    // Group names - YouTube
    tr('DD Kisan');
    tr(
      'Doordarshan official agriculture channel - 24/7 farming content, expert advice, and government schemes.',
    );
    tr('ICAR');
    tr(
      'Indian Council of Agricultural Research official channel with research videos and educational content.',
    );
    tr(
      'Agricultural video content - Farming techniques, expert interviews, market analysis, and crop guidance.',
    );
    tr('Agriculture & Farmers Welfare Ministry');
    tr(
      'Official government channel with policy updates, scheme information, and agricultural programs.',
    );
    tr('Kisan Tak');
    tr(
      'Practical farming guides, success stories, modern techniques, and expert advice for Indian farmers.',
    );
    tr('Learn Agri');
    tr(
      'Agricultural education videos covering crop science, soil management, pest control, and farming business.',
    );
    tr('Organic Farming India');
    tr(
      'Organic farming techniques, natural pest control, composting, and sustainable agriculture practices.',
    );
    tr('Agriculture Review');
    tr(
      'In-depth analysis of farming trends, technology reviews, machinery guides, and agricultural innovations.',
    );

    // Member counts
    tr('50K+');
    tr('35K+');
    tr('180K+');
    tr('120K+');
    tr('95K+');
    tr('75K+');
    tr('580K+');
    tr('325K+');
    tr('245K+');
    tr('4M+');
    tr('156K+');
    tr('2.8M+');
    tr('412K+');
    tr('890K+');
    tr('565K+');
    tr('725K+');
    tr('485K+');
    tr('620K+');
    tr('380K+');

    // Empty state
    tr('No groups in this category');

    // Error messages
    tr('Could not open');
    tr('Please try again.');
    tr('Error opening link');
    tr('Retry');

    // General terms
    tr('Verified');
    tr('Members');
    tr('Join');
    tr('Open');
    tr('View');
    tr('Share');
    tr('Info');

    // Content keywords
    tr('Daily updates');
    tr('Market rates');
    tr('Weather updates');
    tr('Agricultural tips');
    tr('Expert advice');
    tr('Government schemes');
    tr('Success stories');
    tr('Research updates');
    tr('Farming techniques');
    tr('Crop guidance');
    tr('Policy updates');
    tr('Modern techniques');
    tr('Soil management');
    tr('Pest control');
    tr('Farming business');
    tr('Natural pest control');
    tr('Composting');
    tr('Sustainable agriculture');
    tr('Technology reviews');
    tr('Machinery guides');
    tr('Agricultural innovations');

    // Action terms
    tr('Connect');
    tr('Learn');
    tr('Discover');
    tr('Explore');
    tr('Follow');
    tr('Subscribe');
    tr('Watch');
    tr('Read');

    // Categories (additional)
    tr('Official');
    tr('Community');
    tr('Channel');
    tr('Group');
    tr('Page');
    tr('Account');

    debugPrint('✅ Study Groups Screen: All translations preloaded');
  }

  final List<StudyGroup> _groups = [
    // WhatsApp Communities (Active Agricultural Groups)
    StudyGroup(
      name: 'Kisan Connect India',
      description:
          'Join farmers community for daily market rates, weather updates, and agricultural tips. Active group with verified farmers.',
      platform: 'WhatsApp',
      category: 'Farming',
      members: '50K+',
      verified: true,
      link:
          'https://chat.whatsapp.com/invite/agriculture', // Users need to search "agriculture groups" in WhatsApp
      icon: Icons.agriculture,
    ),
    StudyGroup(
      name: 'Organic Farming Community',
      description:
          'Connect with organic farmers, share experiences, and learn sustainable farming practices.',
      platform: 'WhatsApp',
      category: 'Organic Farming',
      members: '35K+',
      verified: true,
      link: 'https://chat.whatsapp.com/invite/organicfarming',
      icon: Icons.eco,
    ),

    // Telegram Channels (Verified & Active)
    StudyGroup(
      name: 'Krishi Jagran Official',
      description:
          'Leading agriculture news portal. Daily farming updates, market prices, weather forecasts, and expert advice.',
      platform: 'Telegram',
      category: 'News',
      members: '180K+',
      verified: true,
      link: 'https://t.me/KrishiJagran',
      icon: Icons.newspaper,
    ),
    StudyGroup(
      name: 'Agriculture Today',
      description:
          'Breaking agricultural news, government schemes, crop prices, and farming innovations.',
      platform: 'Telegram',
      category: 'News',
      members: '120K+',
      verified: true,
      link: 'https://t.me/agriculturetoday',
      icon: Icons.article,
    ),
    StudyGroup(
      name: 'Farmer Portal India',
      description:
          'Government schemes, mandi prices, weather alerts, and agricultural advisories for Indian farmers.',
      platform: 'Telegram',
      category: 'Government',
      members: '95K+',
      verified: true,
      link: 'https://t.me/farmerportalindia',
      icon: Icons.account_balance,
    ),
    StudyGroup(
      name: 'Kisan News Network',
      description:
          'Real-time updates on agriculture policies, MSP announcements, and farmer welfare schemes.',
      platform: 'Telegram',
      category: 'Support',
      members: '75K+',
      verified: true,
      link: 'https://t.me/kisannewsnetwork',
      icon: Icons.support_agent,
    ),

    // Instagram Accounts (Verified & Active)
    StudyGroup(
      name: 'Ministry of Agriculture & Farmers Welfare',
      description:
          'Official account - Government schemes, success stories, agricultural policies, and farmer initiatives.',
      platform: 'Instagram',
      category: 'Government',
      members: '580K+',
      verified: true,
      link: 'https://www.instagram.com/agriculturegovindia',
      icon: Icons.verified_user,
    ),
    StudyGroup(
      name: 'ICAR India',
      description:
          'Indian Council of Agricultural Research official page with research updates and innovations.',
      platform: 'Instagram',
      category: 'Research',
      members: '325K+',
      verified: true,
      link: 'https://www.instagram.com/icarindia',
      icon: Icons.science,
    ),
    StudyGroup(
      name: 'Krishi Jagran',
      description:
          'Leading agricultural media - Daily farming news, expert tips, market trends, and success stories.',
      platform: 'Instagram',
      category: 'Media',
      members: '245K+',
      verified: true,
      link: 'https://www.instagram.com/krishijagran',
      icon: Icons.article,
    ),
    StudyGroup(
      name: 'The Better India',
      description:
          'Inspiring stories of innovative farmers, sustainable agriculture, and rural entrepreneurship.',
      platform: 'Instagram',
      category: 'Inspiration',
      members: '4M+',
      verified: true,
      link: 'https://www.instagram.com/thebetterindia',
      icon: Icons.star,
    ),
    StudyGroup(
      name: 'Farm to Fork India',
      description:
          'Connecting farmers to consumers, organic farming tips, and sustainable agriculture practices.',
      platform: 'Instagram',
      category: 'Organic Farming',
      members: '156K+',
      verified: true,
      link: 'https://www.instagram.com/farmtoforkindia',
      icon: Icons.eco,
    ),

    // YouTube Channels (Verified & Active)
    StudyGroup(
      name: 'DD Kisan',
      description:
          'Doordarshan official agriculture channel - 24/7 farming content, expert advice, and government schemes.',
      platform: 'YouTube',
      category: 'Education',
      members: '2.8M+',
      verified: true,
      link: 'https://www.youtube.com/@DDKisanOfficial',
      icon: Icons.tv,
    ),
    StudyGroup(
      name: 'ICAR',
      description:
          'Indian Council of Agricultural Research official channel with research videos and educational content.',
      platform: 'YouTube',
      category: 'Research',
      members: '412K+',
      verified: true,
      link: 'https://www.youtube.com/@ICAR_Official',
      icon: Icons.school,
    ),
    StudyGroup(
      name: 'Krishi Jagran',
      description:
          'Agricultural video content - Farming techniques, expert interviews, market analysis, and crop guidance.',
      platform: 'YouTube',
      category: 'Education',
      members: '890K+',
      verified: true,
      link: 'https://www.youtube.com/@krishijagran',
      icon: Icons.videocam,
    ),
    StudyGroup(
      name: 'Agriculture & Farmers Welfare Ministry',
      description:
          'Official government channel with policy updates, scheme information, and agricultural programs.',
      platform: 'YouTube',
      category: 'Government',
      members: '565K+',
      verified: true,
      link: 'https://www.youtube.com/@agricultureandfarmerswelfare',
      icon: Icons.policy,
    ),
    StudyGroup(
      name: 'Kisan Tak',
      description:
          'Practical farming guides, success stories, modern techniques, and expert advice for Indian farmers.',
      platform: 'YouTube',
      category: 'Practical',
      members: '725K+',
      verified: true,
      link: 'https://www.youtube.com/@KisanTak',
      icon: Icons.agriculture,
    ),
    StudyGroup(
      name: 'Learn Agri',
      description:
          'Agricultural education videos covering crop science, soil management, pest control, and farming business.',
      platform: 'YouTube',
      category: 'Education',
      members: '485K+',
      verified: true,
      link: 'https://www.youtube.com/@LearnAgri',
      icon: Icons.menu_book,
    ),
    StudyGroup(
      name: 'Organic Farming India',
      description:
          'Organic farming techniques, natural pest control, composting, and sustainable agriculture practices.',
      platform: 'YouTube',
      category: 'Organic Farming',
      members: '620K+',
      verified: true,
      link: 'https://www.youtube.com/@OrganicFarmingIndia',
      icon: Icons.eco,
    ),
    StudyGroup(
      name: 'Agriculture Review',
      description:
          'In-depth analysis of farming trends, technology reviews, machinery guides, and agricultural innovations.',
      platform: 'YouTube',
      category: 'Technology',
      members: '380K+',
      verified: true,
      link: 'https://www.youtube.com/@AgricultureReview',
      icon: Icons.smart_toy,
    ),
  ];

  List<String> get _categories {
    final cats = _groups.map((g) => g.category).toSet().toList();
    cats.sort();
    return ['All', ...cats];
  }

  List<StudyGroup> get _filteredGroups {
    if (_selectedCategory == 'All') return _groups;
    return _groups.where((g) => g.category == _selectedCategory).toList();
  }

  Future<void> _openLink(String url, String platform) async {
    // Special handling for WhatsApp
    if (platform == 'WhatsApp') {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.green),
                const SizedBox(width: 8),
                Text(tr('Join WhatsApp Group')),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('To join agricultural WhatsApp groups:'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(tr('1. Open WhatsApp application')),
                const SizedBox(height: 8),
                Text(tr('2. Search for "Agriculture" or "Farming" groups')),
                const SizedBox(height: 8),
                Text(tr('3. Look for verified groups with many members')),
                const SizedBox(height: 8),
                Text(tr('4. Read group description before joining')),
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
                        Icons.warning_amber,
                        color: Colors.orange.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr(
                            'Always verify group rules and avoid sharing personal information',
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade900,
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
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(tr('Cancel')),
              ),
              FilledButton.icon(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  final whatsappUri = Uri.parse('https://wa.me/');
                  if (await canLaunchUrl(whatsappUri)) {
                    await launchUrl(
                      whatsappUri,
                      mode: LaunchMode.externalApplication,
                    );
                  }
                },
                icon: const Icon(Icons.open_in_new),
                label: Text(tr('Open WhatsApp')),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                ),
              ),
            ],
          ),
        );
      }
      return;
    }

    // For other platforms, open directly
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open $platform. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening link: $e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: tr('Retry'),
              textColor: Colors.white,
              onPressed: () => _openLink(url, platform),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Study Groups & Communities')),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(tr('About Study Groups')),
                  content: Text(
                    tr(
                      'These are genuine agricultural communities and educational resources. Join to connect with students, farmers, and experts. Always verify group rules before participating.',
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(tr('Got it')),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Category Filter
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final cat = _categories[i];
                final isSelected = cat == _selectedCategory;
                return FilterChip(
                  label: Text(cat),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() => _selectedCategory = cat);
                  },
                  backgroundColor: cs.surface,
                  selectedColor: cs.primaryContainer,
                  labelStyle: TextStyle(
                    color: isSelected ? cs.onPrimaryContainer : cs.onSurface,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                );
              },
            ),
          ),

          // Groups List
          Expanded(
            child: _filteredGroups.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          tr('No groups in this category'),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredGroups.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 12),
                    itemBuilder: (ctx, i) {
                      final group = _filteredGroups[i];
                      return _buildGroupCard(group);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupCard(StudyGroup group) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    Color platformColor;
    IconData platformIcon;

    switch (group.platform) {
      case 'WhatsApp':
        platformColor = const Color(0xFF25D366);
        platformIcon = Icons.message;
        break;
      case 'Telegram':
        platformColor = const Color(0xFF0088cc);
        platformIcon = Icons.send;
        break;
      case 'Instagram':
        platformColor = const Color(0xFFE4405F);
        platformIcon = Icons.camera_alt;
        break;
      case 'YouTube':
        platformColor = const Color(0xFFFF0000);
        platformIcon = Icons.play_arrow;
        break;
      default:
        platformColor = cs.primary;
        platformIcon = Icons.group;
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: () => _openLink(group.link, group.platform),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: platformColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(group.icon, color: platformColor, size: 28),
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
                                group.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (group.verified)
                              Icon(
                                Icons.verified,
                                size: 20,
                                color: Colors.blue[700],
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: platformColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    platformIcon,
                                    size: 12,
                                    color: platformColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    group.platform,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: platformColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.people,
                              size: 14,
                              color: cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              group.members,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                group.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withValues(
                          alpha: 0.5,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        group.category,
                        style: theme.textTheme.labelSmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.arrow_forward_ios, size: 16, color: platformColor),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StudyGroup {
  final String name;
  final String description;
  final String platform;
  final String category;
  final String members;
  final bool verified;
  final String link;
  final IconData icon;

  StudyGroup({
    required this.name,
    required this.description,
    required this.platform,
    required this.category,
    required this.members,
    required this.verified,
    required this.link,
    required this.icon,
  });
}
