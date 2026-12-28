import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'config.dart';

/// Comprehensive Plant Library AI Service
/// Provides intelligent plant recommendations, care advice, pest diagnosis,
/// companion planting suggestions, and personalized growing guidance
class PlantLibraryAIService {
  // Use centralized config - set via --dart-define=GENAI_API_KEY=your_key
  static String get _apiKey => AppConfig.genAiApiKey;

  // Model fallback chain for reliability
  static final List<String> _modelFallbackChain = [
    'gemini-2.0-flash-exp',
    'gemini-2.0-flash',
    'gemini-1.5-pro-latest',
    'gemini-1.5-pro',
    'gemini-pro',
  ];

  static String _userLanguage = 'en';
  static String _userLanguageName = 'English';
  static bool _languageLoaded = false;

  /// Load user's selected language
  static Future<void> _loadUserLanguage() async {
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
  static String _getLanguageInstruction() {
    if (_userLanguage == 'en') return '';
    return '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Provide the entire response including all explanations, tips, advice, and content in $_userLanguageName. Keep technical plant names and scientific terms in English.\n';
  }

  /// Get detailed growing advice for a specific plant
  /// Returns comprehensive care instructions, tips, and warnings
  static Future<Map<String, dynamic>> getPlantCareAdvice({
    required String plantName,
    required String difficulty,
    required String category,
    required String userLocation,
    required String season,
  }) async {
    await _loadUserLanguage();
    final languageInstruction = _getLanguageInstruction();
    final prompt =
        '''
You are an expert horticulturist and home gardening specialist in India.$languageInstruction

Provide detailed care advice for: $plantName
Category: $category
Difficulty: $difficulty
User Location: $userLocation
Current Season: $season

Return a JSON object with this EXACT structure:
{
  "optimalConditions": {
    "temperature": "Temperature range with units",
    "humidity": "Humidity percentage range",
    "sunlight": "Specific sunlight requirements",
    "wateringSchedule": "Detailed watering frequency and amount"
  },
  "monthlyTasks": [
    {
      "month": "Month name",
      "tasks": ["Task 1", "Task 2", "Task 3"],
      "focus": "Main focus for this month"
    }
  ],
  "commonMistakes": [
    {
      "mistake": "Common mistake description",
      "solution": "How to avoid or fix it",
      "severity": "low/medium/high"
    }
  ],
  "expertTips": [
    "Specific actionable tip 1",
    "Specific actionable tip 2",
    "Specific actionable tip 3"
  ],
  "indianContext": "2-3 sentences about growing this plant in Indian climate, using local techniques, and availability of materials"
}

Focus on:
- Practical, actionable advice for home gardeners
- Indian climate considerations (monsoon, summer, winter)
- Local resources and materials available in India
- Container/balcony gardening tips if applicable
- Seasonal adaptations

Respond ONLY with valid JSON, no additional text.
''';

    return await _executeAIRequest(prompt, {
      'optimalConditions': {
        'temperature': '20-30°C',
        'humidity': '60-70%',
        'sunlight': 'Full sun (6-8 hours)',
        'wateringSchedule': 'Water when top inch of soil is dry',
      },
      'monthlyTasks': [
        {
          'month': 'Current',
          'tasks': ['Regular watering', 'Check for pests', 'Fertilize monthly'],
          'focus': 'Maintain consistent care',
        },
      ],
      'commonMistakes': [
        {
          'mistake': 'Overwatering',
          'solution': 'Check soil moisture before watering',
          'severity': 'high',
        },
      ],
      'expertTips': [
        'Start with good quality soil mix',
        'Provide adequate drainage',
        'Monitor plant daily for changes',
      ],
      'indianContext':
          'This plant grows well in Indian climate. Use locally available cocopeat and vermicompost for best results.',
    });
  }

  /// Get companion planting suggestions
  /// Returns plants that grow well together and should be avoided
  static Future<Map<String, dynamic>> getCompanionPlants({
    required String plantName,
    required String category,
  }) async {
    final prompt =
        '''
You are an expert in companion planting and polyculture gardening in India.

Provide companion planting guidance for: $plantName
Category: $category

Return a JSON object with this EXACT structure:
{
  "goodCompanions": [
    {
      "plantName": "Companion plant name",
      "benefit": "Why they work well together",
      "distance": "Recommended spacing between plants",
      "icon": "Appropriate emoji"
    }
  ],
  "badCompanions": [
    {
      "plantName": "Plant to avoid",
      "reason": "Why they shouldn't be planted together",
      "alternative": "What to do instead"
    }
  ],
  "threeRuleGuild": {
    "description": "Ideal 3-plant combination that work synergistically",
    "plants": ["Plant 1", "Plant 2", "Plant 3"],
    "layout": "How to arrange these plants spatially",
    "benefits": ["Benefit 1", "Benefit 2", "Benefit 3"]
  },
  "pollinatorAttractors": [
    "Plant that attracts beneficial insects 1",
    "Plant that attracts beneficial insects 2"
  ],
  "pestRepellents": [
    {
      "plantName": "Plant that repels pests",
      "repels": "Which pests it deters",
      "placement": "Where to place it"
    }
  ]
}

Consider:
- Indian garden vegetables, herbs, and flowers
- Space efficiency for small gardens/balconies
- Practical combinations for home gardeners
- Traditional Indian companion planting knowledge

Respond ONLY with valid JSON, no additional text.
''';

    return await _executeAIRequest(prompt, {
      'goodCompanions': [
        {
          'plantName': 'Marigold',
          'benefit': 'Repels aphids and other pests',
          'distance': '12 inches',
          'icon': '🌼',
        },
      ],
      'badCompanions': [
        {
          'plantName': 'Unknown',
          'reason': 'May compete for nutrients',
          'alternative': 'Plant in separate containers',
        },
      ],
      'threeRuleGuild': {
        'description': 'Balanced companion planting trio',
        'plants': [plantName, 'Basil', 'Marigold'],
        'layout': 'Plant main crop in center, companions around edges',
        'benefits': [
          'Pest protection',
          'Better pollination',
          'Space efficiency',
        ],
      },
      'pollinatorAttractors': ['Marigold', 'Basil'],
      'pestRepellents': [
        {
          'plantName': 'Marigold',
          'repels': 'Aphids, whiteflies',
          'placement': 'Border of garden bed',
        },
      ],
    });
  }

  /// Diagnose plant problems from symptoms
  /// Returns possible diseases, pests, and organic solutions
  static Future<Map<String, dynamic>> diagnosePlantProblem({
    required String plantName,
    required String symptoms,
    String? additionalContext,
  }) async {
    final prompt =
        '''
You are an expert plant pathologist and integrated pest management specialist in India.

Diagnose problem for: $plantName
Symptoms: $symptoms
${additionalContext != null ? 'Additional Context: $additionalContext' : ''}

Return a JSON object with this EXACT structure:
{
  "diagnosis": {
    "primaryCause": "Most likely cause",
    "confidence": "high/medium/low",
    "type": "pest/disease/nutrient deficiency/environmental stress"
  },
  "possibleIssues": [
    {
      "issue": "Issue name",
      "probability": "high/medium/low",
      "description": "Detailed description",
      "identifyingFeatures": ["Feature 1", "Feature 2"],
      "severity": "low/medium/high/critical"
    }
  ],
  "organicSolutions": [
    {
      "method": "Treatment method name",
      "ingredients": ["Ingredient 1 (with local Indian name)", "Ingredient 2"],
      "preparation": "Step-by-step preparation instructions",
      "application": "How and when to apply",
      "frequency": "How often to repeat",
      "expectedResults": "What to expect and timeline"
    }
  ],
  "preventionTips": [
    "Prevention measure 1",
    "Prevention measure 2",
    "Prevention measure 3"
  ],
  "whenToSeekHelp": "Conditions under which professional help is needed",
  "emergencyAction": "Immediate steps if situation is critical"
}

Focus on:
- Organic, eco-friendly solutions using materials available in India
- Neem oil, neem cake, homemade sprays (garlic, chili, soap)
- Traditional Indian remedies
- Prevention through good cultural practices
- When chemical intervention might be necessary

Respond ONLY with valid JSON, no additional text.
''';

    return await _executeAIRequest(prompt, {
      'diagnosis': {
        'primaryCause': 'Unknown issue - needs more investigation',
        'confidence': 'low',
        'type': 'environmental stress',
      },
      'possibleIssues': [
        {
          'issue': 'Watering issue',
          'probability': 'medium',
          'description': 'May be related to watering frequency',
          'identifyingFeatures': ['Check soil moisture', 'Observe leaf turgor'],
          'severity': 'medium',
        },
      ],
      'organicSolutions': [
        {
          'method': 'Adjust care routine',
          'ingredients': ['Water', 'Proper drainage'],
          'preparation': 'Check soil before watering',
          'application': 'Water deeply but less frequently',
          'frequency': 'As needed based on soil moisture',
          'expectedResults': 'Improvement in 1-2 weeks',
        },
      ],
      'preventionTips': [
        'Monitor plant health daily',
        'Maintain proper watering schedule',
        'Ensure good air circulation',
      ],
      'whenToSeekHelp': 'If symptoms worsen or spread to other plants rapidly',
      'emergencyAction':
          'Isolate affected plant, remove severely damaged parts',
    });
  }

  /// Get seasonal planting recommendations
  /// Returns best plants to grow in current season
  static Future<Map<String, dynamic>> getSeasonalRecommendations({
    required String season,
    required String userLocation,
    required String spaceAvailable,
    required String experienceLevel,
  }) async {
    final prompt =
        '''
You are an expert seasonal gardening advisor for India.

Provide seasonal planting recommendations for:
Season: $season
Location: $userLocation
Space: $spaceAvailable
Experience: $experienceLevel

Return a JSON object with this EXACT structure:
{
  "seasonalHighlights": {
    "season": "$season",
    "characteristics": "2-3 sentences about this season's gardening conditions",
    "challenges": "Main challenges for this season",
    "opportunities": "Best opportunities this season offers"
  },
  "topPicks": [
    {
      "plantName": "Plant name",
      "category": "Category",
      "icon": "Emoji",
      "difficulty": "Easy/Medium/Hard",
      "whyNow": "Why this is ideal to plant now",
      "expectedHarvest": "When to expect harvest/flowering",
      "quickTip": "One key tip for success"
    }
  ],
  "plantingCalendar": [
    {
      "timing": "Early/Mid/Late $season",
      "directSow": ["Plant 1", "Plant 2"],
      "transplant": ["Plant 1", "Plant 2"],
      "maintenance": ["Task 1", "Task 2"]
    }
  ],
  "seasonalTasks": [
    {
      "task": "Task name",
      "priority": "high/medium/low",
      "frequency": "How often",
      "description": "What to do and why"
    }
  ],
  "avoidPlanting": [
    {
      "plantName": "Plant to avoid",
      "reason": "Why not suitable for this season"
    }
  ]
}

Consider:
- Indian climate patterns (monsoon, summer heat, winter cold)
- Regional variations (North vs South India)
- Container and balcony gardening options
- Water availability during season
- Common Indian vegetables, herbs, and flowers

Respond ONLY with valid JSON, no additional text.
''';

    return await _executeAIRequest(prompt, {
      'seasonalHighlights': {
        'season': season,
        'characteristics':
            'Good growing season with moderate temperatures and rainfall',
        'challenges': 'Managing water and temperature fluctuations',
        'opportunities': 'Wide variety of plants can be grown successfully',
      },
      'topPicks': [
        {
          'plantName': 'Tomato',
          'category': 'Vegetables',
          'icon': '🍅',
          'difficulty': 'Medium',
          'whyNow': 'Ideal temperature for fruit setting',
          'expectedHarvest': '60-90 days',
          'quickTip': 'Provide stake support early',
        },
        {
          'plantName': 'Coriander',
          'category': 'Herbs',
          'icon': '🌿',
          'difficulty': 'Easy',
          'whyNow': 'Cool weather prevents bolting',
          'expectedHarvest': '40-50 days',
          'quickTip': 'Succession plant every 2 weeks',
        },
      ],
      'plantingCalendar': [
        {
          'timing': 'Early $season',
          'directSow': ['Radish', 'Spinach'],
          'transplant': ['Tomato', 'Chilli'],
          'maintenance': ['Fertilize existing plants', 'Check for pests'],
        },
      ],
      'seasonalTasks': [
        {
          'task': 'Monitor watering',
          'priority': 'high',
          'frequency': 'Daily',
          'description': 'Adjust watering based on weather',
        },
      ],
      'avoidPlanting': [
        {
          'plantName': 'Heat-sensitive crops',
          'reason': 'Will bolt or fail to germinate',
        },
      ],
    });
  }

  /// Match plants to user's conditions and preferences
  /// Returns personalized plant recommendations
  static Future<Map<String, dynamic>> getPersonalizedMatches({
    required String spaceType,
    required String sunlightAvailable,
    required String experienceLevel,
    required List<String> preferences,
    required String location,
  }) async {
    final prompt =
        '''
You are a personalized garden planning expert for India.

Find ideal plants for:
Space Type: $spaceType
Sunlight: $sunlightAvailable
Experience: $experienceLevel
Preferences: ${preferences.join(', ')}
Location: $location

Return a JSON object with this EXACT structure:
{
  "perfectMatches": [
    {
      "plantName": "Plant name",
      "icon": "Emoji",
      "category": "Category",
      "difficulty": "Easy/Medium/Hard",
      "matchScore": "Percentage match (0-100)",
      "whyPerfect": "2-3 sentences explaining why this is ideal",
      "estimatedYield": "Expected harvest or flowering",
      "timeToFirstHarvest": "Days/weeks to first harvest",
      "spaceRequired": "Space needed per plant",
      "careLevel": "low/medium/high"
    }
  ],
  "goodMatches": [
    {
      "plantName": "Plant name",
      "icon": "Emoji",
      "category": "Category",
      "matchScore": "60-89%",
      "reason": "Why it's a good match",
      "caveat": "What to watch out for"
    }
  ],
  "gardenPlan": {
    "recommended": "Number of plants for available space",
    "layout": "Suggested arrangement",
    "containerSizes": {
      "small": "Plants for small pots (6-8 inch)",
      "medium": "Plants for medium pots (10-12 inch)",
      "large": "Plants for large pots (14+ inch)"
    },
    "growthTimeline": "Month-by-month what to expect"
  },
  "startingAdvice": {
    "beginWith": ["Plant 1", "Plant 2", "Plant 3"],
    "reason": "Why these are best to start with",
    "firstWeekTasks": ["Task 1", "Task 2", "Task 3"],
    "successIndicators": ["Sign 1", "Sign 2"]
  }
}

Consider:
- Realistic expectations for small space/balcony gardening
- Indian climate and available materials
- Success rate for beginner gardeners
- Multi-season planning potential
- Companion planting opportunities

Respond ONLY with valid JSON, no additional text.
''';

    return await _executeAIRequest(prompt, {
      'perfectMatches': [
        {
          'plantName': 'Mint',
          'icon': '🌱',
          'category': 'Herbs',
          'difficulty': 'Easy',
          'matchScore': '95',
          'whyPerfect':
              'Extremely forgiving plant that thrives in partial shade and limited space. Grows rapidly with minimal care.',
          'estimatedYield': 'Continuous harvest possible',
          'timeToFirstHarvest': '4-6 weeks',
          'spaceRequired': '8-10 inch pot',
          'careLevel': 'low',
        },
      ],
      'goodMatches': [
        {
          'plantName': 'Tomato',
          'icon': '🍅',
          'category': 'Vegetables',
          'matchScore': '75',
          'reason': 'Good for containers, productive harvest',
          'caveat': 'Needs consistent watering and support',
        },
      ],
      'gardenPlan': {
        'recommended': '3-5 plants to start',
        'layout': 'Herbs in front, taller plants in back',
        'containerSizes': {
          'small': 'Herbs, microgreens',
          'medium': 'Leafy greens, dwarf varieties',
          'large': 'Tomatoes, peppers, eggplant',
        },
        'growthTimeline':
            'Month 1: Seedlings, Month 2-3: Vigorous growth, Month 4+: Harvest',
      },
      'startingAdvice': {
        'beginWith': ['Mint', 'Coriander', 'Spinach'],
        'reason': 'Fast-growing, forgiving, and useful in daily cooking',
        'firstWeekTasks': [
          'Set up pots with drainage',
          'Prepare potting mix',
          'Water gently daily',
        ],
        'successIndicators': ['New leaf growth', 'Healthy green color'],
      },
    });
  }

  /// Compare multiple plants side-by-side
  /// Returns detailed comparison for decision making
  static Future<Map<String, dynamic>> comparePlants({
    required List<String> plantNames,
  }) async {
    final prompt =
        '''
You are an expert plant comparison specialist helping home gardeners make informed decisions.

Compare these plants: ${plantNames.join(', ')}

Return a JSON object with this EXACT structure:
{
  "comparisonMatrix": [
    {
      "plantName": "Plant name",
      "icon": "Emoji",
      "difficulty": "Easy/Medium/Hard",
      "timeToHarvest": "Days",
      "spaceNeeded": "Small/Medium/Large",
      "waterNeeds": "Low/Medium/High",
      "sunlightNeeds": "Shade/Partial/Full Sun",
      "costToStart": "Low/Medium/High (with INR estimate)",
      "maintenance": "Low/Medium/High",
      "yield": "Low/Medium/High"
    }
  ],
  "prosAndCons": [
    {
      "plantName": "Plant name",
      "pros": ["Pro 1", "Pro 2", "Pro 3"],
      "cons": ["Con 1", "Con 2"]
    }
  ],
  "bestFor": [
    {
      "plantName": "Plant name",
      "scenario": "Best use case (e.g., 'Best for beginners', 'Best for small spaces')",
      "reason": "Why it excels in this scenario"
    }
  ],
  "growingTogether": {
    "compatible": "Can these plants be grown together? Yes/No/Some",
    "explanation": "Why or why not",
    "arrangement": "If yes, suggested arrangement"
  },
  "recommendation": {
    "firstChoice": "Plant name",
    "reason": "2-3 sentences why this is recommended",
    "alternativeChoice": "Plant name",
    "alternativeReason": "Why this is good alternative"
  }
}

Consider:
- Practical home gardening in India
- Space constraints, water availability
- Beginner-friendliness
- Culinary usefulness
- ROI on time and money invested

Respond ONLY with valid JSON, no additional text.
''';

    return await _executeAIRequest(prompt, {
      'comparisonMatrix': plantNames.map((name) {
        return {
          'plantName': name,
          'icon': '🌱',
          'difficulty': 'Medium',
          'timeToHarvest': '60-90 days',
          'spaceNeeded': 'Medium',
          'waterNeeds': 'Medium',
          'sunlightNeeds': 'Full Sun',
          'costToStart': 'Low (₹50-150)',
          'maintenance': 'Medium',
          'yield': 'Medium',
        };
      }).toList(),
      'prosAndCons': plantNames.map((name) {
        return {
          'plantName': name,
          'pros': ['Easy to grow', 'High yield', 'Useful in cooking'],
          'cons': ['Needs regular care', 'Space requirement'],
        };
      }).toList(),
      'bestFor': plantNames.map((name) {
        return {
          'plantName': name,
          'scenario': 'Best for home gardens',
          'reason': 'Reliable and productive',
        };
      }).toList(),
      'growingTogether': {
        'compatible': 'Some',
        'explanation': 'Some plants work well together, others compete',
        'arrangement': 'Space according to size and light needs',
      },
      'recommendation': {
        'firstChoice': plantNames.first,
        'reason': 'Best balance of ease, productivity, and usefulness',
        'alternativeChoice': plantNames.length > 1 ? plantNames[1] : 'None',
        'alternativeReason': 'Good alternative with different benefits',
      },
    });
  }

  /// Generate personalized care schedule
  /// Returns detailed maintenance calendar
  static Future<Map<String, dynamic>> generateCareSchedule({
    required String plantName,
    required String plantingDate,
    required String spaceType,
    required String location,
  }) async {
    final prompt =
        '''
You are an expert garden scheduling specialist creating personalized care calendars.

Create care schedule for:
Plant: $plantName
Planted: $plantingDate
Space: $spaceType
Location: $location

Return a JSON object with this EXACT structure:
{
  "dailyTasks": [
    {
      "task": "Task name",
      "timeOfDay": "Morning/Afternoon/Evening",
      "duration": "Estimated minutes",
      "description": "What to do",
      "checkFor": ["Thing to observe 1", "Thing to observe 2"]
    }
  ],
  "weeklyTasks": [
    {
      "task": "Task name",
      "bestDay": "Day of week",
      "duration": "Estimated minutes",
      "description": "Detailed instructions",
      "materials": ["Material 1", "Material 2"]
    }
  ],
  "monthlyTasks": [
    {
      "task": "Task name",
      "timing": "Beginning/Middle/End of month",
      "description": "What to do",
      "whyImportant": "Reason for this task"
    }
  ],
  "growthMilestones": [
    {
      "daysAfterPlanting": "Number of days",
      "milestone": "What to expect",
      "action": "What to do at this stage",
      "lookingGood": ["Sign of healthy growth 1", "Sign 2"],
      "concerningSignals": ["Problem indicator 1", "Problem 2"]
    }
  ],
  "seasonalAdjustments": [
    {
      "season": "Season name",
      "adjustments": ["Adjustment 1", "Adjustment 2"],
      "watchOut": "What to be careful about"
    }
  ],
  "harvestGuide": {
    "expectedDate": "Approximate date based on planting",
    "readinessIndicators": ["Sign 1", "Sign 2", "Sign 3"],
    "harvestMethod": "How to harvest properly",
    "postHarvest": "What to do after harvesting"
  }
}

Focus on:
- Practical daily routine integration
- Indian climate considerations
- Water conservation during summer
- Monsoon protection measures
- Space-specific advice (balcony vs ground)

Respond ONLY with valid JSON, no additional text.
''';

    return await _executeAIRequest(prompt, {
      'dailyTasks': [
        {
          'task': 'Check soil moisture',
          'timeOfDay': 'Morning',
          'duration': '5',
          'description': 'Feel top inch of soil, water if dry',
          'checkFor': ['Wilting leaves', 'Pests', 'New growth'],
        },
      ],
      'weeklyTasks': [
        {
          'task': 'Fertilize',
          'bestDay': 'Sunday',
          'duration': '15',
          'description': 'Apply diluted liquid fertilizer',
          'materials': ['Liquid fertilizer', 'Water', 'Watering can'],
        },
      ],
      'monthlyTasks': [
        {
          'task': 'Prune and shape',
          'timing': 'Beginning',
          'description': 'Remove dead leaves, shape plant',
          'whyImportant': 'Promotes healthy growth and air circulation',
        },
      ],
      'growthMilestones': [
        {
          'daysAfterPlanting': '7-14',
          'milestone': 'Seedling emergence',
          'action': 'Ensure adequate light and moisture',
          'lookingGood': ['Green healthy leaves', 'Upright growth'],
          'concerningSignals': ['Yellowing', 'Damping off'],
        },
      ],
      'seasonalAdjustments': [
        {
          'season': 'Summer',
          'adjustments': ['Increase watering', 'Provide shade cloth'],
          'watchOut': 'Heat stress and rapid soil drying',
        },
      ],
      'harvestGuide': {
        'expectedDate': 'Based on planting date + typical days to maturity',
        'readinessIndicators': [
          'Full size reached',
          'Color change',
          'Firmness',
        ],
        'harvestMethod': 'Cut with clean scissors or knife',
        'postHarvest': 'Store properly, plant succession crop',
      },
    });
  }

  /// Smart plant search with natural language understanding
  /// Returns plants matching description query
  static Future<Map<String, dynamic>> smartPlantSearch({
    required String query,
    required String userContext,
  }) async {
    final prompt =
        '''
You are an intelligent plant search assistant for home gardeners in India.

User Query: "$query"
User Context: $userContext

Interpret the query and return a JSON object with this EXACT structure:
{
  "interpretation": {
    "understood": "What you understood from the query",
    "searchCriteria": {
      "difficulty": "Easy/Medium/Hard/Any",
      "spaceType": "Container/Ground/Balcony/Any",
      "category": "Herbs/Vegetables/Fruits/Flowers/Any",
      "sunlight": "Full Sun/Partial/Shade/Any",
      "purpose": "Cooking/Beauty/Health/Any"
    }
  },
  "matchingPlants": [
    {
      "plantName": "Plant name",
      "icon": "Emoji",
      "relevanceScore": "0-100",
      "matchReason": "Why this matches the query",
      "quickInfo": "One-line description",
      "difficulty": "Easy/Medium/Hard"
    }
  ],
  "suggestions": [
    "Related search suggestion 1",
    "Related search suggestion 2",
    "Related search suggestion 3"
  ],
  "didYouMean": "Alternative interpretation if query is unclear (or null)",
  "helpfulTip": "One tip related to the query"
}

Examples of queries you should understand:
- "easy herbs for my balcony"
- "what can I grow in shade?"
- "fast growing vegetables"
- "plants that don't need much water"
- "something for cooking"
- "beginner friendly indoor plants"

Consider:
- Indian context and common plants
- Home gardening constraints
- Practical usefulness
- Beginner-friendliness

Respond ONLY with valid JSON, no additional text.
''';

    return await _executeAIRequest(prompt, {
      'interpretation': {
        'understood': 'Looking for plants matching: $query',
        'searchCriteria': {
          'difficulty': 'Any',
          'spaceType': 'Any',
          'category': 'Any',
          'sunlight': 'Any',
          'purpose': 'Any',
        },
      },
      'matchingPlants': [
        {
          'plantName': 'Mint',
          'icon': '🌱',
          'relevanceScore': '85',
          'matchReason': 'Easy to grow, versatile use',
          'quickInfo': 'Fast-growing herb perfect for beginners',
          'difficulty': 'Easy',
        },
      ],
      'suggestions': [
        'Try searching for "container herbs"',
        'Look for "low maintenance vegetables"',
        'Explore "balcony garden plants"',
      ],
      'didYouMean': null,
      'helpfulTip': 'Start with easy herbs if you\'re new to gardening',
    });
  }

  /// Ask general gardening questions with plant context
  /// Returns conversational AI assistance
  static Future<String> askQuestion({
    required String question,
    String? plantContext,
    String? userHistory,
  }) async {
    final prompt =
        '''
You are a helpful, friendly gardening assistant for home gardeners in India.

Question: $question
${plantContext != null ? 'Plant Context: $plantContext' : ''}
${userHistory != null ? 'User History: $userHistory' : ''}

Provide a clear, practical, conversational answer that:
- Is 3-5 sentences long
- Uses simple language
- Gives actionable advice
- Considers Indian climate and available materials
- Is encouraging and supportive
- Mentions specific product names available in India if relevant (neem oil, cocopeat, vermicompost, etc.)

Do NOT use JSON format. Respond naturally as a helpful expert.
''';

    try {
      for (final modelName in _modelFallbackChain) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: _apiKey,
            generationConfig: GenerationConfig(
              temperature: 0.7,
              topK: 40,
              topP: 0.95,
              maxOutputTokens: 500,
            ),
          );

          final response = await model.generateContent([Content.text(prompt)]);
          final text = response.text?.trim() ?? '';

          if (text.isNotEmpty) {
            return text;
          }
        } catch (e) {
          debugPrint('Model $modelName failed: $e');
          continue;
        }
      }

      return 'I\'m having trouble processing your question right now. Please try again in a moment.';
    } catch (e) {
      debugPrint('Error in askQuestion: $e');
      return 'Sorry, I couldn\'t answer that question. Please try rephrasing it.';
    }
  }

  /// Execute AI request with fallback chain and error handling
  static Future<Map<String, dynamic>> _executeAIRequest(
    String prompt,
    Map<String, dynamic> fallbackData,
  ) async {
    for (final modelName in _modelFallbackChain) {
      try {
        final model = GenerativeModel(
          model: modelName,
          apiKey: _apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 2048,
          ),
        );

        final response = await model.generateContent([Content.text(prompt)]);
        final responseText = response.text ?? '';

        // Extract JSON from response
        final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(responseText);
        if (jsonMatch != null) {
          final jsonStr = jsonMatch.group(0)!;
          final data = json.decode(jsonStr) as Map<String, dynamic>;
          return data;
        }
      } catch (e) {
        debugPrint('Model $modelName failed: $e');
        continue; // Try next model
      }
    }

    // All models failed, return fallback
    debugPrint('All AI models failed, using fallback data');
    return fallbackData;
  }
}
