import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../../../../../config/api_keys.dart';

class ExpertQAService {
  final _logger = Logger();
  GenerativeModel? _model;
  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  bool _languageLoaded = false;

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
    return '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Provide all content including study materials, questions, answers, and explanations in $_userLanguageName. Keep only JSON structure keys in English.\n';
  }

  bool _initModel() {
    if (_model != null) return true;

    final apiKey = ApiKeys.gemini;
    if (apiKey.isEmpty) {
      _logger.w(
        'GEMINI_API_KEY is not configured. ExpertQAService will use fallback content.',
      );
      return false;
    }

    _model = GenerativeModel(
      model: 'gemini-3-flash-preview', // NEW: Gemini 3 (Nov 18, 2025)
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 4096,
      ),
    );
    return true;
  }

  /// Generate study materials based on user's field of study
  Future<StudyMaterials> generateStudyMaterials(String fieldOfStudy) async {
    await _loadUserLanguage();
    if (!_initModel()) {
      return _createDefaultMaterials(fieldOfStudy);
    }

    final languageInstruction = _getLanguageInstruction();
    final prompt =
        '''
You are an agricultural education expert. Generate comprehensive study materials for a student in the field of "$fieldOfStudy".$languageInstruction

Provide the response in the following JSON format:
{
  "topics": [
    {
      "title": "Topic name",
      "description": "Brief description",
      "keyPoints": ["Point 1", "Point 2", "Point 3"],
      "difficulty": "Beginner|Intermediate|Advanced"
    }
  ],
  "recommendedReadings": [
    {
      "title": "Book/Article title",
      "author": "Author name",
      "type": "Book|Research Paper|Article",
      "description": "Brief description"
    }
  ],
  "practicalApplications": [
    "Application 1",
    "Application 2",
    "Application 3"
  ],
  "careerPaths": [
    {
      "title": "Career path name",
      "description": "Description",
      "requiredSkills": ["Skill 1", "Skill 2"]
    }
  ]
}

Generate comprehensive, accurate, and relevant content. Include 5-7 topics, 5-8 readings, 4-6 applications, and 3-5 career paths.
''';

    try {
      final response = await _model!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Try to parse JSON
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final data = json.decode(jsonStr);
        return StudyMaterials.fromJson(data);
      }

      // Fallback
      return _createDefaultMaterials(fieldOfStudy);
    } catch (e) {
      _logger.e('Error generating study materials: $e');
      return _createDefaultMaterials(fieldOfStudy);
    }
  }

  /// Generate question paper
  Future<QuestionPaper> generateQuestionPaper(
    String fieldOfStudy,
    String difficulty,
  ) async {
    if (!_initModel()) {
      return _createDefaultQuestionPaper(fieldOfStudy, difficulty);
    }

    final prompt =
        '''
You are an agricultural education expert. Generate a comprehensive question paper for a student in "$fieldOfStudy" with "$difficulty" difficulty level.

Create exactly 15 multiple-choice questions. Provide the response in the following JSON format:
{
  "title": "Question Paper Title",
  "subject": "$fieldOfStudy",
  "difficulty": "$difficulty",
  "duration": 30,
  "totalMarks": 100,
  "questions": [
    {
      "question": "Question text",
      "options": ["Option A", "Option B", "Option C", "Option D"],
      "correctAnswer": 0,
      "explanation": "Why this is correct",
      "marks": 5,
      "topic": "Topic name"
    }
  ]
}

Generate 15 high-quality, relevant questions covering different topics in $fieldOfStudy.
Make questions practical, scenario-based, and test real understanding.
Ensure correctAnswer is the index (0-3) of the correct option.
''';

    try {
      final response = await _model!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Try to parse JSON
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final data = json.decode(jsonStr);
        return QuestionPaper.fromJson(data);
      }

      // Fallback
      return _createDefaultQuestionPaper(fieldOfStudy, difficulty);
    } catch (e) {
      _logger.e('Error generating question paper: $e');
      return _createDefaultQuestionPaper(fieldOfStudy, difficulty);
    }
  }

  /// Generate motivational feedback based on performance
  Future<MotivationalFeedback> generateMotivation(
    int score,
    int totalQuestions,
    String fieldOfStudy,
  ) async {
    if (!_initModel()) {
      final percentage = (score / totalQuestions * 100).toInt();
      final passed = percentage >= 60;
      return _createDefaultMotivation(percentage, passed);
    }

    final percentage = (score / totalQuestions * 100).toInt();
    final passed = percentage >= 60;

    final prompt =
        '''
You are a supportive and motivating agricultural education mentor. A student just completed a quiz in "$fieldOfStudy".

Performance: $score out of $totalQuestions correct ($percentage%)
Result: ${passed ? 'Passed' : 'Needs improvement'}

Generate a motivational message in the following JSON format:
{
  "title": "Motivational title",
  "message": "Personalized encouraging message (3-4 sentences)",
  "tips": [
    "Practical tip 1",
    "Practical tip 2",
    "Practical tip 3"
  ],
  "nextSteps": [
    "Suggested action 1",
    "Suggested action 2"
  ],
  "encouragement": "Final encouraging statement"
}

Be positive, specific, and encouraging regardless of the score. If they did well, celebrate their achievement and encourage them to continue. If they need improvement, be supportive and provide constructive guidance without being discouraging.
''';

    try {
      final response = await _model!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Try to parse JSON
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final data = json.decode(jsonStr);
        return MotivationalFeedback.fromJson(data, percentage);
      }

      // Fallback
      return _createDefaultMotivation(percentage, passed);
    } catch (e) {
      _logger.e('Error generating motivation: $e');
      return _createDefaultMotivation(percentage, passed);
    }
  }

  StudyMaterials _createDefaultMaterials(String field) {
    return StudyMaterials(
      topics: [
        Topic(
          title: 'Introduction to $field',
          description: 'Fundamental concepts and principles',
          keyPoints: [
            'Basic terminology',
            'Key principles',
            'Historical context',
          ],
          difficulty: 'Beginner',
        ),
        Topic(
          title: 'Advanced Techniques',
          description: 'Modern approaches and innovations',
          keyPoints: [
            'Latest research',
            'Practical applications',
            'Future trends',
          ],
          difficulty: 'Advanced',
        ),
      ],
      recommendedReadings: [
        Reading(
          title: 'Fundamentals of $field',
          author: 'Agricultural Experts',
          type: 'Book',
          description: 'Comprehensive guide to $field',
        ),
      ],
      practicalApplications: [
        'Field implementation',
        'Laboratory techniques',
        'Data analysis methods',
      ],
      careerPaths: [
        CareerPath(
          title: 'Agricultural Specialist',
          description: 'Expert in $field',
          requiredSkills: ['Technical knowledge', 'Research skills'],
        ),
      ],
    );
  }

  QuestionPaper _createDefaultQuestionPaper(String field, String difficulty) {
    return QuestionPaper(
      title: '$field Assessment',
      subject: field,
      difficulty: difficulty,
      duration: 30,
      totalMarks: 100,
      questions: List.generate(
        15,
        (i) => Question(
          question: 'Sample question ${i + 1} about $field',
          options: ['Option A', 'Option B', 'Option C', 'Option D'],
          correctAnswer: 0,
          explanation: 'This is the correct answer because...',
          marks: 5,
          topic: field,
        ),
      ),
    );
  }

  MotivationalFeedback _createDefaultMotivation(int percentage, bool passed) {
    return MotivationalFeedback(
      title: passed ? 'Great Job!' : 'Keep Going!',
      message: passed
          ? 'Excellent work! Your dedication to learning is paying off.'
          : 'Every expert was once a beginner. Keep practicing!',
      tips: [
        'Review the topics you found challenging',
        'Practice regularly',
        'Ask questions when in doubt',
      ],
      nextSteps: ['Review your answers', 'Study the explanations'],
      encouragement: 'You\'re on the right path to success!',
      percentage: percentage,
    );
  }
}

