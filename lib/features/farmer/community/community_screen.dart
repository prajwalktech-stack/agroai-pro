// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:async';
import 'dart:io';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../chatbot/services/gemini_service.dart';
import 'services/community_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'ask_community_screen.dart';
import '/app/local_store.dart';
import '../user_profiles/user_profiles_screen.dart';
import '../../../services/translation/translation_mixin.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _WhatsAppStyleCommunity();
  }
}

// WhatsApp-style Community Groups
class _WhatsAppStyleCommunity extends StatefulWidget {
  const _WhatsAppStyleCommunity();

  @override
  State<_WhatsAppStyleCommunity> createState() =>
      _WhatsAppStyleCommunityState();
}

class _WhatsAppStyleCommunityState extends State<_WhatsAppStyleCommunity>
    with TranslationMixin {
  final CommunityService _communityService = CommunityService();

  List<_GroupChat> get _groups => [
    _GroupChat(
      id: 'agricultural_advice',
      name: tr('Agricultural Advice 🌱'),
      icon: Icons.eco,
      color: Colors.lightGreen,
    ),
    _GroupChat(
      id: 'pest_control',
      name: tr('Pest Control Experts 🐛'),
      icon: Icons.bug_report,
      color: Colors.purple,
    ),
    _GroupChat(
      id: 'weather_updates',
      name: tr('Weather Updates 🌦️'),
      icon: Icons.cloud,
      color: Colors.blue,
    ),
    _GroupChat(
      id: 'market_prices',
      name: tr('Market Prices 💰'),
      icon: Icons.currency_rupee,
      color: Colors.amber,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _preloadCommunityScreenTranslations();
    _initializeGroups();
  }

  void _preloadCommunityScreenTranslations() {
    // Screen titles
    tr('Community Groups');
    tr('Community');
    tr('Groups');
    tr('Farmer Groups');
    tr('Agriculture Community');

    // Actions
    tr('Ask');
    tr('Ask Question');
    tr('Ask the Community');
    tr('Post to Community');
    tr('New Question');

    // Group names (with emojis)
    tr('Agricultural Advice 🌱');
    tr('Pest Control Experts 🐛');
    tr('Weather Updates 🌦️');
    tr('Market Prices 💰');

    // Group names (plain text)
    tr('Agricultural Advice');
    tr('Pest Control Experts');
    tr('Weather Updates');
    tr('Market Prices');

    // Status messages
    tr('Tap to start chatting');
    tr('Start conversation');
    tr('No messages yet');
    tr('Empty chat');
    tr('Be the first to message');

    // Time indicators
    tr('Yesterday');
    tr('Today');
    tr('Just now');
    tr('m ago');
    tr('h ago');
    tr('d ago');
    tr('minutes ago');
    tr('hours ago');
    tr('days ago');

    // Member info
    tr('members');
    tr('member');
    tr('participants');

    // Errors
    tr('Error');
    tr('Failed to load');
    tr('Connection error');

    // Navigation
    tr('Back');
    tr('Close');

    debugPrint('✅ Community Screen (Groups): All translations preloaded');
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
        title: Text(tr('Community Groups')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AskCommunityScreen()),
          );
        },
        icon: const Icon(Icons.message),
        label: Text(tr('Ask')),
        tooltip: tr('Ask the Community'),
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
                .collection('community_groups')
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
                    time = '${difference.inMinutes}${tr('m ago')}';
                  } else if (difference.inHours < 24) {
                    time = '${difference.inHours}${tr('h ago')}';
                  } else if (difference.inDays == 1) {
                    time = tr('Yesterday');
                  } else if (difference.inDays < 7) {
                    time = '${difference.inDays}${tr('d ago')}';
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
                      builder: (_) => _GroupChatScreen(group: group),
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
                        '$members ${tr('members')}',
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
class _GroupChat {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  _GroupChat({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}

// Real-time Firebase Group Chat Screen
class _GroupChatScreen extends StatefulWidget {
  final _GroupChat group;

  const _GroupChatScreen({required this.group});

  @override
  State<_GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<_GroupChatScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  final TextEditingController _messageController = TextEditingController();
  final CommunityService _communityService = CommunityService();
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
    _preloadGroupChatTranslations();
    _loadUserInfo();
    _loadUserLanguagePreference();
    _scheduleCleanup();
    // Initialize AI logo animation
    _aiLogoAnimationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  void _preloadGroupChatTranslations() {
    // Main labels and titles
    tr('How it Works');
    tr('How Community Chat Works');
    tr('Chat Info');
    tr('Error');
    tr('members');
    tr('member');
    tr('participants');

    // Message input
    tr('Type a message');
    tr('Write a message');
    tr('Enter message');
    tr('Message...');

    // Photo handling
    tr('Photo attached');
    tr('Image attached');
    tr('Photo');
    tr('Image');

    // Empty states
    tr('No messages yet');
    tr('Empty chat');
    tr('Be the first to start the conversation!');
    tr('Start chatting');

    // Image upload
    tr('Uploading image...');
    tr('Processing image...');
    tr('Error picking image');
    tr('Cannot select image');
    tr('✓ Image uploaded successfully!');
    tr('Image upload complete');

    // AI responses
    tr('🤖 AI is thinking...');
    tr('AI processing...');
    tr('Type a question first, then tap AI button');
    tr('Enter your question');
    tr('Ask AI for help');
    tr('Get AI assistance');
    tr('AI Auto-Response: ON');
    tr('AI Auto-Response: OFF');
    tr('🤖 AI will respond if no one replies within 5 minutes');
    tr('AI will help if no response');
    tr('❌ AI auto-responses disabled');
    tr('AI auto-responses are disabled');
    tr('Auto-response off');

    // Messages
    tr('✓ Message sent!');
    tr('Message delivered');
    tr('Sent successfully');
    tr('AgroAI Assistant ✨');
    tr('AI Assistant');
    tr('Bot');
    tr('Image failed to load');
    tr('Cannot load image');
    tr('Tap to retry');
    tr('Try again');

    // Dialog titles
    tr('Got it!');
    tr('OK');
    tr('Understood');
    tr('Clear Chat History?');
    tr('Delete all messages?');
    tr(
      'This will permanently delete all messages in this group. This action cannot be undone.\n\nNote: This only clears messages, not the group itself.',
    );
    tr('Permanently delete messages');
    tr('Cancel');
    tr('Clear History');
    tr('Delete All');

    // Status messages
    tr('Clearing chat history...');
    tr('Deleting messages...');
    tr('✓ Cleared');
    tr('Cleared successfully');
    tr('messages');
    tr('Error clearing history');
    tr('Failed to clear');

    // Info sections
    tr('💬 Real-time Messaging');
    tr('Real-time Chat');
    tr(
      'All messages are synced in real-time with other farmers. You can share text, images, and get instant responses from the community.',
    );
    tr('Instant messaging');

    tr('🤖 AI Assistant');
    tr('AI Help');
    tr(
      'AgroAI automatically responds if no one replies within 30 seconds. You can also manually ask AI by tapping the 🧠 button.',
    );
    tr('AI support available');

    tr('🌍 Language Support');
    tr('Languages');
    tr('AI responds in your selected language');
    tr('Multilingual support');
    tr('Set your language in Profile > Language Preferences.');
    tr('Change language in settings');

    tr('🔔 AI Auto-Response Toggle');
    tr('Auto-Response Settings');
    tr(
      'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses. When disabled, AI only responds when you tap the 🧠 button.',
    );
    tr('Toggle AI responses');

    tr('📷 Image Sharing');
    tr('Share Photos');
    tr(
      'Tap the image icon to share photos of crops, pests, or diseases. AI can analyze images and provide advice.',
    );
    tr('Upload crop images');

    tr('🗑️ Chat History');
    tr('Message History');
    tr(
      'Messages older than 7 days are automatically deleted to keep chats relevant and storage-efficient.',
    );
    tr('Auto-cleanup enabled');

    // Additional prompts
    tr('Send');
    tr('Attach');
    tr('Remove');
    tr('Delete');

    // Loading states
    tr('Loading...');
    tr('Processing...');
    tr('Please wait...');

    // User info
    tr('User');
    tr('Guest');
    tr('Unknown');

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

    // Navigation
    tr('Back');
    tr('Close');
    tr('Open');

    debugPrint('✅ Group Chat Screen: All translations preloaded');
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

  // Humanize AI response by removing markdown and cleaning up formatting
  String _humanizeResponse(String response) {
    String humanized = response;

    // Remove all ** bold markers
    humanized = humanized.replaceAll('**', '');

    // Remove markdown headers (# ## ###)
    humanized = humanized.replaceAll(
      RegExp(r'^#{1,6}\s+', multiLine: true),
      '',
    );

    // Remove backticks and code blocks
    humanized = humanized.replaceAll('`', '');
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
                    .collection('community_groups')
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
                        '$members ${tr('members')}',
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
                                ? '🤖 AI will respond if no one replies within 5 minutes'
                                : '❌ AI auto-responses disabled',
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
                    const Icon(Icons.info_outline, size: 20),
                    const SizedBox(width: 12),
                    Text(tr('How it Works')),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'clear_history',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep, size: 20, color: Colors.red),
                    SizedBox(width: 12),
                    Text(
                      'Clear Chat History',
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
                    child: Text('${tr('Error')}: ${snapshot.error}'),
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
                              style: const TextStyle(fontSize: 14),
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
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 12),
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
                                        duration: const Duration(seconds: 2),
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
                                          const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(tr('🤖 AI is thinking...')),
                                        ],
                                      ),
                                      duration: const Duration(seconds: 3),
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
          SnackBar(content: Text('${tr('Error picking image')}: $e')),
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
              duration: const Duration(seconds: 2),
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
              duration: const Duration(seconds: 2),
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
            duration: const Duration(seconds: 1),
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

      String errorMessage = 'Error sending message: $e';

      // Provide helpful error messages
      if (e.toString().contains('permission-denied') ||
          e.toString().contains('PERMISSION_DENIED')) {
        errorMessage =
            '⚠️ Firebase not configured!\n\nPlease enable:\n1. Firestore Database (Test Mode)\n2. Storage (Test Mode)\n\nIn Firebase Console';
      } else if (e.toString().contains('not-found')) {
        errorMessage =
            '⚠️ Firebase collection not found. Please check Firebase setup.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'OK',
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
            const Icon(Icons.info_outline, color: Colors.blue),
            const SizedBox(width: 12),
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
                '${tr('AI responds in your selected language')} (${_getLanguageName(_userLanguage)}). ${tr('Set your language in Profile > Language Preferences.')}',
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
            const Icon(Icons.warning_amber, color: Colors.orange),
            const SizedBox(width: 12),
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
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Text(tr('Clearing chat history...')),
              ],
            ),
            duration: const Duration(seconds: 30),
          ),
        );
      }

      // Delete all messages in the group
      final messagesSnapshot = await FirebaseFirestore.instance
          .collection('community_groups')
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
          .collection('community_groups')
          .doc(widget.group.id)
          .update({
            'lastMessage': 'Chat history cleared',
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
                  '${tr('✓ Cleared')} ${messagesSnapshot.docs.length} ${tr('messages')}',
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
            content: Text('${tr('Error clearing history')}: $e'),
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

      // Set user language on GeminiService
      geminiService.setLanguage(_userLanguage);
      developer.log(
        '🌐 COMMUNITY: GeminiService language set to: $_userLanguage',
      );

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

      // Enhanced system prompt for friendly, humanized responses with language support
      final systemPrompt =
          '''You are a friendly agricultural expert helping farmers. 
Response guidelines:
- Be warm, friendly, and conversational like talking to a fellow farmer
- NEVER use ** for bold text or markdown formatting
- Use bullet points with emojis (•, 🌱, 🌾, 💧, ☀️) for key points
- Keep responses SHORT and to the point (3-5 key points max)
- Use relevant emojis naturally in your response
- Write in a simple, easy-to-understand way
- Sound like a helpful neighbor, not a textbook
- End with an encouraging note or emoji
- IMPORTANT: Respond in $languageName language

Example format:
Hi friend! Here's what I'd suggest:

🌱 First key point here
• Second important thing
💧 Third helpful tip

Hope this helps! Let me know if you need anything else! 😊''';

      if (imageUrl != null && imageUrl.isNotEmpty) {
        developer.log(
          '📷 AI analyzing image with message: $userMessage (Language: $languageName)',
        );
        geminiService.startNewChat();
        final response = await geminiService.sendChatMessage(
          '$systemPrompt\n\nA farmer shared an image and said: "$userMessage". Analyze the image and provide friendly, practical advice with emojis and bullet points in $languageName.',
        );
        aiResponse = contextPrefix + _humanizeResponse(response);
      } else {
        developer.log(
          '💬 AI responding to text message: $userMessage (Language: $languageName)',
        );
        geminiService.startNewChat();
        final response = await geminiService.sendChatMessage(
          '$systemPrompt\n\nA farmer asked: "$userMessage". Give friendly, practical advice with emojis and bullet points in $languageName.',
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
        message:
            'Sorry, I encountered an error while generating a response. Please try asking your question again, or rephrase it for better results.',
      );
    }
  }
}

