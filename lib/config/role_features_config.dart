/// Role-based feature configuration
/// Defines which features are ACTUALLY CONNECTED and accessible for each role
///
/// This configuration is used by:
/// - Offline storage (to cache only relevant features)
/// - Feature availability checks
/// - Analytics and usage tracking
library;

class RoleFeatures {
  /// Farmer role connected features
  static const Map<String, FeatureConfig> farmerFeatures = {
    // Home Dashboard Features
    'home_dashboard': FeatureConfig(
      name: 'Home Dashboard',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.core,
    ),

    // AI & Assistant Features
    'ai_chatbot': FeatureConfig(
      name: 'AI Chatbot',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.aiAssistant,
      requiresInternet: true,
    ),
    'ai_disease_detection': FeatureConfig(
      name: 'AI Disease Detection',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.aiAssistant,
      requiresInternet: true,
    ),
    'voice_assistant': FeatureConfig(
      name: 'Voice Assistant',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.aiAssistant,
      requiresInternet: true,
    ),

    // Crop Management Features
    'crop_advisory': FeatureConfig(
      name: 'Crop Advisory',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.cropManagement,
      requiresInternet: false, // Database mode works offline
    ),
    'crop_selection': FeatureConfig(
      name: 'Crop Selection',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.cropManagement,
    ),
    'cultivation_tips': FeatureConfig(
      name: 'Cultivation Tips',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.cropManagement,
    ),
    'pests_and_diseases': FeatureConfig(
      name: 'Pests & Diseases',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.cropManagement,
    ),
    'pests_diseases_alerts': FeatureConfig(
      name: 'Pest & Disease Alerts',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.cropManagement,
    ),

    // Field Management Features
    'field_management': FeatureConfig(
      name: 'Field Management',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.fieldManagement,
      requiresInternet: false, // View offline, sync needs internet
    ),
    'add_field': FeatureConfig(
      name: 'Add Field',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.fieldManagement,
    ),
    'field_detail': FeatureConfig(
      name: 'Field Details',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.fieldManagement,
    ),
    'fertilizer_calculator': FeatureConfig(
      name: 'Fertilizer Calculator',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.fieldManagement,
    ),
    'profit_estimator': FeatureConfig(
      name: 'Field Profit Estimator',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.fieldManagement,
    ),

    // Analytics Features
    'growth_dashboard': FeatureConfig(
      name: 'AI Growth Dashboard',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.analytics,
      requiresInternet: true,
    ),
    'soil_health': FeatureConfig(
      name: 'Soil Health',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.analytics,
      requiresInternet: true,
    ),
    'pest_forecasting': FeatureConfig(
      name: 'Pest Forecasting',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.analytics,
      requiresInternet: true,
    ),
    'weather_intelligence': FeatureConfig(
      name: 'Weather Intelligence',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.analytics,
      requiresInternet: true,
    ),

    // Marketplace Features
    'marketplace': FeatureConfig(
      name: 'Marketplace',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.marketplace,
      requiresInternet: true,
    ),
    'agri_store': FeatureConfig(
      name: 'Agri Store',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.marketplace,
      requiresInternet: false, // Browse offline, order needs internet
    ),
    'finance_insurance': FeatureConfig(
      name: 'Finance & Insurance',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.marketplace,
    ),
    'govt_schemes': FeatureConfig(
      name: 'Government Schemes',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.marketplace,
    ),
    'market_map': FeatureConfig(
      name: 'Market Map',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.marketplace,
      requiresInternet: true,
    ),

    // Community Features
    'community': FeatureConfig(
      name: 'Community',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.community,
      requiresInternet: true,
    ),
    'smart_notifications': FeatureConfig(
      name: 'Smart Notifications',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.community,
    ),

    // Core Features
    'user_profiles': FeatureConfig(
      name: 'User Profiles',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.core,
    ),
    'video_library': FeatureConfig(
      name: 'Video Library',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.core,
      requiresInternet: true,
    ),
    'diagnosis_history': FeatureConfig(
      name: 'Diagnosis History',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.core,
    ),
  };

