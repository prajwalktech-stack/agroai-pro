/// AI Response Parser for Students - Extracts structured educational data
/// Converts AI text responses into visual learning widgets
class StudentAIResponseParser {
  static Map<String, dynamic> parseResponse(String response) {
    final result = <String, dynamic>{
      'rawText': response,
      'hasStructuredData': false,
      'visualTypes': <String>[],
    };

    // Parse educational concepts
    final conceptData = _parseEducationalConcept(response);
    if (conceptData != null) {
      result['concept'] = conceptData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('concept');
    }

    // Parse study tips
    final tipsData = _parseStudyTips(response);
    if (tipsData != null) {
      result['tips'] = tipsData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('tips');
    }

    // Parse exam topics
    final examData = _parseExamTopics(response);
    if (examData != null) {
      result['exam'] = examData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('exam');
    }

    // Parse research guidance
    final researchData = _parseResearchInfo(response);
    if (researchData != null) {
      result['research'] = researchData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('research');
    }

    return result;
  }

  static String enhancePromptForStructuredData(String originalPrompt) {
    return '''$originalPrompt

IMPORTANT: Structure your educational response clearly:

For CONCEPT EXPLANATIONS:
- Definition: Clear, concise definition
- Importance: Why is this concept important?
- Key Points: Main aspects to understand
- Examples: Practical examples for better understanding
- Related Topics: Connected concepts to study

For STUDY TIPS:
- Present information in numbered steps or bullet points
- Prioritize most important information first
- Include memory aids or mnemonics when relevant
- Suggest practical study methods

For EXAM PREPARATION:
- List key topics by priority
- Highlight must-know concepts
- Suggest time management strategies
- Include common question patterns

Provide clear, student-friendly explanations with educational value.''';
  }

  static Map<String, dynamic>? _parseEducationalConcept(String response) {
    final lowerResponse = response.toLowerCase();

    if (!_containsConceptKeywords(lowerResponse)) return null;

    final conceptData = <String, dynamic>{};

    // Extract definition
    final defRegex = RegExp(r'definition[:\s]+([^.!?]+)', caseSensitive: false);
    final defMatch = defRegex.firstMatch(response);
    if (defMatch != null) {
      conceptData['definition'] = defMatch.group(1)?.trim();
    }

    // Extract importance
    final impRegex = RegExp(r'importance[:\s]+([^.!?]+)', caseSensitive: false);
    final impMatch = impRegex.firstMatch(response);
    if (impMatch != null) {
      conceptData['importance'] = impMatch.group(1)?.trim();
    }

    // Extract examples
    if (lowerResponse.contains('example') ||
        lowerResponse.contains('for instance')) {
      conceptData['hasExamples'] = true;
    }

    if (conceptData.isNotEmpty) {
      conceptData['type'] = 'educational_concept';
      return conceptData;
    }

    return null;
  }

  static Map<String, dynamic>? _parseStudyTips(String response) {
    final tips = <String>[];

    final numberedRegex = RegExp(r'^\d+[\.\)]\s*(.+)$', multiLine: true);
    final numberedMatches = numberedRegex.allMatches(response);
    for (final match in numberedMatches) {
      final tip = match.group(1)?.trim();
      if (tip != null && tip.length > 10) {
        tips.add(tip);
      }
    }

    final bulletRegex = RegExp(r'^[•\-\*]\s*(.+)$', multiLine: true);
    final bulletMatches = bulletRegex.allMatches(response);
    for (final match in bulletMatches) {
      final tip = match.group(1)?.trim();
      if (tip != null && tip.length > 10) {
        tips.add(tip);
      }
    }

    if (tips.isEmpty) return null;

    return {
      'steps': tips.take(8).toList(),
      'title': 'Study Tips',
      'icon': 'tips',
    };
  }

  static Map<String, dynamic>? _parseExamTopics(String response) {
    final lowerResponse = response.toLowerCase();

    if (!_containsExamKeywords(lowerResponse)) return null;

    final topics = <String>[];

    final topicRegex = RegExp(
      r'(?:topic|chapter|unit|subject)[:\s]+([^.!?]+)',
      caseSensitive: false,
    );
    final matches = topicRegex.allMatches(response);

    for (final match in matches) {
      final topic = match.group(1)?.trim();
      if (topic != null && topic.length > 5) {
        topics.add(topic);
      }
    }

    if (topics.isEmpty) return null;

    return {
      'topics': topics.take(10).toList(),
      'title': 'Key Topics',
      'examPrep': true,
    };
  }

  static Map<String, dynamic>? _parseResearchInfo(String response) {
    final lowerResponse = response.toLowerCase();

    if (!_containsResearchKeywords(lowerResponse)) return null;

    final researchData = <String, dynamic>{};

    // Extract methodology
    if (lowerResponse.contains('methodology') ||
        lowerResponse.contains('method')) {
      researchData['hasMethodology'] = true;
    }

    // Extract objectives
    if (lowerResponse.contains('objective') || lowerResponse.contains('aim')) {
      researchData['hasObjectives'] = true;
    }

    // Extract references
    if (lowerResponse.contains('reference') ||
        lowerResponse.contains('citation') ||
        lowerResponse.contains('source')) {
      researchData['hasReferences'] = true;
    }

    if (researchData.isNotEmpty) {
      researchData['type'] = 'research_guidance';
      return researchData;
    }

    return null;
  }

  static bool _containsConceptKeywords(String response) {
    final keywords = [
      'definition',
      'concept',
      'theory',
      'principle',
      'explain',
      'understand',
      'meaning',
    ];
    return keywords.any((keyword) => response.contains(keyword));
  }

  static bool _containsExamKeywords(String response) {
    final keywords = [
      'exam',
      'test',
      'topic',
      'chapter',
      'syllabus',
      'study',
      'preparation',
    ];
    return keywords.any((keyword) => response.contains(keyword));
  }

  static bool _containsResearchKeywords(String response) {
    final keywords = [
      'research',
      'study',
      'methodology',
      'objective',
      'reference',
      'thesis',
      'project',
    ];
    return keywords.any((keyword) => response.contains(keyword));
  }

  static String removeEmojisForSpeech(String text) {
    String cleaned = text.replaceAll(
      RegExp(
        r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]|[\u{1F000}-\u{1F02F}]|[\u{1F0A0}-\u{1F0FF}]|[\u{1F100}-\u{1F64F}]|[\u{1F680}-\u{1F6FF}]|[\u{1F910}-\u{1F96B}]|[\u{1F980}-\u{1F9E0}]',
        unicode: true,
      ),
      '',
    );

    cleaned = cleaned.replaceAll(RegExp(r'\s{2,}'), ' ');
    cleaned = cleaned.trim();

    return cleaned;
  }
}
