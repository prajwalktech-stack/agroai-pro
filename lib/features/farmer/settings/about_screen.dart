// Three-tier Translation System: Google Translation API → Azure Translation API → Offline Static Translations
// About & Legal Information Screen

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '/services/translation/translation_mixin.dart';

/// 📱 About Screen
///
/// App information and legal links:
/// - App version and build info
/// - Privacy Policy
/// - Terms of Service
/// - Open source licenses
/// - Developer info
/// - Social links
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> with TranslationMixin {
  String _version = '1.0.0';
  String _buildNumber = '1';

  // URLs
  static const String _privacyPolicyUrl = 'https://agroai.com/privacy';
  static const String _termsOfServiceUrl = 'https://agroai.com/terms';
  static const String _websiteUrl = 'https://agroai.com';
  static const String _supportEmail = 'support@agroai.com';
  static const String _feedbackUrl = 'https://agroai.com/feedback';

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'About AgroAI Pro',
      'Version',
      'Build',
      'Your AI-Powered Farming Assistant',
      'Legal',
      'Privacy Policy',
      'Read our privacy policy',
      'Terms of Service',
      'Read our terms of service',
      'Open Source Licenses',
      'View third-party licenses',
      'Support',
      'Help Center',
      'Get help and FAQs',
      'Send Feedback',
      'Share your thoughts with us',
      'Contact Support',
      'Email our support team',
      'Rate the App',
      'Love AgroAI? Leave a review!',
      'Connect',
      'Website',
      'Visit our website',
      'Share App',
      'Share AgroAI with friends',
      'Developed with ❤️ for Indian Farmers',
      'Made in India 🇮🇳',
      'Powered by Google Gemini AI',
      '© 2025 AgroAI Pro. All rights reserved.',
      'Acknowledgments',
      'Special thanks to our farming community',
      'Features',
      'AI Crop Advisory',
      'Disease Detection',
      'Weather Intelligence',
      'Market Prices',
      'Voice Assistant',
    ]);
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      setState(() {
        _version = info.version;
        _buildNumber = info.buildNumber;
      });
    } catch (e) {
      debugPrint('Error loading package info: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(tr('About AgroAI Pro')), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // App logo and info
          _buildAppInfoCard(colorScheme),
          const SizedBox(height: 24),

          // Features highlights
          _buildFeaturesCard(colorScheme),
          const SizedBox(height: 24),

          // Legal section
          _buildSection(tr('Legal'), [
            _buildLinkTile(
              icon: Icons.policy_outlined,
              title: tr('Privacy Policy'),
              subtitle: tr('Read our privacy policy'),
              onTap: () => _launchUrl(_privacyPolicyUrl),
            ),
            const Divider(height: 1),
            _buildLinkTile(
              icon: Icons.description_outlined,
              title: tr('Terms of Service'),
              subtitle: tr('Read our terms of service'),
              onTap: () => _launchUrl(_termsOfServiceUrl),
            ),
            const Divider(height: 1),
            _buildLinkTile(
              icon: Icons.source_outlined,
              title: tr('Open Source Licenses'),
              subtitle: tr('View third-party licenses'),
              onTap: () => _showLicenses(),
            ),
          ]),
          const SizedBox(height: 24),

          // Support section
          _buildSection(tr('Support'), [
            _buildLinkTile(
              icon: Icons.help_outline,
              title: tr('Help Center'),
              subtitle: tr('Get help and FAQs'),
              onTap: () => _launchUrl('$_websiteUrl/help'),
            ),
            const Divider(height: 1),
            _buildLinkTile(
              icon: Icons.feedback_outlined,
              title: tr('Send Feedback'),
              subtitle: tr('Share your thoughts with us'),
              onTap: () => _launchUrl(_feedbackUrl),
            ),
            const Divider(height: 1),
            _buildLinkTile(
              icon: Icons.email_outlined,
              title: tr('Contact Support'),
              subtitle: tr('Email our support team'),
              onTap: () => _launchUrl('mailto:$_supportEmail'),
            ),
            const Divider(height: 1),
            _buildLinkTile(
              icon: Icons.star_outline,
              title: tr('Rate the App'),
              subtitle: tr('Love AgroAI? Leave a review!'),
              onTap: () => _launchUrl('market://details?id=com.agroai.pro'),
            ),
          ]),
          const SizedBox(height: 24),

          // Connect section
          _buildSection(tr('Connect'), [
            _buildLinkTile(
              icon: Icons.language,
              title: tr('Website'),
              subtitle: tr('Visit our website'),
              onTap: () => _launchUrl(_websiteUrl),
            ),
            const Divider(height: 1),
            _buildLinkTile(
              icon: Icons.share_outlined,
              title: tr('Share App'),
              subtitle: tr('Share AgroAI with friends'),
              onTap: _shareApp,
            ),
          ]),
          const SizedBox(height: 32),

          // Footer
          _buildFooter(colorScheme),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildAppInfoCard(ColorScheme colorScheme) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [colorScheme.primary, colorScheme.primaryContainer],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // App icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.eco_rounded,
                  size: 48,
                  color: colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // App name
            Text(
              'AgroAI Pro',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: colorScheme.onPrimary,
              ),
            ),
            const SizedBox(height: 4),

            // Tagline
            Text(
              tr('Your AI-Powered Farming Assistant'),
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onPrimary.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 16),

            // Version info
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${tr("Version")} $_version',
                    style: TextStyle(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 1,
                    height: 16,
                    color: colorScheme.onPrimary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${tr("Build")} $_buildNumber',
                    style: TextStyle(
                      color: colorScheme.onPrimary.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // AI powered
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome,
                  size: 16,
                  color: colorScheme.onPrimary.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 6),
                Text(
                  tr('Powered by Google Gemini AI'),
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onPrimary.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturesCard(ColorScheme colorScheme) {
    final features = [
      (Icons.spa_outlined, 'AI Crop Advisory'),
      (Icons.coronavirus_outlined, 'Disease Detection'),
      (Icons.wb_sunny_outlined, 'Weather Intelligence'),
      (Icons.trending_up, 'Market Prices'),
      (Icons.record_voice_over_outlined, 'Voice Assistant'),
    ];

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Features'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: features
                  .map(
                    (f) => Chip(
                      avatar: Icon(f.$1, size: 18, color: colorScheme.primary),
                      label: Text(
                        tr(f.$2),
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: colorScheme.primaryContainer.withValues(
                        alpha: 0.3,
                      ),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildLinkTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: Icon(
        Icons.chevron_right,
        color: Theme.of(context).colorScheme.outline,
      ),
      onTap: onTap,
    );
  }

  Widget _buildFooter(ColorScheme colorScheme) {
    return Column(
      children: [
        Text(
          tr('Developed with ❤️ for Indian Farmers'),
          style: TextStyle(
            fontSize: 14,
            color: colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tr('Made in India 🇮🇳'),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          tr('© 2025 AgroAI Pro. All rights reserved.'),
          style: TextStyle(fontSize: 11, color: colorScheme.outline),
        ),
      ],
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open: $url')));
      }
    }
  }

  void _showLicenses() {
    showLicensePage(
      context: context,
      applicationName: 'AgroAI Pro',
      applicationVersion: '$_version+$_buildNumber',
      applicationIcon: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          Icons.eco_rounded,
          size: 48,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      applicationLegalese: '© 2025 AgroAI Pro. All rights reserved.',
    );
  }

  void _shareApp() {
    // In a real app, use share_plus package
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Share functionality coming soon!')),
    );
  }
}
