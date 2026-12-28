// Role Selection Screen with Three-Tier Translation System
// Uses UnifiedTranslationService: Google → Azure → Offline Fallback
// Supports: English, Hindi, Kannada, Telugu, Tamil (195+ phrases each)

import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'app_routes.dart';
import 'local_store.dart';
import '../widgets/slogan_rotator.dart';
import '../services/translation/translation_mixin.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen>
    with TranslationMixin {
  String? _selected; // 'farmer' or 'student'
  bool _submitting = false;
  bool _enableVoiceForFarmer = true;

  Future<void> _continue() async {
    if (_selected == null) return;
    setState(() => _submitting = true);
    await LocalStore.setUserRole(_selected!);
    // If farmer selected, persist continuous listening preference
    if (_selected == 'farmer') {
      await LocalStore.setContinuousListeningEnabled(_enableVoiceForFarmer);
    }
    // Navigation logic:
    // If farmer -> go to voice assistant intro (then speech recognition intro as existing flow)
    // If student -> skip both intros, go directly to auth
    if (!mounted) return;
    if (_selected == 'farmer') {
      // Farmer gets the voice assistant intro (feature tour, not auth)
      Navigator.of(context).pushNamed(AppRoutes.voiceAssistantIntro);
      return;
    }
    if (_selected == 'gardening') {
      await LocalStore.setVoiceIntroSeen(true);
      await LocalStore.setSpeechIntroSeen(true);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.auth);
      return;
    }
    // Student and researcher roles use the shared authentication flow.
    await LocalStore.setVoiceIntroSeen(true);
    await LocalStore.setSpeechIntroSeen(true);
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.auth);
  }

  @override
  void initState() {
    super.initState();
    // Load saved continuous listening preference
    LocalStore.isContinuousListeningEnabled()
        .then((v) {
          if (!mounted) return;
          setState(() {
            _enableVoiceForFarmer = v;
          });
        })
        .catchError((_) {});

    // Initialize three-tier translation system and preload translations
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeTranslations();
    });
  }

  Future<void> _initializeTranslations() async {
    // Three-Tier Translation System (Google → Azure → Fallback)
    // TranslationMixin uses UnifiedTranslationService automatically
    // All translations will use the priority chain for all 5 languages
    await preloadTranslations([
      // Role selection texts
      'Select your role',
      'Choose the option that best describes you',
      'Farmer',
      'Professional farmer managing crops',
      'Student/Researcher',
      'Learning about agriculture',
      'Gardening',
      'Home gardening and small-scale farming tools',
      'Voice assistant',
      'Continue',
      'Welcome to AgroAI Pro',
      // Additional common phrases
      'Choose',
      'Select',
      'Option',
      'Description',
    ]);
  }

  Widget _roleCard({
    required String roleKey,
    required String title,
    required String description,
    List<String>? dynamicLines,
    List<String>? dynamicEmojis,
    required IconData icon,
  }) {
    final selected = _selected == roleKey;
    return InkWell(
      onTap: () => setState(() => _selected = roleKey),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
          color: selected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.06)
              : Colors.white,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                  ),
                  if (selected &&
                      dynamicLines != null &&
                      dynamicLines.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: SloganRotator(
                        slogans: List.generate(dynamicLines.length, (i) {
                          final emoji =
                              (dynamicEmojis != null &&
                                  i < dynamicEmojis.length)
                              ? '${dynamicEmojis[i]} '
                              : '';
                          return '$emoji${dynamicLines[i]}';
                        }),
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: Colors.black54),
                        interval: const Duration(seconds: 3),
                      ),
                    ),
                ],
              ),
            ),
            if (selected)
              Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.genericWelcomeApp)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.roleSelectTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.roleGetStartedIntro,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                ),
                const SizedBox(height: 28),
                _roleCard(
                  roleKey: 'farmer',
                  title: l10n.roleFarmerOption,
                  description: l10n.roleFarmerDescription,
                  dynamicLines: [
                    l10n.roleFarmerLine1,
                    l10n.roleFarmerLine2,
                    l10n.roleFarmerLine3,
                    l10n.roleFarmerLine4,
                    l10n.roleFarmerLine5,
                  ],
                  dynamicEmojis: [
                    l10n.roleFarmerEmoji1,
                    l10n.roleFarmerEmoji2,
                    l10n.roleFarmerEmoji3,
                    l10n.roleFarmerEmoji4,
                    l10n.roleFarmerEmoji5,
                  ],
                  icon: Icons.agriculture_outlined,
                ),
                // Show voice assistant toggle for farmer when selected
                if (_selected == 'farmer')
                  Padding(
                    padding: const EdgeInsets.only(top: 12.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            // Use an existing localization where possible, otherwise fallback
                            // to a simple label suitable for farmers.
                            '${(l10n).roleFarmerOption} — Voice assistant',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Colors.black87),
                          ),
                        ),
                        Switch(
                          value: _enableVoiceForFarmer,
                          onChanged: (v) =>
                              setState(() => _enableVoiceForFarmer = v),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                _roleCard(
                  roleKey: 'student',
                  title: 'Student',
                  description: l10n.roleStudentDescription,
                  dynamicLines: [
                    l10n.roleStudentLine1,
                    l10n.roleStudentLine2,
                    l10n.roleStudentLine3,
                    l10n.roleStudentLine4,
                    l10n.roleStudentLine5,
                  ],
                  dynamicEmojis: [
                    l10n.roleStudentEmoji1,
                    l10n.roleStudentEmoji2,
                    l10n.roleStudentEmoji3,
                    l10n.roleStudentEmoji4,
                    l10n.roleStudentEmoji5,
                  ],
                  icon: Icons.school_outlined,
                ),
                const SizedBox(height: 18),
                _roleCard(
                  roleKey: 'gardening',
                  title: l10n.moduleGardening,
                  description: 'Home gardening and small-scale farming tools',
                  dynamicLines: [
                    l10n.roleGardeningLine1,
                    l10n.roleGardeningLine2,
                    l10n.roleGardeningLine3,
                    l10n.roleGardeningLine4,
                    l10n.roleGardeningLine5,
                  ],
                  dynamicEmojis: [
                    l10n.roleGardeningEmoji1,
                    l10n.roleGardeningEmoji2,
                    l10n.roleGardeningEmoji3,
                    l10n.roleGardeningEmoji4,
                    l10n.roleGardeningEmoji5,
                  ],
                  icon: Icons.yard_outlined,
                ),
                const SizedBox(height: 18),
                if (_selected != null)
                  SloganRotator(
                    slogans: _selected == 'farmer'
                        ? [
                            '${l10n.sloganFarmerEmoji1} ${l10n.sloganFarmer1}',
                            '${l10n.sloganFarmerEmoji2} ${l10n.sloganFarmer2}',
                            '${l10n.sloganFarmerEmoji3} ${l10n.sloganFarmer3}',
                            '${l10n.sloganFarmerEmoji4} ${l10n.sloganFarmer4}',
                            '${l10n.sloganFarmerEmoji5} ${l10n.sloganFarmer5}',
                          ]
                        : _selected == 'student'
                        ? [
                            '${l10n.sloganStudentEmoji1} ${l10n.sloganStudent1}',
                            '${l10n.sloganStudentEmoji2} ${l10n.sloganStudent2}',
                            '${l10n.sloganStudentEmoji3} ${l10n.sloganStudent3}',
                            '${l10n.sloganStudentEmoji4} ${l10n.sloganStudent4}',
                          ]
                        : [
                            '${l10n.sloganGardeningEmoji1} ${l10n.sloganGardening1}',
                            '${l10n.sloganGardeningEmoji2} ${l10n.sloganGardening2}',
                            '${l10n.sloganGardeningEmoji3} ${l10n.sloganGardening3}',
                            '${l10n.sloganGardeningEmoji4} ${l10n.sloganGardening4}',
                            '${l10n.sloganGardeningEmoji5} ${l10n.sloganGardening5}',
                          ],
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                  ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submitting || _selected == null
                        ? null
                        : _continue,
                    child: _submitting
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          )
                        : Text(l10n.roleContinueButton),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