  /// Student/Researcher role connected features
  static const Map<String, FeatureConfig> studentFeatures = {
    // Core Features
    'home_dashboard': FeatureConfig(
      name: 'Home Dashboard',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.core,
    ),
    'student_profile': FeatureConfig(
      name: 'Student Profile',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.core,
    ),

    // AI Assistant Features
    'ai_chatbot': FeatureConfig(
      name: 'AI Chatbot',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.aiAssistant,
      requiresInternet: true,
    ),
    'plant_doctor': FeatureConfig(
      name: 'Plant Doctor',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.aiAssistant,
      requiresInternet: true,
    ),

    // Education Features
    'knowledge_hub': FeatureConfig(
      name: 'Knowledge Hub',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.education,
    ),
    'plant_encyclopedia': FeatureConfig(
      name: 'Plant Encyclopedia',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.education,
    ),
    'pest_disease_database': FeatureConfig(
      name: 'Pest & Disease Database',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.education,
    ),
    'student_quiz': FeatureConfig(
      name: 'Quiz Assessment',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.education,
    ),
    'student_calendar': FeatureConfig(
      name: 'Agricultural Calendar',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.education,
    ),
    'student_video_library': FeatureConfig(
      name: 'Video Library',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.education,
      requiresInternet: true,
    ),

    // Collaboration Features
    'community': FeatureConfig(
      name: 'Community',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.community,
      requiresInternet: true,
    ),
    'study_groups': FeatureConfig(
      name: 'Study Groups',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.community,
      requiresInternet: true,
    ),
    'expert_qa': FeatureConfig(
      name: 'Expert Q&A',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.community,
      requiresInternet: true,
    ),

    // Career Development Features
    'internships': FeatureConfig(
      name: 'Internships',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.education,
      requiresInternet: true,
    ),
    'scholarships': FeatureConfig(
      name: 'Scholarships',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.education,
      requiresInternet: true,
    ),
  };

  /// Home Gardening role connected features
  static const Map<String, FeatureConfig> gardeningFeatures = {
    // Core Features
    'home_dashboard': FeatureConfig(
      name: 'Home Dashboard',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.core,
    ),
    'gardening_profile': FeatureConfig(
      name: 'Gardening Profile',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.core,
    ),
    'all_features_hub': FeatureConfig(
      name: 'All Features Hub',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.core,
    ),

    // AI Assistant Features
    'ai_chatbot': FeatureConfig(
      name: 'AI Chatbot',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.aiAssistant,
      requiresInternet: true,
    ),
    'plant_doctor': FeatureConfig(
      name: 'Plant Doctor',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.aiAssistant,
      requiresInternet: true,
    ),

    // Garden Management Features
    'my_garden': FeatureConfig(
      name: 'My Garden',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.cropManagement,
    ),
    'watering_planner': FeatureConfig(
      name: 'Watering Planner',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.cropManagement,
    ),
    'smart_reminders': FeatureConfig(
      name: 'Smart Reminders',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.cropManagement,
    ),
    'garden_journal': FeatureConfig(
      name: 'Garden Journal',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.cropManagement,
    ),
    'harvest_manager': FeatureConfig(
      name: 'Harvest Manager',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.cropManagement,
    ),

    // Education Features
    'recipe_garden': FeatureConfig(
      name: 'Recipe Garden',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.education,
    ),
    'growing_guides': FeatureConfig(
      name: 'Growing Guides',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.education,
    ),
    'plant_library': FeatureConfig(
      name: 'Plant Library',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.education,
    ),
    'beginner_wizard': FeatureConfig(
      name: 'Beginner Guide',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.education,
    ),
    'gardening_crops_selection': FeatureConfig(
      name: 'Plant Selection',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.education,
    ),

    // Tools & Calculators
    'resource_calculator': FeatureConfig(
      name: 'Resource Calculator',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.analytics,
    ),
    'advanced_techniques': FeatureConfig(
      name: 'Advanced Techniques',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.education,
    ),
    'garden_analytics': FeatureConfig(
      name: 'Garden Analytics',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.analytics,
    ),

    // Marketplace Features
    'shopping_assistant': FeatureConfig(
      name: 'Shopping Assistant',
      offlineSupport: OfflineSupport.none,
      category: FeatureCategory.marketplace,
      requiresInternet: true,
    ),

    // Community Features
    'community': FeatureConfig(
      name: 'Garden Community',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.community,
      requiresInternet: true,
    ),
    'smart_notifications': FeatureConfig(
      name: 'Smart Notifications',
      offlineSupport: OfflineSupport.partial,
      category: FeatureCategory.community,
    ),

    // Other Features
    'offline_mode': FeatureConfig(
      name: 'Offline Mode',
      offlineSupport: OfflineSupport.full,
      category: FeatureCategory.core,
    ),
  };

