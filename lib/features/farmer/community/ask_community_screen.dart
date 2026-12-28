// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/community_service.dart';
import '../chatbot/services/gemini_service.dart';
import '/app/local_store.dart';
import '../user_profiles/user_profiles_screen.dart';
import '/services/translation/translation_mixin.dart';

/// Ask Community Screen - Post questions/photos to all community groups
class AskCommunityScreen extends StatefulWidget {
  const AskCommunityScreen({super.key});

  @override
  State<AskCommunityScreen> createState() => _AskCommunityScreenState();
}

class _AskCommunityScreenState extends State<AskCommunityScreen>
    with TranslationMixin {
  final TextEditingController _questionController = TextEditingController();
  final CommunityService _communityService = CommunityService();

  String? _selectedImagePath;
  String _selectedGroup = 'agricultural_advice'; // Default group
  bool _isPosting = false;
  String _userLanguage = 'en'; // Default language

  List<Map<String, dynamic>> get _groups => [
    {
      'id': 'agricultural_advice',
      'name': tr('Agricultural Advice 🌱'),
      'icon': Icons.eco,
    },
    {
      'id': 'pest_control',
      'name': tr('Pest Control 🐛'),
      'icon': Icons.bug_report,
    },
    {
      'id': 'weather_updates',
      'name': tr('Weather Updates 🌦️'),
      'icon': Icons.cloud,
    },
    {
      'id': 'market_prices',
      'name': tr('Market Prices 💰'),
      'icon': Icons.currency_rupee,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadUserLanguagePreference();
    _preloadAskCommunityTranslations();
  }

  void _preloadAskCommunityTranslations() {
    // Screen titles
    tr('Ask Community');
    tr('Ask the Community');
    tr('Community Question');
    tr('Post Question');
    tr('New Question');
    tr('Ask Question');

    // Group selection
    tr('Select Community Group');
    tr('Choose Group');
    tr('Select Group');
    tr('Community Group');
    tr('Pick a Group');

    // Community groups (with emojis)
    tr('Agricultural Advice 🌱');
    tr('Pest Control 🐛');
    tr('Weather Updates 🌦️');
    tr('Market Prices 💰');

    // Community groups (plain text)
    tr('Agricultural Advice');
    tr('Farming Advice');
    tr('Crop Advice');
    tr('Pest Control');
    tr('Pest Management');
    tr('Insect Control');
    tr('Weather Updates');
    tr('Weather Info');
    tr('Climate Updates');
    tr('Market Prices');
    tr('Price Information');
    tr('Market Rates');

    // Question input
    tr('Your Question');
    tr('Write your question');
    tr('Type your question');
    tr('Enter question');
    tr(
      'Describe your farming problem or question...\n\nExample:\n• My tomato plants have yellow leaves, what should I do?\n• Which fertilizer is best for rice cultivation?\n• How to control pests naturally?',
    );
    tr('Ask your question here');
    tr('What\'s your farming question?');

    // Photo upload
    tr('Add Photo (Optional)');
    tr('Photo (Optional)');
    tr('Image (Optional)');
    tr('Add Photo');
    tr('Add Image');
    tr('Upload Photo');
    tr('Remove Photo');
    tr('Delete Photo');
    tr('Change Photo');
    tr('Replace Photo');
    tr('Add Photo of Your Crop/Problem');
    tr('Upload crop image');
    tr('Take or select photo');

    // Actions
    tr('Post');
    tr('Submit');
    tr('Send');
    tr('Posting...');
    tr('Submitting...');
    tr('Sending...');
    tr('Post to Community');
    tr('Share with Community');
    tr('Ask Community');

    // Success messages
    tr('Posted Successfully');
    tr('Question posted');
    tr(
      '✅ Question posted successfully!\n💡 AgroAI will respond in 5 min if no one replies',
    );
    tr('Posted to community');
    tr('Shared successfully');
    tr('View');
    tr('See Question');

    // Error messages
    tr('Please write a question or select an image');
    tr('Question or image required');
    tr('Add question or photo');
    tr('Error picking image');
    tr('Cannot select image');
    tr('Image selection failed');
    tr('Failed to post question');
    tr('Cannot post question');
    tr('Posting failed');
    tr('Error posting question');
    tr('Upload failed');

    // Info messages
    tr(
      'Ask your farming questions here. The community and AgroAI will help you!',
    );
    tr('Get help from farmers');
    tr('Community will answer');
    tr('💡 Tip: Add a clear photo for better responses');
    tr('Clear photos get better answers');
    tr('Photo helps identify problems');

    // AI response messages
    tr(
      'Sorry, I encountered an error. Please try asking again or wait for community members to respond.',
    );
    tr('AgroAI will respond soon');
    tr('Waiting for responses');
    tr('AI responding');

    // Navigation
    tr('Back');
    tr('Close');
    tr('Cancel');
    tr('Done');

    // Loading states
    tr('Loading...');
    tr('Uploading...');
    tr('Processing...');
    tr('Please wait...');

    // File operations
    tr('Selecting image...');
    tr('Uploading image...');
    tr('Image uploaded');
    tr('Upload complete');

    // User info
    tr('Guest');
    tr('Anonymous');
    tr('User');
    tr('Farmer');

    // Additional prompts
    tr('What\'s wrong with your crops?');
    tr('Need farming advice?');
    tr('Ask the community');
    tr('Share your problem');
    tr('Get expert help');

    // Photo-related
    tr('📷 Photo');
    tr('Image');
    tr('Picture');
    tr('Crop photo');
    tr('Problem photo');

    // Language-related
    tr('English');
    tr('Hindi');
    tr('Tamil');
    tr('Telugu');
    tr('Kannada');
    tr('Malayalam');
    tr('Marathi');
    tr('Bengali');
    tr('Gujarati');
    tr('Punjabi');
    tr('Odia');
    tr('Assamese');

    // Response timing
    tr('5 minutes');
    tr('No replies yet');
    tr('Someone will respond');
    tr('Community response');
    tr('AI response');

    // Status indicators
    tr('Checking responses...');
    tr('Sending AI response...');
    tr('Generating answer...');
    tr('Analyzing question...');

    debugPrint('✅ Ask Community Screen: All translations preloaded');
  }

  Future<void> _loadUserLanguagePreference() async {
    try {
      final profileJson = await LocalStore.loadProfile();
      if (profileJson != null) {
        final profile = UserProfile.fromJson(profileJson);
        setState(() {
          _userLanguage = profile.language.languageCode;
        });
      }
    } catch (e) {
      debugPrint('Error loading language preference: $e');
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  // Get language name from language code
  String _getLanguageName(String languageCode) {
    const languageMap = {
      'en': 'English',
      'hi': 'Hindi',
      'ta': 'Tamil',
      'te': 'Telugu',
      'kn': 'Kannada',
      'ml': 'Malayalam',
      'mr': 'Marathi',
      'bn': 'Bengali',
      'gu': 'Gujarati',
      'pa': 'Punjabi',
      'or': 'Odia',
      'as': 'Assamese',
    };
    return languageMap[languageCode] ?? 'English';
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImagePath = image.path;
        });
      }
    } catch (e) {
      _showError(tr('Error picking image: $e'));
    }
  }

  Future<void> _postQuestion() async {
    final question = _questionController.text.trim();

    if (question.isEmpty && _selectedImagePath == null) {
      _showError(tr('Please write a question or select an image'));
      return;
    }

    setState(() {
      _isPosting = true;
    });

    try {
      // Get user info
      final user = FirebaseAuth.instance.currentUser;
      final userId =
          user?.uid ?? 'guest_${DateTime.now().millisecondsSinceEpoch}';
      final userName =
          user?.displayName ?? user?.email?.split('@')[0] ?? 'Guest';

      // Upload image if selected
      String? imageUrl;
      if (_selectedImagePath != null) {
        debugPrint('📤 Uploading image from: $_selectedImagePath');
        imageUrl = await _communityService.uploadImage(
          imageFile: File(_selectedImagePath!),
          groupId: _selectedGroup,
          userId: userId,
        );
        debugPrint('✅ Image uploaded successfully: $imageUrl');
      }

      // Post to selected group
      debugPrint('📝 Sending message to group: $_selectedGroup');
      debugPrint('   User: $userName ($userId)');
      debugPrint('   Message: $question');
      debugPrint('   Image URL: $imageUrl');

      await _communityService.sendMessage(
        groupId: _selectedGroup,
        userId: userId,
        userName: userName,
        message: question.isEmpty ? '📷 Photo' : question,
        imageUrl: imageUrl,
      );

      debugPrint('✅ Message sent successfully to Firestore!');

      // Schedule AI response after 5 minutes if no one replies
      _scheduleAIResponse(
        groupId: _selectedGroup,
        userId: userId,
        userMessage: question,
        imageUrl: imageUrl,
      );

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                '✅ Question posted successfully!\n💡 AgroAI will respond in 5 min if no one replies',
              ),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: tr('View'),
              textColor: Colors.white,
              onPressed: () {
                Navigator.pop(context); // Go back to community groups
              },
            ),
          ),
        );

        // Clear form
        setState(() {
          _questionController.clear();
          _selectedImagePath = null;
          _isPosting = false;
        });

        // Navigate back after 2 seconds
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            Navigator.pop(context);
          }
        });
      }
    } catch (e) {
      debugPrint('❌ Error posting question: $e');
      debugPrint('   Stack trace: ${StackTrace.current}');
      setState(() {
        _isPosting = false;
      });
      _showError(tr('Error posting question: $e'));
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  /// Schedule AI response after 5 minutes if no one else replies
  void _scheduleAIResponse({
    required String groupId,
    required String userId,
    required String userMessage,
    String? imageUrl,
  }) {
    // Use Future.delayed to schedule AI response after 5 minutes
    Future.delayed(const Duration(minutes: 5), () async {
      await _checkAndSendAIResponse(
        groupId: groupId,
        userId: userId,
        userMessage: userMessage,
        imageUrl: imageUrl,
      );
    });
  }

  /// Check if anyone replied, and send AI response if not
  Future<void> _checkAndSendAIResponse({
    required String groupId,
    required String userId,
    required String userMessage,
    String? imageUrl,
  }) async {
    try {
      // Check if anyone replied in the last 5 minutes
      final hasReplies = await _communityService.hasRepliesAfterMessage(
        groupId: groupId,
        messageTime: DateTime.now().subtract(const Duration(minutes: 5)),
        userId: userId,
      );

      if (!hasReplies) {
        // No one replied - send AI response
        await _sendAIResponse(
          groupId: groupId,
          userMessage: userMessage,
          imageUrl: imageUrl,
        );
      }
    } catch (e) {
      debugPrint('Error checking/sending AI response: $e');
    }
  }

  /// Send AI response using Gemini
  Future<void> _sendAIResponse({
    required String groupId,
    required String userMessage,
    String? imageUrl,
  }) async {
    try {
      final geminiService = GeminiService();

      // Set user language on GeminiService
      geminiService.setLanguage(_userLanguage);
      debugPrint(
        '🌐 ASK COMMUNITY: GeminiService language set to: $_userLanguage',
      );

      String aiResponse;
      String languageName = _getLanguageName(_userLanguage);

      if (imageUrl != null && imageUrl.isNotEmpty) {
        // For image questions, provide context-aware response
        geminiService.startNewChat();
        aiResponse = await geminiService.sendChatMessage(
          'A farmer shared an image and asked: "$userMessage". '
          'Provide helpful agricultural advice based on this question in $languageName language. '
          'If the image shows a crop problem, give specific treatment recommendations in $languageName.',
        );
      } else {
        // Text-only question
        geminiService.startNewChat();
        aiResponse = await geminiService.sendChatMessage(
          'Respond in $languageName language to this farmer\'s question: "$userMessage". '
          'Provide practical agricultural advice.',
        );
      }

      // Post AI response to the group
      await _communityService.sendAIResponse(
        groupId: groupId,
        message: aiResponse,
      );

      debugPrint('✅ AgroAI responded to question in $groupId');
    } catch (e) {
      debugPrint('❌ Error sending AI response: $e');
      // Send error message as fallback
      await _communityService.sendAIResponse(
        groupId: groupId,
        message: tr(
          'Sorry, I encountered an error. Please try asking again or wait for community members to respond.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Ask Community')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue.shade700),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr(
                        'Ask your farming questions here. The community and AgroAI will help you!',
                      ),
                      style: TextStyle(
                        color: Colors.blue.shade900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Select Group
            Text(
              tr('Select Community Group'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outline),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedGroup,
                  isExpanded: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  items: _groups.map((group) {
                    return DropdownMenuItem<String>(
                      value: group['id'],
                      child: Row(
                        children: [
                          Icon(group['icon'] as IconData, size: 24),
                          const SizedBox(width: 12),
                          Text(group['name'] as String),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: _isPosting
                      ? null
                      : (value) {
                          setState(() {
                            _selectedGroup = value!;
                          });
                        },
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Question Input
            Text(
              tr('Your Question'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _questionController,
              enabled: !_isPosting,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: tr(
                  'Describe your farming problem or question...\n\nExample:\n• My tomato plants have yellow leaves, what should I do?\n• Which fertilizer is best for rice cultivation?\n• How to control pests naturally?',
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: theme.colorScheme.surface,
              ),
            ),

            const SizedBox(height: 24),

            // Image Selection
            Text(
              tr('Add Photo (Optional)'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            if (_selectedImagePath != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_selectedImagePath!),
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: _isPosting
                            ? null
                            : () {
                                setState(() {
                                  _selectedImagePath = null;
                                });
                              },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            OutlinedButton.icon(
              onPressed: _isPosting ? null : _pickImage,
              icon: const Icon(Icons.add_photo_alternate),
              label: Text(
                _selectedImagePath == null
                    ? tr('Add Photo of Your Crop/Problem')
                    : tr('Change Photo'),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Post Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isPosting ? null : _postQuestion,
                icon: _isPosting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),
                label: Text(
                  _isPosting ? tr('Posting...') : tr('Post to Community'),
                  style: const TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Info text
            Center(
              child: Text(
                tr('💡 Tip: Add a clear photo for better responses'),
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
