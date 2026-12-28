// Three-tier Translation System: Google Translation API → Azure Translation API → Offline Static Translations
// First-run data consent dialog for GDPR/CCPA/PDPB compliance

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/translation/translation_mixin.dart';

/// 🔐 Data Consent Dialog
///
/// First-run consent dialog for data collection compliance:
/// - Privacy policy acknowledgment
/// - Data collection consent
/// - Marketing preferences
/// - Required vs optional consents
class DataConsentDialog extends StatefulWidget {
  final VoidCallback? onConsentGiven;

  const DataConsentDialog({super.key, this.onConsentGiven});

  /// Show consent dialog if not already accepted
  static Future<bool> showIfNeeded(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final hasConsented = prefs.getBool('privacy.dataConsentAccepted') ?? false;

    if (hasConsented) return true;

    if (!context.mounted) return false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const DataConsentDialog(),
    );

    return result ?? false;
  }

  @override
  State<DataConsentDialog> createState() => _DataConsentDialogState();
}

class _DataConsentDialogState extends State<DataConsentDialog>
    with TranslationMixin {
  final bool _essentialDataConsent = true; // Required
  bool _analyticsConsent = false;
  bool _marketingConsent = false;
  bool _privacyPolicyRead = false;
  bool _isLoading = false;

  static const String _privacyPolicyUrl = 'https://agroai.com/privacy';
  static const String _termsOfServiceUrl = 'https://agroai.com/terms';

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Privacy & Data Consent',
      'Before you start using AgroAI Pro, please review and accept our data practices.',
      'Essential Data Collection',
      'Required for app functionality: account info, farming data, device info',
      'Required',
      'Analytics & Improvement',
      'Help us improve by sharing anonymous usage data',
      'Optional',
      'Marketing Communications',
      'Receive farming tips, offers, and product updates',
      'I have read and agree to the',
      'Privacy Policy',
      'and',
      'Terms of Service',
      'Accept & Continue',
      'Please accept the Privacy Policy and Terms to continue',
      'Learn More',
      'Your data is encrypted and protected',
      'You can change these settings anytime in Privacy Center',
    ]);
  }

  bool get _canProceed => _privacyPolicyRead;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final size = MediaQuery.of(context).size;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: size.width * 0.9,
        constraints: BoxConstraints(maxHeight: size.height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.security_rounded,
                    size: 48,
                    color: colorScheme.onPrimary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Privacy & Data Consent'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimary,
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(
                        'Before you start using AgroAI Pro, please review and accept our data practices.',
                      ),
                      style: TextStyle(
                        color: colorScheme.onSurface.withValues(alpha: 0.8),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Essential Data (Required)
                    _buildConsentItem(
                      icon: Icons.storage_rounded,
                      title: tr('Essential Data Collection'),
                      subtitle: tr(
                        'Required for app functionality: account info, farming data, device info',
                      ),
                      isRequired: true,
                      value: _essentialDataConsent,
                      onChanged: null, // Cannot be changed
                      colorScheme: colorScheme,
                    ),

                    const SizedBox(height: 16),

                    // Analytics (Optional)
                    _buildConsentItem(
                      icon: Icons.analytics_outlined,
                      title: tr('Analytics & Improvement'),
                      subtitle: tr(
                        'Help us improve by sharing anonymous usage data',
                      ),
                      isRequired: false,
                      value: _analyticsConsent,
                      onChanged: (v) =>
                          setState(() => _analyticsConsent = v ?? false),
                      colorScheme: colorScheme,
                    ),

                    const SizedBox(height: 16),

                    // Marketing (Optional)
                    _buildConsentItem(
                      icon: Icons.mail_outline_rounded,
                      title: tr('Marketing Communications'),
                      subtitle: tr(
                        'Receive farming tips, offers, and product updates',
                      ),
                      isRequired: false,
                      value: _marketingConsent,
                      onChanged: (v) =>
                          setState(() => _marketingConsent = v ?? false),
                      colorScheme: colorScheme,
                    ),

                    const SizedBox(height: 24),

                    // Privacy Policy & Terms Agreement
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: _privacyPolicyRead
                              ? colorScheme.primary
                              : colorScheme.outline.withValues(alpha: 0.3),
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: CheckboxListTile(
                        value: _privacyPolicyRead,
                        onChanged: (v) =>
                            setState(() => _privacyPolicyRead = v ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Wrap(
                          children: [
                            Text(
                              tr('I have read and agree to the'),
                              style: const TextStyle(fontSize: 13),
                            ),
                            const Text(' '),
                            GestureDetector(
                              onTap: () => _launchUrl(_privacyPolicyUrl),
                              child: Text(
                                tr('Privacy Policy'),
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  decoration: TextDecoration.underline,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              ' ${tr("and")} ',
                              style: const TextStyle(fontSize: 13),
                            ),
                            GestureDetector(
                              onTap: () => _launchUrl(_termsOfServiceUrl),
                              child: Text(
                                tr('Terms of Service'),
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  decoration: TextDecoration.underline,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Info note
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer.withValues(
                          alpha: 0.3,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr('Your data is encrypted and protected'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tr(
                                    'You can change these settings anytime in Privacy Center',
                                  ),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colorScheme.onSurface.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: colorScheme.outline.withValues(alpha: 0.2),
                  ),
                ),
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _canProceed && !_isLoading
                          ? _handleAccept
                          : null,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              tr('Accept & Continue'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  if (!_canProceed) ...[
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'Please accept the Privacy Policy and Terms to continue',
                      ),
                      style: TextStyle(fontSize: 11, color: colorScheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsentItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isRequired,
    required bool value,
    required ValueChanged<bool?>? onChanged,
    required ColorScheme colorScheme,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: colorScheme.primary, size: 24),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isRequired
                    ? colorScheme.error.withValues(alpha: 0.1)
                    : colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                isRequired ? tr('Required') : tr('Optional'),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isRequired ? colorScheme.error : colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        trailing: isRequired
            ? Icon(Icons.check_circle, color: colorScheme.primary)
            : Checkbox(value: value, onChanged: onChanged),
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      // Silently fail for URL launch
    }
  }

  Future<void> _handleAccept() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      // Save consent preferences
      await prefs.setBool('privacy.dataConsentAccepted', true);
      await prefs.setString(
        'privacy.consentDate',
        DateTime.now().toIso8601String(),
      );
      await prefs.setBool('privacy.essentialConsent', _essentialDataConsent);
      await prefs.setBool('settings.privacy.noAnalytics', !_analyticsConsent);
      await prefs.setBool('privacy.marketingConsent', _marketingConsent);

      widget.onConsentGiven?.call();

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      debugPrint('Error saving consent: $e');
      if (mounted) {
        Navigator.of(context).pop(false);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