// Data Models
class StudyMaterials {
  final List<Topic> topics;
  final List<Reading> recommendedReadings;
  final List<String> practicalApplications;
  final List<CareerPath> careerPaths;

  StudyMaterials({
    required this.topics,
    required this.recommendedReadings,
    required this.practicalApplications,
    required this.careerPaths,
  });

  factory StudyMaterials.fromJson(Map<String, dynamic> json) {
    return StudyMaterials(
      topics:
          (json['topics'] as List?)?.map((t) => Topic.fromJson(t)).toList() ??
          [],
      recommendedReadings:
          (json['recommendedReadings'] as List?)
              ?.map((r) => Reading.fromJson(r))
              .toList() ??
          [],
      practicalApplications:
          (json['practicalApplications'] as List?)?.cast<String>() ?? [],
      careerPaths:
          (json['careerPaths'] as List?)
              ?.map((c) => CareerPath.fromJson(c))
              .toList() ??
          [],
    );
  }
}

class Topic {
  final String title;
  final String description;
  final List<String> keyPoints;
  final String difficulty;

  Topic({
    required this.title,
    required this.description,
    required this.keyPoints,
    required this.difficulty,
  });

  factory Topic.fromJson(Map<String, dynamic> json) {
    return Topic(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      keyPoints: (json['keyPoints'] as List?)?.cast<String>() ?? [],
      difficulty: json['difficulty'] ?? 'Intermediate',
    );
  }
}

