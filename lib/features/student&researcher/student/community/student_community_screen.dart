// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'dart:async';
import 'dart:io';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/features/farmer/chatbot/services/gemini_service.dart';
import 'services/student_community_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'ask_student_community_screen.dart';
import '/app/local_store.dart';
import '/features/farmer/user_profiles/user_profiles_screen.dart';
import '/services/translation/translation_mixin.dart';

class StudentCommunityScreen extends StatelessWidget {
  const StudentCommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _WhatsAppStyleStudentCommunity();
  }
}

// WhatsApp-style Student Community Groups
class _WhatsAppStyleStudentCommunity extends StatefulWidget {
  const _WhatsAppStyleStudentCommunity();

  @override
  State<_WhatsAppStyleStudentCommunity> createState() =>
      _WhatsAppStyleStudentCommunityState();
}

class _WhatsAppStyleStudentCommunityState
    extends State<_WhatsAppStyleStudentCommunity>
    with TranslationMixin {
  final StudentCommunityService _communityService = StudentCommunityService();

  final List<_StudyGroup> _groups = [
    _StudyGroup(
      id: 'crop_science_study',
      name: 'Crop Science Study Group �',
      icon: Icons.agriculture,
      color: Colors.green,
    ),
    _StudyGroup(
      id: 'plant_breeding_research',
      name: 'Plant Breeding Research 🌱',
      icon: Icons.yard,
      color: Colors.teal,
    ),
    _StudyGroup(
      id: 'soil_science_forum',
      name: 'Soil Science Forum �',
      icon: Icons.landscape,
      color: Colors.brown,
    ),
    _StudyGroup(
      id: 'agri_economics',
      name: 'Agricultural Economics 💰',
      icon: Icons.attach_money,
      color: Colors.orange,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _preloadStudentCommunityTranslations();
    _initializeGroups();
  }

  /// Preload all translations for Student Community Screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadStudentCommunityTranslations() {
    // Screen titles and headers
    tr('Student Study Groups');
    tr('Ask');
    tr('Ask the Study Group');

    // Study group names
    tr('Crop Science Study Group 🌾');
    tr('Plant Breeding Research 🌱');
    tr('Soil Science Forum 🏞️');
    tr('Agricultural Economics 💰');

    // Group list messages
    tr('Tap to start chatting');
    tr('No messages yet');
    tr('Be the first to start the conversation!');
    tr('{count} members');

    // Time-related phrases
    tr('{minutes}m ago');
    tr('{hours}h ago');
    tr('{days}d ago');
    tr('Yesterday');

    // Chat screen elements
    tr('Menu');
    tr('Type a message');
    tr('Photo attached');
    tr('Uploading image...');
    tr('✓ Image uploaded successfully!');
    tr('✓ Message sent!');

    // AI features
    tr('AI Auto-Response: ON');
    tr('AI Auto-Response: OFF');
    tr('🤖 AI will respond if no one replies within 5 minutes');
    tr('❌ AI auto-responses disabled');
    tr('AI auto-responses are disabled');
    tr('Ask AI for help');
    tr('AgroAI Assistant ✨');

    // Menu options
    tr('How it Works');
    tr('Clear Chat History');
    tr('How Community Chat Works');

    // Info dialog sections
    tr('💬 Real-time Messaging');
    tr(
      'All messages are synced in real-time with other farmers. You can share text, images, and get instant responses from the community.',
    );
    tr('🤖 AI Assistant');
    tr(
      'AgroAI automatically responds if no one replies within 30 seconds. You can also manually ask AI by tapping the 🧠 button.',
    );
    tr('🌍 Language Support');
    tr(
      'AI responds in your selected language ({language}). Set your language in Profile > Language Preferences.',
    );
    tr('🔔 AI Auto-Response Toggle');
    tr(
      'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses. When disabled, AI only responds when you tap the 🧠 button.',
    );
    tr('📷 Image Sharing');
    tr(
      'Tap the image icon to share photos of crops, pests, or diseases. AI can analyze images and provide advice.',
    );
    tr('🗑️ Chat History');
    tr(
      'Messages older than 7 days are automatically deleted to keep chats relevant and storage-efficient.',
    );
    tr('Got it!');

    // Clear history dialog
    tr('Clear Chat History?');
    tr(
      'This will permanently delete all messages in this group. This action cannot be undone.\n\nNote: This only clears messages, not the group itself.',
    );
    tr('Cancel');
    tr('Clear History');
    tr('Clearing chat history...');
    tr('Chat history cleared');
    tr('✓ Cleared {count} messages');

    // Error messages
    tr('Error: {error}');
    tr('Error picking image: {error}');
    tr('Error sending message: {error}');
    tr('Error clearing history: {error}');
    tr(
      '⚠️ Firebase not configured!\n\nPlease enable:\n1. Firestore Database (Test Mode)\n2. Storage (Test Mode)\n\nIn Firebase Console',
    );
    tr('⚠️ Firebase collection not found. Please check Firebase setup.');
    tr('OK');

    // AI response messages
    tr(
      'Sorry, I encountered an error while generating a response. Please try asking your question again, or rephrase it for better results.',
    );

    // Image error messages
    tr('Failed to load image');
    tr('Tap to retry');

    // Status indicators
    tr('Sending...');
    tr('Uploading...');
    tr('Processing...');

    // Language names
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

    // Additional features
    tr('Retry');
    tr('Delete');
    tr('Edit');
    tr('Copy');
    tr('Reply');
    tr('Forward');

    // Community interactions
    tr('New message');
    tr('Typing...');
    tr('Online');
    tr('Offline');
    tr('Active now');
    tr('Last seen');

    // Chat features
    tr('Search messages');
    tr('Mute notifications');
    tr('Unmute notifications');
    tr('Group info');
    tr('Members');
    tr('Media');
    tr('Links');
    tr('Documents');

    // Study group categories
    tr('Study Groups');
    tr('Research Groups');
    tr('Discussion Forums');
    tr('Project Teams');
    tr('Career Networks');

    // Message types
    tr('Text message');
    tr('Image message');
    tr('Video message');
    tr('Document');
    tr('Location');
    tr('Contact');

    // Notifications
    tr('New message from {user}');
    tr('{user} sent a photo');
    tr('{user} replied to your message');
    tr('AI responded to your question');

    // Group settings
    tr('Group Settings');
    tr('Edit Group Info');
    tr('Add Members');
    tr('Remove Members');
    tr('Leave Group');
    tr('Report Group');

    // Privacy settings
    tr('Who can add me to groups');
    tr('Everyone');
    tr('My contacts');
    tr('Nobody');

    // Media handling
    tr('Select from gallery');
    tr('Take photo');
    tr('Record video');
    tr('Share document');
    tr('Share location');

    // Confirmation messages
    tr('Are you sure?');
    tr('This action cannot be undone');
    tr('Confirm');
    tr('Yes');
    tr('No');

    // Success messages
    tr('Success');
    tr('Message sent');
    tr('Image uploaded');
    tr('Settings saved');
    tr('Group created');

    // Loading states
    tr('Loading messages...');
    tr('Loading groups...');
    tr('Connecting...');
    tr('Syncing...');

    // Empty states
    tr('No groups yet');
    tr('Create your first group');
    tr('No messages');
    tr('Start a conversation');

    // Study-specific terms
    tr('Study Material');
    tr('Assignment');
    tr('Question Paper');
    tr('Notes');
    tr('Reference');
    tr('Textbook');
    tr('Research Paper');
    tr('Thesis');
    tr('Project Report');

    // Academic subjects
    tr('Agriculture');
    tr('Crop Science');
    tr('Plant Breeding');
    tr('Soil Science');
    tr('Agricultural Economics');
    tr('Horticulture');
    tr('Plant Pathology');
    tr('Entomology');
    tr('Agricultural Engineering');
    tr('Food Technology');

    // Collaboration features
    tr('Share Notes');
    tr('Ask Question');
    tr('Answer Question');
    tr('Discuss Topic');
    tr('Study Together');
    tr('Form Study Group');

    // Feedback and ratings
    tr('Rate this response');
    tr('Helpful');
    tr('Not helpful');
    tr('Report issue');
    tr('Give feedback');

    debugPrint('✅ Student Community Screen: All translations preloaded');
  }

  Future<void> _initializeGroups() async {
    try {
      await _communityService.initializeGroups();
    } catch (e) {
      debugPrint('Groups already initialized: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(tr('Student Study Groups')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AskStudentCommunityScreen(),
            ),
          );
        },
        icon: const Icon(Icons.message),
        label: Text(tr('Ask')),
        tooltip: tr('Ask the Study Group'),
      ),
      body: ListView.separated(
        itemCount: _groups.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
        itemBuilder: (context, index) {
          final group = _groups[index];
          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('student_community_groups')
                .doc(group.id)
                .snapshots(),
            builder: (context, snapshot) {
              String lastMessage = tr('Tap to start chatting');
              String time = '';
              int unread = 0;
              int members = 0;

              if (snapshot.hasData && snapshot.data!.exists) {
                final data = snapshot.data!.data() as Map<String, dynamic>?;
                lastMessage = data?['lastMessage'] ?? tr('No messages yet');
                members = data?['members'] ?? 0;

                if (data?['lastMessageTime'] != null) {
                  final timestamp = data!['lastMessageTime'] as Timestamp;
                  final dateTime = timestamp.toDate();
                  final now = DateTime.now();
                  final difference = now.difference(dateTime);

                  if (difference.inMinutes < 60) {
                    time = tr(
                      '{minutes}m ago',
                    ).replaceAll('{minutes}', '${difference.inMinutes}');
                  } else if (difference.inHours < 24) {
                    time = tr(
                      '{hours}h ago',
                    ).replaceAll('{hours}', '${difference.inHours}');
                  } else if (difference.inDays == 1) {
                    time = tr('Yesterday');
                  } else if (difference.inDays < 7) {
                    time = tr(
                      '{days}d ago',
                    ).replaceAll('{days}', '${difference.inDays}');
                  } else {
                    time = '${dateTime.day}/${dateTime.month}';
                  }
                }
              }

              return ListTile(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _StudyGroupChatScreen(group: group),
                    ),
                  );
                },
                leading: CircleAvatar(
                  radius: 28,
                  backgroundColor: group.color.withValues(alpha: 0.2),
                  child: Icon(group.icon, color: group.color, size: 28),
                ),
                title: Text(
                  group.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: unread > 0
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (time.isNotEmpty)
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 12,
                          color: unread > 0
                              ? Colors.green
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (members > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        tr('{count} members').replaceAll('{count}', '$members'),
                        style: TextStyle(
                          fontSize: 10,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// Group Chat Model
// Study Group Model
class _StudyGroup {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  _StudyGroup({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}

// Real-time Firebase Study Group Chat Screen
class _StudyGroupChatScreen extends StatefulWidget {
  final _StudyGroup group;

  const _StudyGroupChatScreen({required this.group});

  @override
  State<_StudyGroupChatScreen> createState() => _StudyGroupChatScreenState();
}

class _StudyGroupChatScreenState extends State<_StudyGroupChatScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  final TextEditingController _messageController = TextEditingController();
  final StudentCommunityService _communityService = StudentCommunityService();
  final ScrollController _scrollController = ScrollController();

  Timer? _aiResponseTimer;
  XFile? _selectedImage;
  String? _selectedImagePath;
  String _userId = 'guest';
  String _userName = 'User';
  bool _isUploading = false;
  bool _aiResponseEnabled = true; // AI responses enabled by default
  late AnimationController _aiLogoAnimationController;
  String _userLanguage = 'en'; // Default language
  Set<String> _communityLanguages = {}; // User's community languages

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _loadUserLanguagePreference();
    _scheduleCleanup();
    // Initialize AI logo animation
    _aiLogoAnimationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  void _loadUserInfo() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _userId = user.uid;
      _userName = user.displayName ?? user.email?.split('@')[0] ?? 'User';
    } else {
      // Generate a guest ID
      _userId = 'guest_${DateTime.now().millisecondsSinceEpoch}';
      _userName = 'Guest';
    }
  }

  Future<void> _loadUserLanguagePreference() async {
    try {
      final profileJson = await LocalStore.loadProfile();
      if (profileJson != null) {
        final profile = UserProfile.fromJson(profileJson);
        setState(() {
          _userLanguage = profile.language.languageCode;
          _communityLanguages = profile.communityLanguages;
        });
        developer.log(
          '🌍 User language: $_userLanguage, Community languages: $_communityLanguages',
        );
      }
    } catch (e) {
      developer.log('Error loading language preference: $e');
    }
  }

  void _scheduleCleanup() {
    // Clean up old messages when entering the chat
    _communityService.deleteOldMessages(widget.group.id);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _aiResponseTimer?.cancel();
    _aiLogoAnimationController.dispose();
    super.dispose();
  }

  // Humanize AI response by removing markdown and cleaning up formatting (preserve URLs)
  String _humanizeResponse(String response) {
    String humanized = response;

    // Remove all ** bold markers
    humanized = humanized.replaceAll('**', '');

    // Remove markdown headers (# ## ###)
    humanized = humanized.replaceAll(
      RegExp(r'^#{1,6}\s+', multiLine: true),
      '',
    );

    // Remove backticks and code blocks (but preserve URLs)
    humanized = humanized.replaceAll(RegExp(r'`(?!http)'), '');
    humanized = humanized.replaceAll(RegExp(r'```[\s\S]*?```'), '');

    // Clean up excessive newlines (keep max 2)
    humanized = humanized.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    return humanized.trim();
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 40,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: widget.group.color.withValues(alpha: 0.2),
              child: Icon(
                widget.group.icon,
                color: widget.group.color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('student_community_groups')
                    .doc(widget.group.id)
                    .snapshots(),
                builder: (context, snapshot) {
                  int members = 0;
                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>?;
                    members = data?['members'] ?? 0;
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.group.name,
                        style: const TextStyle(fontSize: 16),
                      ),
                      Text(
                        tr('{count} members').replaceAll('{count}', '$members'),
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        actions: [
          // AI Toggle Button
          Tooltip(
            message: _aiResponseEnabled
                ? tr('AI Auto-Response: ON')
                : tr('AI Auto-Response: OFF'),
            child: IconButton(
              icon: Icon(
                _aiResponseEnabled ? Icons.smart_toy : Icons.smart_toy_outlined,
                color: _aiResponseEnabled ? Colors.green : Colors.grey,
              ),
              onPressed: () {
                setState(() {
                  _aiResponseEnabled = !_aiResponseEnabled;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(
                          _aiResponseEnabled
                              ? Icons.check_circle
                              : Icons.cancel,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _aiResponseEnabled
                                ? tr(
                                    '🤖 AI will respond if no one replies within 5 minutes',
                                  )
                                : tr('❌ AI auto-responses disabled'),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: _aiResponseEnabled
                        ? Colors.green
                        : Colors.orange,
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'clear_history') {
                _showClearHistoryDialog();
              } else if (value == 'how_it_works') {
                _showHowItWorksDialog();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'how_it_works',
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 20),
                    SizedBox(width: 12),
                    Text(tr('How it Works')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'clear_history',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep, size: 20, color: Colors.red),
                    SizedBox(width: 12),
                    Text(
                      tr('Clear Chat History'),
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // AI Status Banner
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: _aiResponseEnabled ? 0 : 40,
            child: _aiResponseEnabled
                ? const SizedBox.shrink()
                : Container(
                    width: double.infinity,
                    color: Colors.orange.shade100,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: Colors.orange.shade700,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          tr('AI auto-responses are disabled'),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _communityService.getMessagesStream(widget.group.id),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      tr(
                        'Error: {error}',
                      ).replaceAll('{error}', '${snapshot.error}'),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          widget.group.icon,
                          size: 64,
                          color: widget.group.color.withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          tr('No messages yet'),
                          style: TextStyle(
                            fontSize: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr('Be the first to start the conversation!'),
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final messages = snapshot.data!.docs;

                // Auto-scroll to bottom when new messages arrive
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      _scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final doc = messages[index];
                    final data = doc.data() as Map<String, dynamic>;

                    final messageUserId = data['userId'] ?? '';
                    final userName = data['userName'] ?? 'Unknown';
                    final message = data['message'] ?? '';
                    final imageUrl = data['imageUrl'];
                    final timestamp = data['timestamp'] as Timestamp?;
                    final isAI = data['isAI'] ?? false;
                    final isMine = messageUserId == _userId;

                    String time = '';
                    if (timestamp != null) {
                      final dateTime = timestamp.toDate();
                      time =
                          '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
                    }

                    return _MessageBubble(
                      userName: userName,
                      message: message,
                      time: time,
                      isMine: isMine,
                      isAI: isAI,
                      imageUrl: imageUrl,
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_selectedImagePath != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: kIsWeb
                                ? Image.network(
                                    _selectedImagePath!,
                                    width: 60,
                                    height: 60,
                                    fit: BoxFit.cover,
                                  )
                                : Image.file(
                                    File(_selectedImagePath!),
                                    width: 60,
                                    height: 60,
                                    fit: BoxFit.cover,
                                  ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr('Photo attached'),
                              style: TextStyle(fontSize: 14),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              setState(() {
                                _selectedImage = null;
                                _selectedImagePath = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  if (_isUploading)
                    Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text(tr('Uploading image...')),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.image),
                        onPressed: _isUploading ? null : _pickImage,
                      ),
                      // Manual AI Request Button
                      Tooltip(
                        message: tr('Ask AI for help'),
                        child: IconButton(
                          icon: Icon(
                            Icons.psychology,
                            color: _aiResponseEnabled
                                ? Colors.green.shade700
                                : Colors.blue.shade700,
                          ),
                          onPressed: _isUploading
                              ? null
                              : () {
                                  final messageText = _messageController.text
                                      .trim();
                                  if (messageText.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          tr(
                                            'Type a question first, then tap AI button',
                                          ),
                                        ),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                    return;
                                  }

                                  // Send message and immediately trigger AI
                                  _sendMessage();

                                  // Trigger AI response after a short delay (manual request)
                                  Future.delayed(
                                    const Duration(seconds: 2),
                                    () {
                                      _sendAIResponse(
                                        messageText,
                                        null,
                                        isManualRequest: true,
                                      );
                                    },
                                  );

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          ),
                                          SizedBox(width: 12),
                                          Text(tr('🤖 AI is thinking...')),
                                        ],
                                      ),
                                      duration: Duration(seconds: 3),
                                      backgroundColor: Colors.blue,
                                    ),
                                  );
                                },
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: tr('Type a message'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                          maxLines: null,
                          enabled: !_isUploading,
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        backgroundColor: _isUploading
                            ? Colors.grey
                            : Colors.green,
                        child: IconButton(
                          icon: const Icon(Icons.send, color: Colors.white),
                          onPressed: _isUploading ? null : _sendMessage,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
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
          _selectedImage = image;
          _selectedImagePath = image.path;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Error picking image: {error}').replaceAll('{error}', '$e'),
            ),
          ),
        );
      }
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty && _selectedImage == null) {
      return;
    }

    final messageText = _messageController.text.trim();
    final imageFile = _selectedImage;

    setState(() {
      _isUploading = true;
    });

    try {
      String? imageUrl;

      // Upload image if selected
      if (imageFile != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(tr('Uploading image...')),
              duration: Duration(seconds: 2),
            ),
          );
        }

        if (kIsWeb) {
          // Web: Read image as bytes
          final bytes = await imageFile.readAsBytes();
          imageUrl = await _communityService.uploadImage(
            imageBytes: bytes,
            groupId: widget.group.id,
            userId: _userId,
          );
        } else {
          // Mobile: Use file path
          imageUrl = await _communityService.uploadImage(
            imageFile: File(imageFile.path),
            groupId: widget.group.id,
            userId: _userId,
          );
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(tr('✓ Image uploaded successfully!')),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }

      // Send message to Firebase
      await _communityService.sendMessage(
        groupId: widget.group.id,
        userId: _userId,
        userName: _userName,
        message: messageText.isEmpty ? '📷 Photo' : messageText,
        imageUrl: imageUrl,
      );

      // Clear input
      setState(() {
        _messageController.clear();
        _selectedImage = null;
        _selectedImagePath = null;
        _isUploading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('✓ Message sent!')),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 1),
          ),
        );
      }

      // Scroll to bottom
      Future.delayed(const Duration(milliseconds: 300), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });

      // Cancel any existing timer
      _aiResponseTimer?.cancel();

      // Store the current message timestamp for checking replies later
      final messageTimestamp = DateTime.now();

      // Always start 30-second timer for testing (AI will explain if auto-response is disabled)
      developer.log(
        '⏱️ AI response timer started (30 seconds) - Enabled: $_aiResponseEnabled',
      );
      _aiResponseTimer = Timer(const Duration(seconds: 30), () {
        _checkAndTriggerAIResponse(messageText, imageUrl, messageTimestamp);
      });
    } catch (e) {
      setState(() {
        _isUploading = false;
      });

      String errorMessage = tr(
        'Error sending message: {error}',
      ).replaceAll('{error}', '$e');

      // Provide helpful error messages
      if (e.toString().contains('permission-denied') ||
          e.toString().contains('PERMISSION_DENIED')) {
        errorMessage = tr(
          '⚠️ Firebase not configured!\n\nPlease enable:\n1. Firestore Database (Test Mode)\n2. Storage (Test Mode)\n\nIn Firebase Console',
        );
      } else if (e.toString().contains('not-found')) {
        errorMessage = tr(
          '⚠️ Firebase collection not found. Please check Firebase setup.',
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: tr('OK'),
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }

      debugPrint('Send message error: $e');
    }
  }

  Future<void> _checkAndTriggerAIResponse(
    String userMessage,
    String? imageUrl,
    DateTime messageTimestamp,
  ) async {
    try {
      developer.log('🔍 Checking for replies after: $messageTimestamp');

      // Check if anyone replied after the user's message
      final hasReplies = await _communityService.hasRepliesAfterMessage(
        groupId: widget.group.id,
        messageTime: messageTimestamp,
        userId: _userId,
      );

      developer.log('📊 Has replies: $hasReplies');

      if (!hasReplies) {
        developer.log('✅ No replies found - triggering AI response');
        // No one replied, trigger automatic AI response
        await _sendAIResponse(userMessage, imageUrl, isManualRequest: false);
      } else {
        developer.log('👥 Someone already replied - skipping AI response');
      }
    } catch (e) {
      developer.log('❌ Error checking/triggering AI response: $e');
      debugPrint('Error checking/triggering AI response: $e');
    }
  }

  void _showHowItWorksDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.blue),
            SizedBox(width: 12),
            Text(tr('How Community Chat Works')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildInfoSection(
                tr('💬 Real-time Messaging'),
                tr(
                  'All messages are synced in real-time with other farmers. You can share text, images, and get instant responses from the community.',
                ),
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                tr('🤖 AI Assistant'),
                tr(
                  'AgroAI automatically responds if no one replies within 30 seconds. You can also manually ask AI by tapping the 🧠 button.',
                ),
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                tr('🌍 Language Support'),
                tr(
                  'AI responds in your selected language ({language}). Set your language in Profile > Language Preferences.',
                ).replaceAll('{language}', _getLanguageName(_userLanguage)),
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                tr('🔔 AI Auto-Response Toggle'),
                tr(
                  'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses. When disabled, AI only responds when you tap the 🧠 button.',
                ),
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                tr('📷 Image Sharing'),
                tr(
                  'Tap the image icon to share photos of crops, pests, or diseases. AI can analyze images and provide advice.',
                ),
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                tr('🗑️ Chat History'),
                tr(
                  'Messages older than 7 days are automatically deleted to keep chats relevant and storage-efficient.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Got it!')),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(String title, String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
      ],
    );
  }

  void _showClearHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 12),
            Text(tr('Clear Chat History?')),
          ],
        ),
        content: Text(
          tr(
            'This will permanently delete all messages in this group. This action cannot be undone.\n\nNote: This only clears messages, not the group itself.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _clearChatHistory();
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text(tr('Clear History')),
          ),
        ],
      ),
    );
  }

  Future<void> _clearChatHistory() async {
    try {
      // Show loading indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 12),
                Text(tr('Clearing chat history...')),
              ],
            ),
            duration: Duration(seconds: 30),
          ),
        );
      }

      // Delete all messages in the group
      final messagesSnapshot = await FirebaseFirestore.instance
          .collection('student_community_groups')
          .doc(widget.group.id)
          .collection('messages')
          .get();

      // Delete in batches (Firestore limit: 500 per batch)
      final batches = <WriteBatch>[];
      var currentBatch = FirebaseFirestore.instance.batch();
      var operationCount = 0;

      for (final doc in messagesSnapshot.docs) {
        currentBatch.delete(doc.reference);
        operationCount++;

        if (operationCount == 500) {
          batches.add(currentBatch);
          currentBatch = FirebaseFirestore.instance.batch();
          operationCount = 0;
        }
      }

      if (operationCount > 0) {
        batches.add(currentBatch);
      }

      // Commit all batches
      for (final batch in batches) {
        await batch.commit();
      }

      // Update group metadata
      await FirebaseFirestore.instance
          .collection('student_community_groups')
          .doc(widget.group.id)
          .update({
            'lastMessage': tr('Chat history cleared'),
            'lastMessageTime': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Text(
                  tr(
                    '✓ Cleared {count} messages',
                  ).replaceAll('{count}', '${messagesSnapshot.docs.length}'),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      developer.log(
        '🗑️ Cleared ${messagesSnapshot.docs.length} messages from ${widget.group.name}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Error clearing history: {error}').replaceAll('{error}', '$e'),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
      developer.log('❌ Error clearing chat history: $e');
    }
  }

  Future<void> _sendAIResponse(
    String userMessage,
    String? imageUrl, {
    bool isManualRequest = false,
  }) async {
    try {
      developer.log('🤖 Generating AI response for: $userMessage');

      final geminiService = GeminiService();
      String aiResponse;

      // Get language name for display
      String languageName = _getLanguageName(_userLanguage);

      // Create friendly context message based on AI status
      String contextPrefix;
      if (isManualRequest) {
        contextPrefix = '👋 Hey there! I\'m here to help you right away!\n\n';
      } else if (_aiResponseEnabled) {
        contextPrefix =
            '😊 Hi! I noticed you asked a question. Let me help you with that!\n\n';
      } else {
        contextPrefix =
            '👥 Hello! Our expert farmers seem to be busy at the moment, so I\'m jumping in to help you out! 🌾\n\n';
      }

      // Enhanced system prompt for friendly, humanized responses with language support and study materials
      final systemPrompt =
          '''You are a friendly agricultural tutor helping students and researchers. 
Response guidelines:
- Be warm, academic, and supportive like talking to a fellow student
- NEVER use asterisks (*) or markdown formatting symbols
- Use bullet points with emojis (•, 📚, 🔬, 🌾, 🌱, 🎓) for key points
- Keep responses SHORT and to the point (3-5 key points max)
- Use relevant academic emojis naturally in your response
- Write in a simple, easy-to-understand way for students
- Sound like a helpful study buddy or teaching assistant, not a formal textbook
- End with an encouraging academic note or emoji
- IMPORTANT: Respond in $languageName language

STUDY MATERIALS AND PDF NOTES:
When students ask for notes, study materials, or PDFs, provide:
1. Brief concept overview
2. Downloadable PDF links from trusted educational sources (ONLY use real, working links)
3. Recommended free resources from ICAR, NCERT, NIOS, agricultural universities

FORMAT for PDF recommendations:
📚 STUDY MATERIALS:

📖 Topic Name
Download: Working PDF URL
Source: Institution Name

Note: Provide actual working download links from official educational websites.

Example response with materials:
Hi! Here is what you need to know about Crop Rotation:

📚 Key Concepts:
• Crop rotation improves soil health
• Reduces pest and disease buildup
• Increases crop yield over time

📖 STUDY MATERIALS:

Crop Production and Management
Download: https://ncert.nic.in/textbook/pdf/hesc108.pdf
Source: NCERT Class 8 Science

Agricultural Practices Guide
Visit: https://icar.org.in for official ICAR publications

Happy studying! 🎓''';

      if (imageUrl != null && imageUrl.isNotEmpty) {
        developer.log(
          '📷 AI analyzing image with message: $userMessage (Language: $languageName)',
        );
        geminiService.startNewChat();
        final response = await geminiService.sendChatMessage(
          '$systemPrompt\n\nA student shared an image and asked: "$userMessage". Analyze the image and provide friendly academic advice with emojis and bullet points in $languageName. If relevant, suggest study materials or PDF notes.',
        );
        aiResponse = contextPrefix + _humanizeResponse(response);
      } else {
        developer.log(
          '💬 AI responding to text message: $userMessage (Language: $languageName)',
        );
        geminiService.startNewChat();

        // Check if student is asking for notes/study materials/PDFs
        final lowerMessage = userMessage.toLowerCase();
        final isAskingForMaterials =
            lowerMessage.contains('notes') ||
            lowerMessage.contains('pdf') ||
            lowerMessage.contains('study material') ||
            lowerMessage.contains('download') ||
            lowerMessage.contains('book') ||
            lowerMessage.contains('textbook') ||
            lowerMessage.contains('reference');

        final materialHint = isAskingForMaterials
            ? ' Include downloadable PDF links and study material recommendations from trusted sources (NCERT, ICAR, NIOS, agricultural universities).'
            : '';

        final response = await geminiService.sendChatMessage(
          '$systemPrompt\n\nA student asked: "$userMessage". Give friendly academic advice with emojis and bullet points in $languageName.$materialHint',
        );
        aiResponse = contextPrefix + _humanizeResponse(response);
      }

      developer.log(
        '✅ AI generated response: ${aiResponse.substring(0, aiResponse.length > 100 ? 100 : aiResponse.length)}...',
      );

      // Send AI response to Firebase
      await _communityService.sendAIResponse(
        groupId: widget.group.id,
        message: aiResponse,
      );

      developer.log('✅ AI response sent to Firebase successfully');
    } catch (e) {
      developer.log('❌ Error sending AI response: $e');
      // Send error message
      await _communityService.sendAIResponse(
        groupId: widget.group.id,
        message: tr(
          'Sorry, I encountered an error while generating a response. Please try asking your question again, or rephrase it for better results.',
        ),
      );
    }
  }
}

