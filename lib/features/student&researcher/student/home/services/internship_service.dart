import '../../../../../../config/api_keys.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class InternshipService {
  final Logger _logger = Logger();
  GenerativeModel? _model;
  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  bool _languageLoaded = false;

  InternshipService() {
    final apiKey = ApiKeys.gemini;
    if (apiKey.isEmpty) {
      _logger.w(
        'GEMINI_API_KEY is not configured. InternshipService will use fallback data.',
      );
      return;
    }
    _model = GenerativeModel(
      model: 'gemini-3-flash-preview', // NEW: Gemini 3 (Nov 18, 2025)
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.8,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 4096,
      ),
    );
  }

  /// Load user's selected language
  Future<void> _loadUserLanguage() async {
    if (_languageLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi',
        'kn': 'Kannada',
        'te': 'Telugu',
        'ta': 'Tamil',
      };
      _userLanguageName = languageNames[_userLanguage] ?? 'English';
      _languageLoaded = true;
    } catch (e) {
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }
  }

  /// Get language instruction for AI prompts
  String _getLanguageInstruction() {
    if (_userLanguage == 'en') return '';
    return '\n\nIMPORTANT: Respond in $_userLanguageName language only. Provide all internship details, descriptions, and requirements in $_userLanguageName. Keep JSON keys in English.\n';
  }

  /// Generate personalized internship opportunities based on user's field of study
  Future<List<Internship>> generateInternships(String fieldOfStudy) async {
    try {
      await _loadUserLanguage();
      if (_model == null) {
        return _getFallbackInternships(fieldOfStudy);
      }
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are an agricultural career advisor AI. Generate a list of 12 REAL and CURRENT internship opportunities for a student studying "$fieldOfStudy".$languageInstruction

IMPORTANT INSTRUCTIONS:
1. Generate REALISTIC internships from REAL organizations (Government bodies, NGOs, Research institutions, Private companies, Startups)
2. Include a mix of:
   - Government programs (ICAR, Agricultural Universities, State Agriculture Departments)
   - Research institutions (ICRISAT, IRRI, CIMMYT, etc.)
   - NGOs and foundations working in agriculture
   - Private agricultural companies (Agtech startups, seed companies, etc.)
   - International organizations (FAO, CGIAR, etc.)
3. Each internship should be relevant to "$fieldOfStudy"
4. Include diverse locations across India and some international opportunities
5. Vary stipends realistically (₹5,000 - ₹30,000 for Indian internships, competitive for international)
6. Mix of durations: 2-6 months
7. Include both remote and on-site opportunities

Return ONLY a valid JSON array with this EXACT structure:
[
  {
    "title": "Internship position title",
    "organization": "Organization name",
    "location": "City, State/Country",
    "duration": "Duration in months (e.g., 3 months)",
    "stipend": "Stipend amount (e.g., ₹15,000/month or Unpaid)",
    "type": "Remote/On-site/Hybrid",
    "description": "Brief 2-3 sentence description of the internship role and responsibilities",
    "requirements": ["Requirement 1", "Requirement 2", "Requirement 3"],
    "skills": ["Skill 1", "Skill 2", "Skill 3", "Skill 4"],
    "applicationDeadline": "Application deadline (e.g., 15 Dec 2025)",
    "contactEmail": "contact@organization.com or apply@organization.com",
    "benefits": ["Benefit 1", "Benefit 2", "Benefit 3"],
    "category": "Research/Field Work/Data Analysis/Extension/Policy/Technology"
  }
]

Generate exactly 12 diverse, realistic internship opportunities. Ensure JSON is valid and parseable.
''';

      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      final text = response.text ?? '';

      _logger.i(
        'Gemini response for internships: ${text.substring(0, text.length > 500 ? 500 : text.length)}...',
      );

      // Extract JSON from response
      String jsonString = text.trim();

      // Remove markdown code blocks if present
      if (jsonString.startsWith('```json')) {
        jsonString = jsonString.substring(7);
      } else if (jsonString.startsWith('```')) {
        jsonString = jsonString.substring(3);
      }
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
      jsonString = jsonString.trim();

      // Parse JSON
      final List<dynamic> jsonList = json.decode(jsonString);
      final List<Internship> internships = [];

      for (var item in jsonList) {
        try {
          internships.add(Internship.fromJson(item));
        } catch (e) {
          _logger.w('Failed to parse internship item: $e');
        }
      }

      _logger.i('Successfully parsed ${internships.length} internships');
      return internships;
    } catch (e) {
      _logger.e('Error generating internships: $e');
      // Return fallback internships
      return _getFallbackInternships(fieldOfStudy);
    }
  }

  /// Fallback internships if AI generation fails
  List<Internship> _getFallbackInternships(String fieldOfStudy) {
    return [
      Internship(
        title: 'Research Intern - Crop Science',
        organization: 'ICAR - Indian Agricultural Research Institute',
        location: 'New Delhi, India',
        duration: '3 months',
        stipend: '₹12,000/month',
        type: 'On-site',
        description:
            'Assist in ongoing research projects related to crop improvement and sustainable agriculture practices. Work with senior scientists on field trials and data collection.',
        requirements: [
          'Currently pursuing B.Sc/M.Sc in Agriculture',
          'Basic knowledge of crop science',
          'Good communication skills',
        ],
        skills: ['Research methodology', 'Data collection', 'Field work'],
        applicationDeadline: '30 Dec 2025',
        contactEmail: 'internships@icar.gov.in',
        benefits: [
          'Certificate of completion',
          'Hands-on research experience',
          'Networking opportunities',
        ],
        category: 'Research',
      ),
      Internship(
        title: 'Agricultural Extension Intern',
        organization: 'Ministry of Agriculture & Farmers Welfare',
        location: 'Multiple locations, India',
        duration: '4 months',
        stipend: '₹15,000/month',
        type: 'On-site',
        description:
            'Support farmer outreach programs and agricultural extension activities. Conduct training sessions and help farmers adopt modern agricultural practices.',
        requirements: [
          'Degree in Agriculture/Horticulture',
          'Good communication in local language',
          'Willingness to work in rural areas',
        ],
        skills: [
          'Communication',
          'Training & development',
          'Agricultural practices',
        ],
        applicationDeadline: '20 Dec 2025',
        contactEmail: 'extension@agricoop.nic.in',
        benefits: [
          'Government certificate',
          'Travel allowance',
          'Field experience',
        ],
        category: 'Extension',
      ),
      Internship(
        title: 'Agtech Data Analyst Intern',
        organization: 'DeHaat',
        location: 'Gurugram, India',
        duration: '6 months',
        stipend: '₹25,000/month',
        type: 'Hybrid',
        description:
            'Analyze agricultural data to derive insights for improving farmer services. Work with machine learning models and data visualization tools.',
        requirements: [
          'Background in Agriculture/Data Science',
          'Python/R programming',
          'Data analysis skills',
        ],
        skills: ['Python', 'Data analysis', 'Machine learning', 'SQL'],
        applicationDeadline: '10 Jan 2026',
        contactEmail: 'careers@dehaat.in',
        benefits: [
          'Competitive stipend',
          'Pre-placement offer potential',
          'Startup experience',
        ],
        category: 'Technology',
      ),
      Internship(
        title: 'Sustainable Agriculture Intern',
        organization: 'ICRISAT',
        location: 'Hyderabad, India',
        duration: '5 months',
        stipend: '₹18,000/month',
        type: 'On-site',
        description:
            'Support research on sustainable agriculture practices in semi-arid tropics. Participate in field experiments and laboratory analysis.',
        requirements: [
          'M.Sc in Agriculture/Environmental Science',
          'Interest in sustainability',
          'Research experience preferred',
        ],
        skills: ['Research methods', 'Laboratory skills', 'Report writing'],
        applicationDeadline: '15 Jan 2026',
        contactEmail: 'internships@cgiar.org',
        benefits: [
          'International exposure',
          'Certificate',
          'Publication opportunities',
        ],
        category: 'Research',
      ),
    ];
  }
}

/// Internship data model
class Internship {
  final String title;
  final String organization;
  final String location;
  final String duration;
  final String stipend;
  final String type;
  final String description;
  final List<String> requirements;
  final List<String> skills;
  final String applicationDeadline;
  final String contactEmail;
  final List<String> benefits;
  final String category;

  Internship({
    required this.title,
    required this.organization,
    required this.location,
    required this.duration,
    required this.stipend,
    required this.type,
    required this.description,
    required this.requirements,
    required this.skills,
    required this.applicationDeadline,
    required this.contactEmail,
    required this.benefits,
    required this.category,
  });

  factory Internship.fromJson(Map<String, dynamic> json) {
    return Internship(
      title: json['title']?.toString() ?? 'Internship Opportunity',
      organization: json['organization']?.toString() ?? 'Organization',
      location: json['location']?.toString() ?? 'Location TBD',
      duration: json['duration']?.toString() ?? '3 months',
      stipend: json['stipend']?.toString() ?? 'Unpaid',
      type: json['type']?.toString() ?? 'On-site',
      description:
          json['description']?.toString() ?? 'No description available',
      requirements:
          (json['requirements'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['No specific requirements'],
      skills:
          (json['skills'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['General skills'],
      applicationDeadline: json['applicationDeadline']?.toString() ?? 'Open',
      contactEmail:
          json['contactEmail']?.toString() ?? 'contact@organization.com',
      benefits:
          (json['benefits'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['Certificate of completion'],
      category: json['category']?.toString() ?? 'General',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'organization': organization,
      'location': location,
      'duration': duration,
      'stipend': stipend,
      'type': type,
      'description': description,
      'requirements': requirements,
      'skills': skills,
      'applicationDeadline': applicationDeadline,
      'contactEmail': contactEmail,
      'benefits': benefits,
      'category': category,
    };
  }
}
