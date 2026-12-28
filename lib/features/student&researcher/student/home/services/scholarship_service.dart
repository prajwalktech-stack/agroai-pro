import '../../../../../../config/api_keys.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ScholarshipService {
  final Logger _logger = Logger();
  GenerativeModel? _model;
  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  bool _languageLoaded = false;

  ScholarshipService() {
    final apiKey = ApiKeys.gemini;
    if (apiKey.isEmpty) {
      _logger.w(
        'GEMINI_API_KEY is not configured. ScholarshipService will use fallback data.',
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
    return '\n\nIMPORTANT: Respond in $_userLanguageName language only. Provide all scholarship details, eligibility, and benefits in $_userLanguageName. Keep JSON keys in English.\n';
  }

  /// Generate personalized scholarship opportunities based on user's field of study
  Future<List<Scholarship>> generateScholarships(String fieldOfStudy) async {
    try {
      await _loadUserLanguage();
      if (_model == null) {
        return _getFallbackScholarships(fieldOfStudy);
      }
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are an educational scholarship advisor AI. Generate a list of 15 REAL and CURRENT scholarship opportunities for a student studying "$fieldOfStudy" in India.$languageInstruction

IMPORTANT INSTRUCTIONS:
1. Generate REALISTIC scholarships from REAL organizations:
   - Government schemes (Central & State): INSPIRE, National Merit Scholarship, PM Scholarship, State govt schemes
   - Educational institutions: ICAR, Agricultural Universities, IITs, Central Universities
   - Private foundations: Tata Trusts, Reliance Foundation, JSW Foundation, Azim Premji Foundation
   - International organizations: Commonwealth, Fulbright, DAAD, Chevening
   - Corporate CSR programs: Companies with agricultural focus
   - NGOs and trusts working in education/agriculture

2. Include diverse types:
   - Merit-based scholarships
   - Need-based scholarships
   - Research scholarships
   - Fee waivers
   - Monthly stipends
   - One-time grants

3. Each scholarship should be relevant to "$fieldOfStudy"
4. Include scholarships for different academic levels (UG, PG, PhD)
5. Mix of amounts: ₹10,000 to ₹5,00,000 annually
6. Include both Indian and international opportunities
7. Provide realistic eligibility criteria

Return ONLY a valid JSON array with this EXACT structure:
[
  {
    "name": "Scholarship name",
    "provider": "Organization/Government body name",
    "type": "Government/Private/International",
    "amount": "Amount in ₹ (e.g., ₹50,000/year or Full tuition waiver)",
    "eligibility": ["Eligibility criterion 1", "Eligibility criterion 2", "Eligibility criterion 3"],
    "description": "Brief 2-3 sentence description of the scholarship and its purpose",
    "benefits": ["Benefit 1", "Benefit 2", "Benefit 3"],
    "applicationDeadline": "Deadline date (e.g., 31 Jan 2026 or Rolling basis)",
    "applicationProcess": "Brief description of how to apply",
    "websiteUrl": "Official website URL or application portal",
    "eligibleLevels": ["UG/PG/PhD"],
    "requiredDocuments": ["Document 1", "Document 2", "Document 3"],
    "selectionCriteria": "Brief description of selection process",
    "numberOfScholarships": "Number of scholarships available (e.g., 100 or Varies)",
    "renewable": "Yes/No - whether scholarship is renewable"
  }
]

Generate exactly 15 diverse, realistic scholarship opportunities. Ensure JSON is valid and parseable.
''';

      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      final text = response.text ?? '';

      _logger.i(
        'Gemini response for scholarships: ${text.substring(0, text.length > 500 ? 500 : text.length)}...',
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
      final List<Scholarship> scholarships = [];

      for (var item in jsonList) {
        try {
          scholarships.add(Scholarship.fromJson(item));
        } catch (e) {
          _logger.w('Failed to parse scholarship item: $e');
        }
      }

      _logger.i('Successfully parsed ${scholarships.length} scholarships');
      return scholarships;
    } catch (e) {
      _logger.e('Error generating scholarships: $e');
      // Return fallback scholarships
      return _getFallbackScholarships(fieldOfStudy);
    }
  }

  /// Fallback scholarships if AI generation fails
  List<Scholarship> _getFallbackScholarships(String fieldOfStudy) {
    return [
      Scholarship(
        name: 'INSPIRE Scholarship',
        provider: 'Department of Science & Technology, Govt. of India',
        type: 'Government',
        amount: '₹80,000/year',
        eligibility: [
          'Top 1% in Class 12 board exam',
          'Pursuing B.Sc/B.Tech in natural sciences',
          'Age under 17 years',
        ],
        description:
            'Innovation in Science Pursuit for Inspired Research (INSPIRE) scholarship for students pursuing basic and natural sciences. Aims to attract talent to science studies.',
        benefits: [
          '₹80,000 annual scholarship',
          'Summer research internship opportunities',
          'Mentorship from scientists',
        ],
        applicationDeadline: '31 December 2025',
        applicationProcess:
            'Apply online through INSPIRE portal with board exam certificates and institute admission proof',
        websiteUrl: 'https://online-inspire.gov.in/',
        eligibleLevels: ['UG'],
        requiredDocuments: [
          'Class 12 marksheet',
          'Admission proof',
          'Aadhar card',
          'Bank details',
        ],
        selectionCriteria:
            'Merit-based selection on Class 12 marks and top 1% criterion',
        numberOfScholarships: '10,000',
        renewable: 'Yes',
      ),
      Scholarship(
        name: 'ICAR-JRF Scholarship',
        provider: 'Indian Council of Agricultural Research',
        type: 'Government',
        amount: '₹31,000/month + HRA',
        eligibility: [
          'Master\'s degree in Agriculture/related field',
          'Qualified ICAR-NET exam',
          'Admission to recognized agricultural university',
        ],
        description:
            'Junior Research Fellowship for Ph.D. students in agricultural sciences. Supports advanced research in agriculture, horticulture, and allied sciences.',
        benefits: [
          '₹31,000 monthly stipend',
          'Annual contingency grant ₹20,000',
          'HRA as per location',
        ],
        applicationDeadline: 'Rolling basis',
        applicationProcess:
            'Apply after qualifying ICAR-NET and securing Ph.D. admission',
        websiteUrl: 'https://icar.org.in/',
        eligibleLevels: ['PhD'],
        requiredDocuments: [
          'ICAR-NET scorecard',
          'M.Sc. degree certificate',
          'Research proposal',
          'Supervisor consent',
        ],
        selectionCriteria: 'ICAR-NET rank and research proposal quality',
        numberOfScholarships: '500+',
        renewable: 'Yes',
      ),
      Scholarship(
        name: 'PM Scholarship Scheme',
        provider: 'Ministry of Defence, Govt. of India',
        type: 'Government',
        amount: '₹30,000/year',
        eligibility: [
          'Children of ex-servicemen/veterans',
          'Minimum 60% in Class 12',
          'Family income below ₹6 lakh/year',
        ],
        description:
            'Prime Minister\'s Scholarship Scheme for wards of armed forces personnel. Supports technical and professional education.',
        benefits: [
          '₹30,000 annual scholarship',
          'Priority in government schemes',
          'Educational support',
        ],
        applicationDeadline: '15 October 2025',
        applicationProcess: 'Apply online through Kendriya Sainik Board portal',
        websiteUrl: 'https://ksb.gov.in/',
        eligibleLevels: ['UG'],
        requiredDocuments: [
          'Service certificate of parent',
          'Class 12 marksheet',
          'Income certificate',
          'Admission proof',
        ],
        selectionCriteria: 'Merit and family background verification',
        numberOfScholarships: '5,500',
        renewable: 'Yes',
      ),
      Scholarship(
        name: 'Tata Trusts Scholarship',
        provider: 'Tata Trusts',
        type: 'Private',
        amount: '₹50,000 - ₹2,00,000',
        eligibility: [
          'Admission to recognized institution',
          'Family income below ₹4 lakh/year',
          'Minimum 60% in previous exam',
        ],
        description:
            'Tata Trusts offers multiple scholarship programs for undergraduate and postgraduate students in various fields including agriculture.',
        benefits: ['Tuition fee support', 'Living expenses', 'Study materials'],
        applicationDeadline: '30 November 2025',
        applicationProcess:
            'Apply through Tata Trusts online portal with financial documents',
        websiteUrl:
            'https://www.tatatrusts.org/our-work/individual-grants-programme/education',
        eligibleLevels: ['UG', 'PG'],
        requiredDocuments: [
          'Income certificate',
          'Academic transcripts',
          'Admission letter',
          'Personal statement',
        ],
        selectionCriteria: 'Need-cum-merit basis',
        numberOfScholarships: 'Varies',
        renewable: 'Yes',
      ),
      Scholarship(
        name: 'Commonwealth Scholarship',
        provider: 'Commonwealth Scholarship Commission',
        type: 'International',
        amount: 'Full tuition + Living allowance',
        eligibility: [
          'Indian citizen',
          'Master\'s degree with first class',
          'Work experience preferred',
        ],
        description:
            'Commonwealth Scholarship for Master\'s and Ph.D. programs in the UK. Covers full tuition, travel, and living expenses for students from developing countries.',
        benefits: [
          'Full tuition coverage',
          'Monthly stipend £1,347',
          'Airfare to/from UK',
          'Thesis grant',
        ],
        applicationDeadline: '15 December 2025',
        applicationProcess:
            'Apply online through CSC portal with research proposal and references',
        websiteUrl: 'https://cscuk.fcdo.gov.uk/scholarships/',
        eligibleLevels: ['PG', 'PhD'],
        requiredDocuments: [
          'Academic transcripts',
          'Research proposal',
          'Reference letters',
          'English proficiency test',
        ],
        selectionCriteria:
            'Academic excellence and development impact potential',
        numberOfScholarships: '300+ for India',
        renewable: 'No',
      ),
    ];
  }
}

/// Scholarship data model
class Scholarship {
  final String name;
  final String provider;
  final String type;
  final String amount;
  final List<String> eligibility;
  final String description;
  final List<String> benefits;
  final String applicationDeadline;
  final String applicationProcess;
  final String websiteUrl;
  final List<String> eligibleLevels;
  final List<String> requiredDocuments;
  final String selectionCriteria;
  final String numberOfScholarships;
  final String renewable;

  Scholarship({
    required this.name,
    required this.provider,
    required this.type,
    required this.amount,
    required this.eligibility,
    required this.description,
    required this.benefits,
    required this.applicationDeadline,
    required this.applicationProcess,
    required this.websiteUrl,
    required this.eligibleLevels,
    required this.requiredDocuments,
    required this.selectionCriteria,
    required this.numberOfScholarships,
    required this.renewable,
  });

  factory Scholarship.fromJson(Map<String, dynamic> json) {
    return Scholarship(
      name: json['name']?.toString() ?? 'Scholarship',
      provider: json['provider']?.toString() ?? 'Provider',
      type: json['type']?.toString() ?? 'General',
      amount: json['amount']?.toString() ?? 'Amount varies',
      eligibility:
          (json['eligibility'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['Open to eligible students'],
      description:
          json['description']?.toString() ?? 'No description available',
      benefits:
          (json['benefits'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['Financial support'],
      applicationDeadline:
          json['applicationDeadline']?.toString() ?? 'Check website',
      applicationProcess:
          json['applicationProcess']?.toString() ??
          'Apply through official website',
      websiteUrl: json['websiteUrl']?.toString() ?? 'https://www.gov.in',
      eligibleLevels:
          (json['eligibleLevels'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['All levels'],
      requiredDocuments:
          (json['requiredDocuments'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['Standard documents required'],
      selectionCriteria: json['selectionCriteria']?.toString() ?? 'Merit-based',
      numberOfScholarships:
          json['numberOfScholarships']?.toString() ?? 'Limited',
      renewable: json['renewable']?.toString() ?? 'No',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'provider': provider,
      'type': type,
      'amount': amount,
      'eligibility': eligibility,
      'description': description,
      'benefits': benefits,
      'applicationDeadline': applicationDeadline,
      'applicationProcess': applicationProcess,
      'websiteUrl': websiteUrl,
      'eligibleLevels': eligibleLevels,
      'requiredDocuments': requiredDocuments,
      'selectionCriteria': selectionCriteria,
      'numberOfScholarships': numberOfScholarships,
      'renewable': renewable,
    };
  }
}