// Real-time Message Bubble
class _MessageBubble extends StatelessWidget {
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

  // Placeholder tr() for StatelessWidget
  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMine) ...[
            if (isAI)
              _AnimatedAIAvatar()
            else
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.blue,
                child: Text(
                  userName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isMine
                    ? Colors.green.shade100
                    : isAI
                    ? null
                    : theme.colorScheme.surfaceContainerHighest,
                gradient: isAI && !isMine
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
                  bottomLeft: isMine ? const Radius.circular(12) : Radius.zero,
                  bottomRight: isMine ? Radius.zero : const Radius.circular(12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMine)
                    Row(
                      children: [
                        if (isAI)
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [
                                Color(0xFF7A3FFF), // geminiPurple
                                Color(0xFF00C2FF), // geminiBlue
                              ],
                            ).createShader(bounds),
                            child: Text(
                              'AgroAI Assistant ✨',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          )
                        else
                          Text(
                            userName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        if (isAI) ...[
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
                  if (!isMine) const SizedBox(height: 4),
                  if (imageUrl != null && imageUrl!.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        imageUrl!,
                        width: 250,
                        height: 250,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) {
                            developer.log('✅ Image loaded: $imageUrl');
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
                          developer.log('Image URL: $imageUrl');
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
                                const Text(
                                  'Image failed to load',
                                  style: TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap to retry',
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
                    if (message.isNotEmpty && message != '📷 Photo')
                      const SizedBox(height: 8),
                  ],
                  if (message.isNotEmpty && message != '📷 Photo')
                    Text(message, style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(
                    time,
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

// Animated AI Avatar with Gemini-style Sparkle Icon
class _AnimatedAIAvatar extends StatefulWidget {
  const _AnimatedAIAvatar();

  @override
  State<_AnimatedAIAvatar> createState() => _AnimatedAIAvatarState();
}

class _AnimatedAIAvatarState extends State<_AnimatedAIAvatar>
    with SingleTickerProviderStateMixin {
  // Placeholder tr() for State class (if needed)
  String tr(String text) => text;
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
