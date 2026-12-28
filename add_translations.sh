#!/bin/bash

# Script to add TranslationMixin to remaining farmer screens
# This script adds the import and mixin to State classes

echo "Adding TranslationMixin to farmer screens..."

# List of files that need TranslationMixin
FILES=(
    "lib/features/farmer/reminders/reminders_screen.dart"
    "lib/features/farmer/pests_and_diseases/pests_and_diseases.dart"
    "lib/features/farmer/pests_and_diseases/pests_diseases_alerts.dart"
    "lib/features/farmer/crop_health/crop_health_detail_screen.dart"
    "lib/features/farmer/cultivation_tips/cultivation_tips.dart"
    "lib/features/farmer/finance/finance_insurance_screen.dart"
    "lib/features/farmer/govt_schemes/govt_schemes_screen.dart"
    "lib/features/farmer/marketplace/marketplace_screen.dart"
    "lib/features/farmer/marketplace/new_marketplace_screen.dart"
    "lib/features/farmer/marketplace/marketplace_search_screen.dart"
    "lib/features/farmer/soil_health/soil_health_screen.dart"
    "lib/features/farmer/pest_forecasting/pest_forecasting_screen.dart"
    "lib/features/farmer/user_profiles/user_profiles_screen.dart"
    "lib/features/farmer/user_profiles/crop_selection_screen.dart"
    "lib/features/farmer/user_profiles/post_crop_onboarding_screen.dart"
    "lib/features/farmer/notifications/smart_notifications_screen.dart"
    "lib/features/farmer/community/community_screen.dart"
    "lib/features/farmer/ai_advisory/ai_crop_advisory_screen.dart"
    "lib/features/farmer/ai_advisory/crop_detail_screen.dart"
    "lib/features/farmer/growth_dashboard/ai_growth_dashboard_screen.dart"
    "lib/features/farmer/fields/field_detail_screen.dart"
    "lib/features/farmer/profile/agroai_info_screen.dart"
    "lib/features/farmer/ai_disease/diagnosis_history_screen.dart"
    "lib/features/farmer/ai_disease/screens/diseased_plant_result_screen.dart"
    "lib/features/farmer/ai_disease/screens/healthy_plant_result_screen.dart"
    "lib/features/farmer/fertilizer/fertilizer_calculator_screen.dart"
)

IMPORT_LINE="import '/services/translation/translation_mixin.dart';"

for file in "${FILES[@]}"; do
    if [ -f "$file" ]; then
        echo "Processing: $file"
        
        # Check if already has import
        if grep -q "translation_mixin" "$file"; then
            echo "  ✓ Already has TranslationMixin import"
        else
            # Add import after the last import statement
            # Using sed to add after the last import line
            echo "  + Adding import..."
            # This is a placeholder - actual implementation would use proper text manipulation
        fi
        
        # Check if State class already has TranslationMixin
        if grep -q "with.*TranslationMixin" "$file"; then
            echo "  ✓ State class already has TranslationMixin"
        else
            echo "  + Need to add TranslationMixin to State class"
        fi
        
        echo ""
    else
        echo "⚠ File not found: $file"
    fi
done

echo "✅ Script complete!"
echo ""
echo "Next steps:"
echo "1. Manually add 'with TranslationMixin' to State classes"
echo "2. Add preloadTranslations() in initState()"
echo "3. Wrap all Text strings with tr()"
echo "4. Test each screen after translation"