class Reading {
  final String title;
  final String author;
  final String type;
  final String description;

  Reading({
    required this.title,
    required this.author,
    required this.type,
    required this.description,
  });

  factory Reading.fromJson(Map<String, dynamic> json) {
    return Reading(
      title: json['title'] ?? '',
      author: json['author'] ?? '',
      type: json['type'] ?? 'Article',
      description: json['description'] ?? '',
    );
  }
}

class CareerPath {
  final String title;
  final String description;
  final List<String> requiredSkills;

  CareerPath({
    required this.title,
    required this.description,
    required this.requiredSkills,
  });

  factory CareerPath.fromJson(Map<String, dynamic> json) {
    return CareerPath(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      requiredSkills: (json['requiredSkills'] as List?)?.cast<String>() ?? [],
    );
  }
}

class QuestionPaper {
  final String title;
  final String subject;
  final String difficulty;
  final int duration;
  final int totalMarks;
  final List<Question> questions;

  QuestionPaper({
    required this.title,
    required this.subject,
    required this.difficulty,
    required this.duration,
    required this.totalMarks,
    required this.questions,
  });

  factory QuestionPaper.fromJson(Map<String, dynamic> json) {
    return QuestionPaper(
      title: json['title'] ?? '',
      subject: json['subject'] ?? '',
      difficulty: json['difficulty'] ?? 'Intermediate',
      duration: json['duration'] ?? 30,
      totalMarks: json['totalMarks'] ?? 100,
      questions:
          (json['questions'] as List?)
              ?.map((q) => Question.fromJson(q))
              .toList() ??
          [],
    );
  }
}

class Question {
  final String question;
  final List<String> options;
  final int correctAnswer;
  final String explanation;
  final int marks;
  final String topic;

  Question({
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.marks,
    required this.topic,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      question: json['question'] ?? '',
      options: (json['options'] as List?)?.cast<String>() ?? [],
      correctAnswer: json['correctAnswer'] ?? 0,
      explanation: json['explanation'] ?? '',
      marks: json['marks'] ?? 5,
      topic: json['topic'] ?? '',
    );
  }
}

class MotivationalFeedback {
  final String title;
  final String message;
  final List<String> tips;
  final List<String> nextSteps;
  final String encouragement;
  final int percentage;

  MotivationalFeedback({
    required this.title,
    required this.message,
    required this.tips,
    required this.nextSteps,
    required this.encouragement,
    required this.percentage,
  });

  factory MotivationalFeedback.fromJson(
    Map<String, dynamic> json,
    int percentage,
  ) {
    return MotivationalFeedback(
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      tips: (json['tips'] as List?)?.cast<String>() ?? [],
      nextSteps: (json['nextSteps'] as List?)?.cast<String>() ?? [],
      encouragement: json['encouragement'] ?? '',
      percentage: percentage,
    );
  }
}
