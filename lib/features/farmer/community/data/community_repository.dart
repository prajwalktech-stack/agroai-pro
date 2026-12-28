import 'package:shared_preferences/shared_preferences.dart';

class CommunityPost {
  final String id;
  final String author;
  final String country;
  final DateTime time;
  final String title;
  final String body;
  final String category; // e.g., Banana, Capsicum & Chilli, Almond
  final int likes;
  final int comments;

  CommunityPost({
    required this.id,
    required this.author,
    required this.country,
    required this.time,
    required this.title,
    required this.body,
    required this.category,
    required this.likes,
    required this.comments,
  });
}

class CommunityRepository {
  // In-memory demo data; replace with API calls when backend is ready.
  static final List<CommunityPost> _posts = [
    CommunityPost(
      id: 'p1',
      author: 'Shivanand',
      country: 'India',
      time: DateTime.now().subtract(const Duration(days: 2)),
      title: 'Help identifying problem with my Banana',
      body:
          'AgroAi Pro detected a possible problem with my Banana. I was given a few possibilities: #Nitrogen Deficiency. Can you help me identify the issue?',
      category: 'Banana',
      likes: 3,
      comments: 0,
    ),
    CommunityPost(
      id: 'p2',
      author: 'Tiku Bariha',
      country: 'India',
      time: DateTime.now().subtract(const Duration(hours: 3)),
      title: 'Help identifying problem with my Capsicum & Chilli',
      body:
          'AgroAi Pro detected possible issues: #Cucumber #Broad Mite #Chilli Thrips. Can you help?',
      category: 'Capsicum & Chilli',
      likes: 0,
      comments: 0,
    ),
    CommunityPost(
      id: 'p3',
      author: 'Ankita',
      country: 'India',
      time: DateTime.now().subtract(const Duration(hours: 9)),
      title: 'Almond leaves showing tip burn',
      body:
          'Leaves turning brown at tips. Is this nutrient or irrigation issue?',
      category: 'Almond',
      likes: 7,
      comments: 2,
    ),
  ];

  Future<List<CommunityPost>> fetchFeed() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return List<CommunityPost>.from(_posts);
  }

  Future<void> addPost(CommunityPost post) async {
    _posts.insert(0, post);
  }
}

class CommunityPrefs {
  static const _kSearchKey = 'community.search';
  static const _kCatsKey = 'community.selectedCategories';

  Future<(String? search, Set<String> selected)> load() async {
    final p = await SharedPreferences.getInstance();
    final search = p.getString(_kSearchKey);
    final list = p.getStringList(_kCatsKey) ?? const [];
    return (search, list.toSet());
  }

  Future<void> save({String? search, Set<String>? selected}) async {
    final p = await SharedPreferences.getInstance();
    if (search != null) await p.setString(_kSearchKey, search);
    if (selected != null) await p.setStringList(_kCatsKey, selected.toList());
  }
}