// Real-time Message Bubble
class _MessageBubble extends StatefulWidget {
  final String userName;
  final String message;
  final String time;
  final bool isMine;
  final bool isAI;
  final String? imageUrl;

  const _MessageBubble({
    required this.userName,
    required this.message,
    required this.time,
    required this.isMine,
    required this.isAI,
    this.imageUrl,
  });

  @override
  State<_MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<_MessageBubble> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: widget.isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.isMine) ...[
            if (widget.isAI)
              _AnimatedAIAvatar()
            else
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.blue,
                child: Text(
                  widget.userName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: widget.isMine
                    ? Colors.green.shade100
                    : widget.isAI
                    ? null
                    : theme.colorScheme.surfaceContainerHighest,
                gradient: widget.isAI && !widget.isMine
                    ? LinearGradient(
                        colors: [
                          const Color(0xFF7A3FFF).withValues(alpha: 0.08),
                          const Color(0xFF00C2FF).withValues(alpha: 0.05),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(12),
                  topRight: const Radius.circular(12),
                  bottomLeft: widget.isMine
                      ? const Radius.circular(12)
                      : Radius.zero,
                  bottomRight: widget.isMine
                      ? Radius.zero
                      : const Radius.circular(12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!widget.isMine)
                    Row(
                      children: [
                        if (widget.isAI)
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [
                                Color(0xFF7A3FFF), // geminiPurple
                                Color(0xFF00C2FF), // geminiBlue
                              ],
                            ).createShader(bounds),
                            child: Text(
                              tr('AgroAI Assistant ✨'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          )
                        else
                          Text(
                            widget.userName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        if (widget.isAI) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF7A3FFF), // geminiPurple
                                  Color(0xFF00C2FF), // geminiBlue
                                ],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'AI',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  if (!widget.isMine) const SizedBox(height: 4),
                  if (widget.imageUrl != null &&
                      widget.imageUrl!.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        widget.imageUrl!,
                        width: 250,
                        height: 250,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) {
                            developer.log('✅ Image loaded: ${widget.imageUrl}');
                            return child;
                          }
                          final progress =
                              loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                              : null;
                          developer.log(
                            '⏳ Loading image: ${(progress ?? 0) * 100}%',
                          );
                          return Container(
                            width: 250,
                            height: 250,
                            color: Colors.grey.shade200,
                            child: Center(
                              child: CircularProgressIndicator(value: progress),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          developer.log('❌ Image load error: $error');
                          developer.log('Image URL: ${widget.imageUrl}');
                          return Container(
                            width: 250,
                            height: 250,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.broken_image,
                                  size: 48,
                                  color: Colors.red.shade300,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  tr('Image failed to load'),
                                  style: TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  tr('Tap to retry'),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    if (widget.message.isNotEmpty &&
                        widget.message != '📷 Photo')
                      const SizedBox(height: 8),
                  ],
                  if (widget.message.isNotEmpty && widget.message != '📷 Photo')
                    _MessageTextWithLinks(message: widget.message),
                  const SizedBox(height: 4),
                  Text(
                    widget.time,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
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
}

// Message Text with Clickable Links Widget
class _MessageTextWithLinks extends StatelessWidget {
  final String message;

  const _MessageTextWithLinks({required this.message});

  @override
  Widget build(BuildContext context) {
    // Check if message contains URLs
    final urlPattern = RegExp(r'https?://[^\s]+', caseSensitive: false);

    if (!urlPattern.hasMatch(message)) {
      // No URLs found, return simple text
      return Text(message, style: const TextStyle(fontSize: 15));
    }

    // Split message into text and URL parts
    final parts = <TextSpan>[];
    var lastIndex = 0;

    for (final match in urlPattern.allMatches(message)) {
      // Add text before URL
      if (match.start > lastIndex) {
        parts.add(
          TextSpan(
            text: message.substring(lastIndex, match.start),
            style: const TextStyle(fontSize: 15),
          ),
        );
      }

      // Add clickable URL
      final url = match.group(0)!;
      parts.add(
        TextSpan(
          text: url,
          style: const TextStyle(
            fontSize: 15,
            color: Colors.blue,
            decoration: TextDecoration.underline,
          ),
          // Note: For actual URL launching, you would need url_launcher package
          // This shows the URL is clickable visually
        ),
      );

      lastIndex = match.end;
    }

    // Add remaining text after last URL
    if (lastIndex < message.length) {
      parts.add(
        TextSpan(
          text: message.substring(lastIndex),
          style: const TextStyle(fontSize: 15),
        ),
      );
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        children: parts,
      ),
    );
  }
}

// Animated AI Avatar with Gemini-style Sparkle Icon
class _AnimatedAIAvatar extends StatefulWidget {
  const _AnimatedAIAvatar();

  @override
  State<_AnimatedAIAvatar> createState() => _AnimatedAIAvatarState();
}

class _AnimatedAIAvatarState extends State<_AnimatedAIAvatar>
    with SingleTickerProviderStateMixin {
  // Gemini-style gradient colors
  static const Color geminiBlue = Color(0xFF00C2FF);
  static const Color geminiPurple = Color(0xFF7A3FFF);
  static const Color geminiPink = Color(0xFFFF3BE0);

  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(
      begin: 0.85,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  geminiPurple.withValues(alpha: 0.15),
                  geminiBlue.withValues(alpha: 0.1),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [geminiPurple, geminiBlue, geminiPink],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ).createShader(bounds),
                child: const Icon(
                  Icons.auto_awesome,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