  /// Get features for a specific role
  static Map<String, FeatureConfig> getFeaturesForRole(String role) {
    switch (role.toLowerCase()) {
      case 'farmer':
        return farmerFeatures;
      case 'student':
        return studentFeatures;
      case 'gardening':
        return gardeningFeatures;
      default:
        return farmerFeatures; // Default to farmer
    }
  }

  /// Get features that support offline mode for a role
  static Map<String, FeatureConfig> getOfflineFeaturesForRole(String role) {
    final features = getFeaturesForRole(role);
    return Map.fromEntries(
      features.entries.where(
        (entry) => entry.value.offlineSupport != OfflineSupport.none,
      ),
    );
  }

  /// Get features that work fully offline for a role
  static Map<String, FeatureConfig> getFullyOfflineFeaturesForRole(
    String role,
  ) {
    final features = getFeaturesForRole(role);
    return Map.fromEntries(
      features.entries.where(
        (entry) => entry.value.offlineSupport == OfflineSupport.full,
      ),
    );
  }

  /// Get features by category for a role
  static Map<String, FeatureConfig> getFeaturesByCategory(
    String role,
    FeatureCategory category,
  ) {
    final features = getFeaturesForRole(role);
    return Map.fromEntries(
      features.entries.where((entry) => entry.value.category == category),
    );
  }

  /// Check if a feature is available for a role
  static bool isFeatureAvailable(String role, String featureKey) {
    final features = getFeaturesForRole(role);
    return features.containsKey(featureKey);
  }

  /// Check if a feature supports offline mode
  static bool supportsOffline(String role, String featureKey) {
    final features = getFeaturesForRole(role);
    final feature = features[featureKey];
    return feature?.offlineSupport != OfflineSupport.none;
  }
}

/// Feature configuration
class FeatureConfig {
  final String name;
  final OfflineSupport offlineSupport;
  final FeatureCategory category;
  final bool requiresInternet;
  final String? description;

  const FeatureConfig({
    required this.name,
    required this.offlineSupport,
    required this.category,
    this.requiresInternet = false,
    this.description,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'offlineSupport': offlineSupport.name,
    'category': category.name,
    'requiresInternet': requiresInternet,
    'description': description,
  };

  factory FeatureConfig.fromJson(Map<String, dynamic> json) => FeatureConfig(
    name: json['name'] as String,
    offlineSupport: OfflineSupport.values.firstWhere(
      (e) => e.name == json['offlineSupport'],
      orElse: () => OfflineSupport.none,
    ),
    category: FeatureCategory.values.firstWhere(
      (e) => e.name == json['category'],
      orElse: () => FeatureCategory.core,
    ),
    requiresInternet: json['requiresInternet'] as bool? ?? false,
    description: json['description'] as String?,
  );
}

/// Offline support level
enum OfflineSupport {
  /// Feature works completely offline
  full,

  /// Feature has some offline functionality (e.g., view cached data)
  partial,

  /// Feature requires internet connection
  none,
}

/// Feature category
enum FeatureCategory {
  core,
  aiAssistant,
  cropManagement,
  fieldManagement,
  analytics,
  marketplace,
  community,
  education,
}
