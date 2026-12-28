// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/student_community_service.dart';
import '../../../farmer/chatbot/services/gemini_service.dart';
import '/app/local_store.dart';
import '../../../farmer/user_profiles/user_profiles_screen.dart';
import '/services/translation/translation_mixin.dart';

/// Ask Student Community Screen - Post questions/photos to all study groups
class AskStudentCommunityScreen extends StatefulWidget {
  const AskStudentCommunityScreen({super.key});

  @override
  State<AskStudentCommunityScreen> createState() =>
      _AskStudentCommunityScreenState();
}

class _AskStudentCommunityScreenState extends State<AskStudentCommunityScreen>
    with TranslationMixin {
  final TextEditingController _questionController = TextEditingController();
  final StudentCommunityService _communityService = StudentCommunityService();

  String? _selectedImagePath;
  String _selectedGroup = 'study_help'; // Default group
  bool _isPosting = false;
  String _userLanguage = 'en'; // Default language

  final List<Map<String, dynamic>> _groups = [
    {'id': 'study_help', 'name': 'Study Help 📚', 'icon': Icons.school},
    {
      'id': 'research_discussion',
      'name': 'Research Discussion 🔬',
      'icon': Icons.science,
    },
    {'id': 'career_guidance', 'name': 'Career Guidance 💼', 'icon': Icons.work},
    {
      'id': 'project_collaboration',
      'name': 'Project Collaboration 🤝',
      'icon': Icons.group_work,
    },
  ];

  @override
  void initState() {
    super.initState();
    _preloadAskCommunityTranslations();
    _loadUserLanguagePreference();
  }

  /// Preload all translations for Ask Student Community Screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadAskCommunityTranslations() {
    // Screen titles and headers
    tr('Ask Study Community');
    tr('Select Study Group');
    tr('Your Question');
    tr('Add Photo (Optional)');
    tr('Post to Community');
    tr('Posting...');

    // Study group names and categories
    tr('Study Help 📚');
    tr('Research Discussion 🔬');
    tr('Career Guidance 💼');
    tr('Project Collaboration 🤝');

    // Info and help messages
    tr(
      'Ask your study questions here. The community and StudyAI will help you!',
    );
    tr(
      '💡 Tip: Add a clear photo of your notes or problem for better responses',
    );

    // Question placeholder and examples
    tr(
      'Describe your study problem or question...\n\nExample:\n• Can someone explain Newton\'s laws of motion?\n• Which algorithm is best for sorting large datasets?\n• How to prepare for competitive exams?',
    );
    tr('Describe your study problem or question...');
    tr('Example:');
    tr('• Can someone explain Newton\'s laws of motion?');
    tr('• Which algorithm is best for sorting large datasets?');
    tr('• How to prepare for competitive exams?');

    // Image-related messages
    tr('Add Photo of Your Notes/Problem');
    tr('Change Photo');
    tr('Select Image Source');
    tr('Camera');
    tr('Gallery');
    tr('📷 Photo');

    // Success messages
    tr(
      '✅ Question posted successfully!\n💡 StudyAI will respond in 30 sec if no one replies',
    );
    tr('✅ Question posted successfully!');
    tr('💡 StudyAI will respond in 30 sec if no one replies');
    tr('View');

    // Error messages
    tr('Please write a question or select an image');
    tr('Error picking image: {error}');
    tr('Error posting question: {error}');
    tr(
      'Sorry, I encountered an error. Please try asking again or wait for community members to respond.',
    );

    // Menu items
    tr('Menu');

    // AI response context
    tr(
      'A student shared an image and asked: "{question}". Provide helpful academic advice based on this question in {language} language. If the image shows study notes, diagrams, or problems, give specific guidance and explanations in {language}.',
    );
    tr(
      'Respond in {language} language to this student\'s question: "{question}". Provide practical academic advice and study guidance.',
    );

    // Button labels
    tr('Post');
    tr('Cancel');
    tr('Remove');
    tr('Upload');

    // Status messages
    tr('Uploading...');
    tr('Sending...');
    tr('Processing...');
    tr('Please wait...');

    // Validation messages
    tr('Question is required');
    tr('Please select a study group');
    tr('Image is too large');
    tr('Invalid image format');
    tr('Upload failed');

    // Community features
    tr('Ask Question');
    tr('Share Knowledge');
    tr('Help Others');
    tr('Get Answers');
    tr('Community Support');
    tr('Study Together');

    // Study group descriptions
    tr('Get help with your studies and homework');
    tr('Discuss research topics and methodologies');
    tr('Career advice and guidance');
    tr('Collaborate on projects with peers');

    // Posting guidelines
    tr('Be specific with your question');
    tr('Include relevant details');
    tr('Add photos if helpful');
    tr('Be respectful to others');
    tr('Search before asking');

    // Response types
    tr('Community Answer');
    tr('AI Response');
    tr('StudyAI Response');
    tr('Peer Response');
    tr('Expert Answer');

    // Time-related
    tr('Just now');
    tr('{minutes} minutes ago');
    tr('{hours} hours ago');
    tr('{days} days ago');
    tr('Posted {time}');

    // Interaction messages
    tr('Waiting for responses...');
    tr('Someone is typing...');
    tr('No responses yet');
    tr('Be the first to answer!');

    // Image handling
    tr('Image uploaded successfully');
    tr('Failed to upload image');
    tr('Image size should be less than 5MB');
    tr('Supported formats: JPG, PNG');

    // Question types
    tr('Study Question');
    tr('Research Query');
    tr('Career Question');
    tr('Project Help');
    tr('General Question');

    // Priority indicators
    tr('Urgent');
    tr('Normal');
    tr('Low Priority');

    // Study subjects
    tr('Mathematics');
    tr('Physics');
    tr('Chemistry');
    tr('Biology');
    tr('Computer Science');
    tr('Engineering');
    tr('Agriculture');
    tr('Economics');
    tr('Business');
    tr('Languages');

    // Action confirmations
    tr('Are you sure you want to post this question?');
    tr('Are you sure you want to cancel?');
    tr('Your question will be visible to all group members');
    tr('Confirm Post');

    // Help text
    tr('How to ask a good question:');
    tr('1. Be clear and specific');
    tr('2. Provide context and background');
    tr('3. Include what you\'ve tried');
    tr('4. Add relevant images or diagrams');
    tr('5. Use proper formatting');

    // Community guidelines
    tr('Community Guidelines');
    tr('Be respectful and helpful');
    tr('No spam or promotional content');
    tr('Keep questions study-related');
    tr('Give credit to sources');

    // Notification messages
    tr('You will be notified when someone responds');
    tr('Turn on notifications to get updates');
    tr('Notifications enabled');
    tr('Notifications disabled');

    // Language-specific prompts
    tr('English');
    tr('Hindi');
    tr('Tamil');
    tr('Telugu');
    tr('Kannada');

    // Additional features
    tr('Add Tags');
    tr('Select Category');
    tr('Mark as Solved');
    tr('Edit Question');
    tr('Delete Question');
    tr('Report Issue');

    // Feedback messages
    tr('Thank you for posting!');
    tr('Your question helps the community');
    tr('Keep learning and growing');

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
      _showError('Error picking image: $e');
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

      // Schedule AI response after 30 seconds if no one replies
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
                '✅ Question posted successfully!\n💡 StudyAI will respond in 30 sec if no one replies',
              ),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: tr('View'),
              textColor: Colors.white,
              onPressed: () {
                Navigator.pop(context); // Go back to study groups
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
      _showError(
        tr('Error posting question: {error}').replaceAll('{error}', '$e'),
      );
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  /// Schedule AI response after 30 seconds if no one else replies
  void _scheduleAIResponse({
    required String groupId,
    required String userId,
    required String userMessage,
    String? imageUrl,
  }) {
    // Use Future.delayed to schedule AI response after 30 seconds
    Future.delayed(const Duration(seconds: 30), () async {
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
      // Check if anyone replied in the last 30 seconds
      final hasReplies = await _communityService.hasRepliesAfterMessage(
        groupId: groupId,
        messageTime: DateTime.now().subtract(const Duration(seconds: 30)),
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
      String aiResponse;
      String languageName = _getLanguageName(_userLanguage);

      if (imageUrl != null && imageUrl.isNotEmpty) {
        // For image questions, provide context-aware response
        geminiService.startNewChat();
        aiResponse = await geminiService.sendChatMessage(
          'A student shared an image and asked: "$userMessage". '
          'Provide helpful academic advice based on this question in $languageName language. '
          'If the image shows study notes, diagrams, or problems, give specific guidance and explanations in $languageName.',
        );
      } else {
        // Text-only question
        geminiService.startNewChat();
        aiResponse = await geminiService.sendChatMessage(
          'Respond in $languageName language to this student\'s question: "$userMessage". '
          'Provide practical academic advice and study guidance.',
        );
      }

      // Post AI response to the group
      await _communityService.sendAIResponse(
        groupId: groupId,
        message: aiResponse,
      );

      debugPrint('✅ StudyAI responded to question in $groupId');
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
        title: Text(tr('Ask Study Community')),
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
                        'Ask your study questions here. The community and StudyAI will help you!',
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
              tr('Select Study Group'),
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
                  'Describe your study problem or question...\n\nExample:\n• Can someone explain Newton\'s laws of motion?\n• Which algorithm is best for sorting large datasets?\n• How to prepare for competitive exams?',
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
                    ? tr('Add Photo of Your Notes/Problem')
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
                  backgroundColor: Colors.deepPurple,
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
                tr(
                  '💡 Tip: Add a clear photo of your notes or problem for better responses',
                ),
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
