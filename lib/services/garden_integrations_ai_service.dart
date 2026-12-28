import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

/// AI-powered garden analytics and optimization service
class GardenIntegrationsAIService {
  static GenerativeModel? _model;
  static const List<String> _modelPriority = [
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
    return '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Provide the entire response including all analysis, suggestions, and content in $_userLanguageName. Keep technical terms in English only when necessary.\n';
  }

  static Future<GenerativeModel> _getModel() async {
    if (_model != null) return _model!;

    for (final modelName in _modelPriority) {
      try {
        _model = GenerativeModel(
          model: modelName,
          apiKey: AppConfig.genAiApiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 2048,
          ),
        );
        return _model!;
      } catch (e) {
        continue;
      }
    }

    throw Exception('No available AI model');
  }

  /// Analyze expenses and provide optimization suggestions
  static Future<Map<String, dynamic>> getExpenseOptimization({
    required List<Map<String, dynamic>> expenses,
    double gardenSize = 50.0,
  }) async {
    try {
      await _loadUserLanguage();
      final model = await _getModel();

      final expenseSummary = expenses.isEmpty
          ? 'No expenses recorded yet'
          : expenses
                .take(20)
                .map(
                  (e) =>
                      '${e['category']}: ₹${e['amount']} for ${e['description']}',
                )
                .join(', ');

      final totalExpenses = expenses.fold<double>(
        0,
        (sum, e) => sum + (e['amount'] as num).toDouble(),
      );

      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
Analyze garden expenses for Indian gardener:$languageInstruction

Total Expenses: ₹$totalExpenses
Garden Size: $gardenSize sq ft
Recent Expenses: $expenseSummary

Provide expense optimization in JSON format:
{
  "overallAssessment": "expense efficiency rating",
  "budgetHealth": "excellent/good/fair/poor",
  "wasteIdentified": "areas of overspending",
  "costSavings": {
    "immediate": ["saving1", "saving2", "saving3"],
    "longTerm": ["strategy1", "strategy2"]
  },
  "alternativeSolutions": [
    {
      "item": "expensive item category",
      "alternative": "cheaper solution",
      "savings": "estimated savings in INR",
      "difficulty": "easy/medium/hard"
    }
  ],
  "diyOptions": ["diy1", "diy2", "diy3"],
  "bulkBuyingTips": ["tip1", "tip2"],
  "seasonalDeals": "when to buy for best prices",
  "priorityPurchases": ["must-have1", "must-have2"],
  "avoidableExpenses": ["unnecessary1", "unnecessary2"],
  "monthlyBudgetRecommendation": "suggested monthly budget in INR"
}

Use Indian context, INR pricing, and locally available products. Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final parsed = jsonDecode(cleanText);
      return Map<String, dynamic>.from(parsed);
    } catch (e) {
      return {
        'error': 'Unable to analyze expenses: $e',
        'overallAssessment': 'Analysis unavailable',
      };
    }
  }

  /// Get carbon footprint improvement tips
  static Future<String> getCarbonImprovementTips({
    required double gardenSize,
    required double carbonSaved,
    int plantCount = 12,
  }) async {
    try {
      final model = await _getModel();

      final prompt =
          '''
You are a sustainability expert for Indian gardeners. Provide tips to improve carbon footprint:

Current Garden:
• Size: $gardenSize sq ft
• Plants: $plantCount
• Current CO₂ saved: $carbonSaved kg/year

Provide comprehensive improvement suggestions:

🌱 **EXPAND CARBON SEQUESTRATION**
• Which plants absorb most CO₂
• Optimal planting density
• Companion planting for max absorption

♻️ **REDUCE WASTE**
• Composting kitchen waste tips
• Zero-waste gardening techniques
• Plastic-free alternatives

💧 **WATER CONSERVATION**
• Rainwater harvesting setup (cost in INR)
• Drip irrigation benefits
• Mulching techniques

🌍 **BIODIVERSITY ENHANCEMENT**
• Attract pollinators
• Native plants for Indian climate
• Create microhabitats

🔋 **ENERGY EFFICIENCY**
• Solar-powered garden tools
• Natural pest control (no chemicals)
• Passive climate control

📊 **CARBON CREDIT POTENTIAL**
• Can you earn carbon credits?
• Documentation needed
• Estimated value in INR

🎯 **QUICK WINS**
• 3 actions with immediate impact
• Low-cost, high-impact changes
• Seasonal optimization

💰 **COST-BENEFIT ANALYSIS**
• Investment needed (INR)
• Payback period
• Additional carbon saved per year

Use Indian context, INR pricing, and include emojis. Be practical and actionable.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Unable to generate improvement tips';
    } catch (e) {
      return 'Error: Unable to get carbon tips. Please check your connection.';
    }
  }

  /// Predict budget and ROI forecast
  static Future<Map<String, dynamic>> getBudgetForecast({
    required double currentMonthlyExpenses,
    required double currentMonthlyHarvest,
    required List<Map<String, dynamic>> expenses,
  }) async {
    try {
      final model = await _getModel();

      final expensesByCategory = <String, double>{};
      for (final expense in expenses) {
        final category = expense['category'] as String;
        final amount = (expense['amount'] as num).toDouble();
        expensesByCategory[category] =
            (expensesByCategory[category] ?? 0) + amount;
      }

      final prompt =
          '''
Create budget forecast for garden analytics:

Current Status:
• Monthly Expenses: ₹$currentMonthlyExpenses
• Monthly Harvest Value: ₹$currentMonthlyHarvest
• Net Savings: ₹${currentMonthlyHarvest - currentMonthlyExpenses}

Expense Breakdown: ${expensesByCategory.entries.map((e) => '${e.key}: ₹${e.value}').join(', ')}

Provide comprehensive forecast in JSON format:
{
  "sixMonthForecast": {
    "expectedExpenses": "total expenses",
    "expectedHarvest": "total harvest value",
    "netSavings": "projected savings",
    "roi": "return on investment %"
  },
  "yearOneForecast": {
    "totalInvestment": "year 1 total",
    "totalReturns": "harvest value",
    "breakEven": "will it break even?",
    "roi": "percentage"
  },
  "yearThreeForecast": {
    "cumulativeSavings": "3-year savings",
    "roi": "percentage",
    "projectedValue": "garden worth"
  },
  "optimizationTips": [
    {
      "action": "what to do",
      "impact": "financial impact in INR",
      "difficulty": "easy/medium/hard",
      "timeframe": "when results appear"
    }
  ],
  "seasonalBudgeting": {
    "spring": "budget needs",
    "summer": "budget needs",
    "monsoon": "budget needs",
    "winter": "budget needs"
  },
  "riskFactors": ["risk1", "risk2"],
  "opportunities": ["opportunity1", "opportunity2"],
  "benchmarkComparison": "how you compare to average Indian garden",
  "recommendations": ["tip1", "tip2", "tip3"]
}

Use Indian seasons, INR pricing, and realistic projections. Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final parsed = jsonDecode(cleanText);
      return Map<String, dynamic>.from(parsed);
    } catch (e) {
      return {
        'error': 'Unable to generate forecast: $e',
        'sixMonthForecast': {'expectedExpenses': 'Unavailable'},
      };
    }
  }

  /// Analyze ROI and provide improvement strategies
  static Future<String> getROIAnalysis({
    required double totalInvestment,
    required double totalReturns,
    required int monthsTracked,
  }) async {
    try {
      final model = await _getModel();

      final roi = totalInvestment > 0
          ? ((totalReturns - totalInvestment) / totalInvestment * 100)
          : 0.0;

      final prompt =
          '''
Analyze garden ROI for Indian context:

Investment: ₹$totalInvestment over $monthsTracked months
Returns: ₹$totalReturns in harvest value
Current ROI: ${roi.toStringAsFixed(1)}%

Provide comprehensive ROI analysis:

📊 **ROI ASSESSMENT**
• Is this ROI good/average/poor for home gardens?
• Comparison with typical Indian gardens
• What ROI should you target?

🎯 **IMPROVEMENT STRATEGIES**
1. High-Yield Plants
   • Which plants give best ROI in India
   • Planting schedules
   • Expected returns per plant

2. Cost Reduction
   • Where to cut costs without compromising
   • DIY alternatives (with INR savings)
   • Bulk buying strategies

3. Revenue Maximization
   • Premium varieties worth growing
   • Value-added products (pickles, dried herbs)
   • Selling surplus (legal considerations in India)

⏱️ **TIMELINE TO PROFITABILITY**
• Month-by-month expectations
• When to expect break-even
• Long-term wealth building

💡 **HIDDEN VALUE**
• Health benefits (medical cost savings)
• Educational value for family
• Mental health benefits
• Property value increase

📈 **SCALING STRATEGIES**
• Expand efficiently
• Vertical gardening for small spaces
• Container optimization

⚠️ **PITFALLS TO AVOID**
• Common mistakes that kill ROI
• Expensive tools you don't need
• Plants not suited for Indian climate

🏆 **SUCCESS METRICS**
• Beyond money: what to measure
• Quality of life improvements
• Environmental impact value

Use Indian context, INR pricing, and emojis. Be motivating and practical.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Unable to generate ROI analysis';
    } catch (e) {
      return 'Error: Unable to analyze ROI. Please check your connection.';
    }
  }

  /// Get cost-saving tips
  static Future<List<Map<String, dynamic>>> getCostSavingTips({
    required List<Map<String, dynamic>> expenses,
  }) async {
    try {
      final model = await _getModel();

      final categoryTotals = <String, double>{};
      for (final expense in expenses) {
        final category = expense['category'] as String;
        final amount = (expense['amount'] as num).toDouble();
        categoryTotals[category] = (categoryTotals[category] ?? 0) + amount;
      }

      final prompt =
          '''
Provide cost-saving tips for these garden expenses:

${categoryTotals.entries.map((e) => '${e.key}: ₹${e.value}').join('\n')}

Return 8-10 actionable cost-saving tips in JSON array format:
[
  {
    "category": "expense category",
    "tip": "specific money-saving tip",
    "savings": "estimated annual savings in INR",
    "difficulty": "easy/medium/hard",
    "implementation": "how to implement this tip",
    "materials": "what you need",
    "indianContext": "why this works well in India"
  }
]

Focus on:
• DIY alternatives with local materials
• Kitchen waste utilization
• Free resources (cow dung, neem leaves, etc.)
• Community sharing/swapping
• Seasonal buying strategies
• Traditional Indian methods

Return only valid JSON array, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final parsed = jsonDecode(cleanText);
      if (parsed is List) {
        return parsed.map((item) => Map<String, dynamic>.from(item)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Calculate sustainability score
  static Future<Map<String, dynamic>> getSustainabilityScore({
    required double gardenSize,
    required double carbonSaved,
    required double waterSaved,
    required int plasticAvoided,
    required int biodiversityCount,
  }) async {
    try {
      final model = await _getModel();

      final prompt =
          '''
Calculate sustainability score for this garden:

Metrics:
• Garden Size: $gardenSize sq ft
• CO₂ Saved: $carbonSaved kg/year
• Water Saved: $waterSaved gallons/year
• Plastic Avoided: $plasticAvoided lbs/year
• Insect Species: $biodiversityCount

Provide sustainability analysis in JSON format:
{
  "overallScore": "score out of 100",
  "rating": "excellent/good/fair/poor",
  "breakdown": {
    "carbonScore": "score/25",
    "waterScore": "score/25",
    "wasteScore": "score/25",
    "biodiversityScore": "score/25"
  },
  "strengths": ["strength1", "strength2"],
  "weaknesses": ["weakness1", "weakness2"],
  "improvements": [
    {
      "area": "what to improve",
      "currentScore": "current points",
      "potentialScore": "possible points",
      "actions": ["action1", "action2"]
    }
  ],
  "certifications": "eligible for any green certifications?",
  "communityRanking": "how you compare to Indian community gardens",
  "environmentalImpact": "quantified annual impact",
  "recommendations": ["tip1", "tip2", "tip3"]
}

Use Indian standards and context. Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final parsed = jsonDecode(cleanText);
      return Map<String, dynamic>.from(parsed);
    } catch (e) {
      return {
        'error': 'Unable to calculate score: $e',
        'overallScore': 'Unavailable',
      };
    }
  }

  /// Ask general garden analytics question
  static Future<String> askQuestion({
    required String question,
    Map<String, dynamic>? context,
  }) async {
    try {
      final model = await _getModel();

      final contextInfo = context != null
          ? 'Current Garden Context: ${context.entries.map((e) => '${e.key}: ${e.value}').join(', ')}'
          : '';

      final prompt =
          '''
You are a garden analytics expert for Indian gardeners. Answer this question:

Question: $question
$contextInfo

Provide detailed, practical answer with:
• Clear explanations
• Step-by-step guidance
• Indian context and INR pricing
• Examples from Indian climate/seasons
• DIY options when applicable
• Local product recommendations
• Cost-benefit analysis

Use emojis and structure with headings. Keep it actionable and motivating.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Unable to answer question';
    } catch (e) {
      return 'Error: Unable to get answer. Please check your connection.';
    }
  }

  /// Get smart expense categorization suggestions
  static Future<String> suggestExpenseCategory({
    required String description,
  }) async {
    try {
      final model = await _getModel();

      final prompt =
          '''
Categorize this garden expense: "$description"

Return only ONE of these categories:
Seeds, Tools, Soil, Fertilizer, Other

Just return the category name, nothing else.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final category = response.text?.trim() ?? 'Other';

      // Validate category
      const validCategories = ['Seeds', 'Tools', 'Soil', 'Fertilizer', 'Other'];
      return validCategories.contains(category) ? category : 'Other';
    } catch (e) {
      return 'Other';
    }
  }

  /// Get personalized garden investment plan
  static Future<Map<String, dynamic>> getInvestmentPlan({
    required double monthlyBudget,
    required double gardenSize,
    required String experience,
  }) async {
    try {
      final model = await _getModel();

      final prompt =
          '''
Create personalized garden investment plan:

Budget: ₹$monthlyBudget/month
Garden Size: $gardenSize sq ft
Experience: $experience

Provide investment plan in JSON format:
{
  "monthlyAllocation": {
    "seeds": "amount in INR",
    "soil": "amount in INR",
    "tools": "amount in INR",
    "fertilizer": "amount in INR",
    "other": "amount in INR"
  },
  "firstMonthEssentials": [
    {
      "item": "what to buy",
      "cost": "price in INR",
      "priority": "high/medium/low",
      "reason": "why needed"
    }
  ],
  "yearlyPlan": {
    "quarter1": "investment focus",
    "quarter2": "investment focus",
    "quarter3": "investment focus",
    "quarter4": "investment focus"
  },
  "expectedReturns": "realistic harvest value timeline",
  "riskMitigation": ["strategy1", "strategy2"],
  "scalingPath": "how to grow garden over time"
}

Use Indian context and realistic INR pricing. Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final parsed = jsonDecode(cleanText);
      return Map<String, dynamic>.from(parsed);
    } catch (e) {
      return {'error': 'Unable to create plan: $e', 'monthlyAllocation': {}};
    }
  }
}
