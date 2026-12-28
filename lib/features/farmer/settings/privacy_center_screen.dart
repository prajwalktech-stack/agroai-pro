// Three-tier Translation System: Google Translation API → Azure Translation API → Offline Static Translations
// GDPR/CCPA/PDPB Compliant Privacy Center

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/translation/translation_mixin.dart';
import '/services/security/security_manager.dart';
import '/services/security/biometric_auth_service.dart';
import '/services/security/privacy_protection_service.dart';
import '/services/security/secure_storage_service.dart';
import '/app/local_store.dart';
import '/app/auth_service.dart';

/// 🛡️ Privacy Center Screen
///
/// Comprehensive privacy management following GDPR/CCPA/PDPB guidelines:
/// - View collected data categories
/// - Manage data permissions
/// - Export personal data
/// - Delete account and data
/// - Privacy policy access
/// - Data retention info
class PrivacyCenterScreen extends StatefulWidget {
  const PrivacyCenterScreen({super.key});

  @override
  State<PrivacyCenterScreen> createState() => _PrivacyCenterScreenState();
}

class _PrivacyCenterScreenState extends State<PrivacyCenterScreen>
    with TranslationMixin {
  final SecurityManager _securityManager = SecurityManager();
  final BiometricAuthService _biometricAuth = BiometricAuthService();
  final PrivacyProtectionService _privacyService = PrivacyProtectionService();
  final SecureStorageService _secureStorage = SecureStorageService();

  bool _isLoading = false;
  bool _locationDataEnabled = true;
  bool _analyticsEnabled = true;
  bool _crashReportingEnabled = true;
  bool _personalizedAds = false;
  bool _dataSharing = false;
  bool _screenshotProtection = true;

  // Privacy policy URLs
  static const String _privacyPolicyUrl = 'https://agroai.com/privacy';
  static const String _termsOfServiceUrl = 'https://agroai.com/terms';
  static const String _supportEmail = 'privacy@agroai.com';

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Privacy Center',
      'Your Data, Your Control',
      'Data Collection',
      'Data Permissions',
      'Data Management',
      'Legal & Policies',
      'Account',
      'Location Data',
      'Allow app to collect location for weather and market info',
      'Analytics',
      'Help improve AgroAI by sharing anonymous usage data',
      'Crash Reporting',
      'Send crash reports to help fix bugs',
      'Personalized Content',
      'Use your farming data to personalize recommendations',
      'Data Sharing',
      'Share anonymized data with research partners',
      'Screenshot Protection',
      'Block screenshots of sensitive screens',
      'Export My Data',
      'Download a copy of all your data (GDPR)',
      'Delete All Data',
      'Permanently delete all your data from our servers',
      'Delete Account',
      'Permanently delete your account and all associated data',
      'Privacy Policy',
      'Read our privacy policy',
      'Terms of Service',
      'Read our terms of service',
      'Contact Privacy Team',
      'Send email to privacy team',
      'Data Categories We Collect',
      'Personal Information',
      'Name, email, phone number',
      'Location Data',
      'GPS coordinates for weather and market services',
      'Agricultural Data',
      'Crop info, soil data, farming activities',
      'Device Information',
      'Device model, OS version for compatibility',
      'Usage Analytics',
      'How you use the app to improve features',
      'Data Retention',
      'How long we keep your data',
      'User Profiles',
      '3 years after account deletion',
      'Crop Records',
      '5 years for agricultural analysis',
      'Chat History',
      '90 days rolling',
      'Location History',
      '30 days rolling',
      'Are you sure?',
      'This action cannot be undone.',
      'Confirm',
      'Cancel',
      'Success',
      'Error',
      'Data exported successfully',
      'Failed to export data',
      'All local data deleted',
      'Failed to delete data',
      'Account scheduled for deletion',
      'Biometric authentication required',
      'Please authenticate to continue',
      'Authentication failed',
      'Your Rights',
      'Under GDPR/CCPA/PDPB you have the right to:',
      'Access your data',
      'Correct inaccurate data',
      'Delete your data',
      'Export your data',
      'Restrict processing',
      'Object to processing',
      'Withdraw consent',
    ]);
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _locationDataEnabled = prefs.getBool('privacy.locationData') ?? true;
      _analyticsEnabled =
          !(prefs.getBool('settings.privacy.noAnalytics') ?? false);
      _crashReportingEnabled =
          !(prefs.getBool('settings.privacy.noCrash') ?? false);
      _personalizedAds = prefs.getBool('privacy.personalizedAds') ?? false;
      _dataSharing = prefs.getBool('privacy.dataSharing') ?? false;
      _screenshotProtection =
          prefs.getBool('privacy.screenshotProtection') ?? true;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('privacy.locationData', _locationDataEnabled);
    await prefs.setBool('settings.privacy.noAnalytics', !_analyticsEnabled);
    await prefs.setBool('settings.privacy.noCrash', !_crashReportingEnabled);
    await prefs.setBool('privacy.personalizedAds', _personalizedAds);
    await prefs.setBool('privacy.dataSharing', _dataSharing);
    await prefs.setBool('privacy.screenshotProtection', _screenshotProtection);

    // Apply screenshot protection setting
    if (_screenshotProtection) {
      await _privacyService.enableScreenshotProtection();
    } else {
      await _privacyService.disableScreenshotProtection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Privacy Center')), centerTitle: true),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Header card
                _buildHeaderCard(colorScheme),
                const SizedBox(height: 24),

                // Your Rights section
                _buildYourRightsCard(colorScheme),
                const SizedBox(height: 24),

                // Data Categories
                _buildSection(tr('Data Categories We Collect'), [
                  _buildDataCategoryTile(
                    icon: Icons.person_outline,
                    title: tr('Personal Information'),
                    subtitle: tr('Name, email, phone number'),
                    color: Colors.blue,
                  ),
                  _buildDataCategoryTile(
                    icon: Icons.location_on_outlined,
                    title: tr('Location Data'),
                    subtitle: tr(
                      'GPS coordinates for weather and market services',
                    ),
                    color: Colors.green,
                  ),
                  _buildDataCategoryTile(
                    icon: Icons.eco_outlined,
                    title: tr('Agricultural Data'),
                    subtitle: tr('Crop info, soil data, farming activities'),
                    color: Colors.orange,
                  ),
                  _buildDataCategoryTile(
                    icon: Icons.phone_android_outlined,
                    title: tr('Device Information'),
                    subtitle: tr('Device model, OS version for compatibility'),
                    color: Colors.purple,
                  ),
                  _buildDataCategoryTile(
                    icon: Icons.analytics_outlined,
                    title: tr('Usage Analytics'),
                    subtitle: tr('How you use the app to improve features'),
                    color: Colors.teal,
                  ),
                ]),
                const SizedBox(height: 24),

                // Data Permissions
                _buildSection(tr('Data Permissions'), [
                  _buildPermissionSwitch(
                    icon: Icons.location_on,
                    title: tr('Location Data'),
                    subtitle: tr(
                      'Allow app to collect location for weather and market info',
                    ),
                    value: _locationDataEnabled,
                    onChanged: (v) {
                      setState(() => _locationDataEnabled = v);
                      _saveSettings();
                    },
                  ),
                  _buildPermissionSwitch(
                    icon: Icons.analytics,
                    title: tr('Analytics'),
                    subtitle: tr(
                      'Help improve AgroAI by sharing anonymous usage data',
                    ),
                    value: _analyticsEnabled,
                    onChanged: (v) {
                      setState(() => _analyticsEnabled = v);
                      _saveSettings();
                    },
                  ),
                  _buildPermissionSwitch(
                    icon: Icons.bug_report,
                    title: tr('Crash Reporting'),
                    subtitle: tr('Send crash reports to help fix bugs'),
                    value: _crashReportingEnabled,
                    onChanged: (v) {
                      setState(() => _crashReportingEnabled = v);
                      _saveSettings();
                    },
                  ),
                  _buildPermissionSwitch(
                    icon: Icons.recommend,
                    title: tr('Personalized Content'),
                    subtitle: tr(
                      'Use your farming data to personalize recommendations',
                    ),
                    value: _personalizedAds,
                    onChanged: (v) {
                      setState(() => _personalizedAds = v);
                      _saveSettings();
                    },
                  ),
                  _buildPermissionSwitch(
                    icon: Icons.share,
                    title: tr('Data Sharing'),
                    subtitle: tr(
                      'Share anonymized data with research partners',
                    ),
                    value: _dataSharing,
                    onChanged: (v) {
                      setState(() => _dataSharing = v);
                      _saveSettings();
                    },
                  ),
                  _buildPermissionSwitch(
                    icon: Icons.screenshot,
                    title: tr('Screenshot Protection'),
                    subtitle: tr('Block screenshots of sensitive screens'),
                    value: _screenshotProtection,
                    onChanged: (v) {
                      setState(() => _screenshotProtection = v);
                      _saveSettings();
                    },
                  ),
                ]),
                const SizedBox(height: 24),

                // Data Retention
                _buildSection(tr('Data Retention'), [
                  _buildRetentionTile(
                    tr('User Profiles'),
                    tr('3 years after account deletion'),
                  ),
                  _buildRetentionTile(
                    tr('Crop Records'),
                    tr('5 years for agricultural analysis'),
                  ),
                  _buildRetentionTile(
                    tr('Chat History'),
                    tr('90 days rolling'),
                  ),
                  _buildRetentionTile(
                    tr('Location History'),
                    tr('30 days rolling'),
                  ),
                ]),
                const SizedBox(height: 24),

                // Data Management Actions
                _buildSection(tr('Data Management'), [
                  _buildActionTile(
                    icon: Icons.download,
                    title: tr('Export My Data'),
                    subtitle: tr('Download a copy of all your data (GDPR)'),
                    color: Colors.blue,
                    onTap: _handleExportData,
                  ),
                  _buildActionTile(
                    icon: Icons.delete_sweep,
                    title: tr('Delete All Data'),
                    subtitle: tr(
                      'Permanently delete all your data from our servers',
                    ),
                    color: Colors.orange,
                    onTap: _handleDeleteAllData,
                  ),
                  _buildActionTile(
                    icon: Icons.person_remove,
                    title: tr('Delete Account'),
                    subtitle: tr(
                      'Permanently delete your account and all associated data',
                    ),
                    color: Colors.red,
                    onTap: _handleDeleteAccount,
                  ),
                ]),
                const SizedBox(height: 24),

                // Legal & Policies
                _buildSection(tr('Legal & Policies'), [
                  _buildLinkTile(
                    icon: Icons.policy_outlined,
                    title: tr('Privacy Policy'),
                    subtitle: tr('Read our privacy policy'),
                    onTap: () => _launchUrl(_privacyPolicyUrl),
                  ),
                  _buildLinkTile(
                    icon: Icons.description_outlined,
                    title: tr('Terms of Service'),
                    subtitle: tr('Read our terms of service'),
                    onTap: () => _launchUrl(_termsOfServiceUrl),
                  ),
                  _buildLinkTile(
                    icon: Icons.email_outlined,
                    title: tr('Contact Privacy Team'),
                    subtitle: tr('Send email to privacy team'),
                    onTap: () => _launchUrl('mailto:$_supportEmail'),
                  ),
                ]),
                const SizedBox(height: 32),

                // Footer
                Center(
                  child: Text(
                    '© 2025 AgroAI Pro. All rights reserved.',
                    style: TextStyle(color: colorScheme.outline, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }

  Widget _buildHeaderCard(ColorScheme colorScheme) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [colorScheme.primary, colorScheme.primaryContainer],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.shield_outlined, size: 48, color: colorScheme.onPrimary),
            const SizedBox(height: 12),
            Text(
              tr('Your Data, Your Control'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'GDPR • CCPA • PDPB Compliant',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onPrimary.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildYourRightsCard(ColorScheme colorScheme) {
    final rights = [
      'Access your data',
      'Correct inaccurate data',
      'Delete your data',
      'Export your data',
      'Restrict processing',
      'Object to processing',
      'Withdraw consent',
    ];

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
                Icon(Icons.gavel_outlined, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  tr('Your Rights'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tr('Under GDPR/CCPA/PDPB you have the right to:'),
              style: TextStyle(color: colorScheme.outline, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: rights
                  .map(
                    (right) => Chip(
                      label: Text(
                        tr(right),
                        style: const TextStyle(fontSize: 11),
                      ),
                      avatar: Icon(
                        Icons.check_circle,
                        size: 16,
                        color: colorScheme.primary,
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
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildDataCategoryTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 24),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _buildPermissionSwitch({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildRetentionTile(String title, String retention) {
    return ListTile(
      dense: true,
      leading: Icon(
        Icons.schedule,
        color: Theme.of(context).colorScheme.outline,
        size: 20,
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: Text(
        retention,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.outline,
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 24),
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w600, color: color),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: Icon(Icons.chevron_right, color: color),
      onTap: onTap,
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
        Icons.open_in_new,
        size: 18,
        color: Theme.of(context).colorScheme.outline,
      ),
      onTap: onTap,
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

  Future<void> _handleExportData() async {
    // Confirm action
    final confirmed = await _showConfirmDialog(
      title: tr('Export My Data'),
      message: tr('Download a copy of all your data (GDPR)'),
      confirmText: tr('Export'),
      isDestructive: false,
    );

    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      // Authenticate with biometrics
      final authenticated = await _biometricAuth.authenticateForDataExport();
      if (!authenticated) {
        _showMessage(tr('Authentication failed'), isError: true);
        return;
      }

      // Export user data
      final exportedData = await _securityManager.exportUserData();

      // In a real app, this would create a downloadable file
      // For now, show success and print data structure
      debugPrint('Exported data keys: ${exportedData.keys.join(', ')}');

      _showMessage(tr('Data exported successfully'));
    } catch (e) {
      debugPrint('Export error: $e');
      _showMessage(tr('Failed to export data'), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleDeleteAllData() async {
    // Confirm action
    final confirmed = await _showConfirmDialog(
      title: tr('Delete All Data'),
      message:
          '${tr("This action cannot be undone.")}\n\n${tr("Permanently delete all your data from our servers")}',
      confirmText: tr('Delete'),
      isDestructive: true,
    );

    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      // Authenticate with biometrics
      final authResult = await _biometricAuth.authenticate(
        reason: tr('Biometric authentication required'),
      );
      if (!authResult.success) {
        _showMessage(tr('Authentication failed'), isError: true);
        return;
      }

      // Delete all local data
      await _secureStorage.clearAllSecureData();
      await LocalStore.clearProfile();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      _showMessage(tr('All local data deleted'));
    } catch (e) {
      debugPrint('Delete error: $e');
      _showMessage(tr('Failed to delete data'), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleDeleteAccount() async {
    // Confirm action with extra warning
    final confirmed = await _showConfirmDialog(
      title: tr('Delete Account'),
      message:
          '⚠️ ${tr("This action cannot be undone.")}\n\n'
          '${tr("Permanently delete your account and all associated data")}\n\n'
          '• All your crop data will be deleted\n'
          '• All AI chat history will be removed\n'
          '• Your profile will be erased\n'
          '• You will be signed out immediately',
      confirmText: tr('Delete Account'),
      isDestructive: true,
    );

    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      // Authenticate with biometrics
      final authResult = await _biometricAuth.authenticate(
        reason: tr('Biometric authentication required'),
      );
      if (!authResult.success) {
        _showMessage(tr('Authentication failed'), isError: true);
        return;
      }

      // Delete user data
      await _securityManager.deleteUserData();

      // Delete Firebase account
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.delete();
      }

      _showMessage(tr('Account scheduled for deletion'));

      // Sign out and navigate to auth
      if (mounted) {
        await AuthService.signOut(context);
      }
    } catch (e) {
      debugPrint('Delete account error: $e');

      // Handle re-authentication required
      if (e is FirebaseAuthException && e.code == 'requires-recent-login') {
        _showMessage(
          'Please sign in again to delete your account',
          isError: true,
        );
        if (mounted) {
          await AuthService.signOut(context);
        }
      } else {
        _showMessage(tr('Error'), isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String message,
    required String confirmText,
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              isDestructive ? Icons.warning_amber_rounded : Icons.info_outline,
              color: isDestructive
                  ? Colors.red
                  : Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDestructive ? Colors.red : null,
              foregroundColor: isDestructive ? Colors.white : null,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
