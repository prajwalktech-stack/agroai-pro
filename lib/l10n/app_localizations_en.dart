// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'AgroAI Pro';

  @override
  String get tabHome => 'Home';

  @override
  String get tabAssistant => 'AI Assistant';

  @override
  String get tabMarketplace => 'Marketplace';

  @override
  String get tabAnalytics => 'Analytics';

  @override
  String get tabCommunity => 'Community';

  @override
  String get tabKnowledge => 'Knowledge Hub';

  @override
  String get tabProfile => 'Profile';

  @override
  String get homeWelcome => 'Smart Farming for Modern Farmers';

  @override
  String get moduleUserProfiles => 'User Profiles & Farm Management';

  @override
  String get moduleAIDisease => 'AI Plant Disease Detection';

  @override
  String get moduleAICropAdvisory => 'AI Crop Advisory';

  @override
  String get moduleSoilHealth => 'Soil Health & Fertility';

  @override
  String get moduleWeather => 'Weather Intelligence';

  @override
  String get moduleDiary => 'Crop Diary & Task Manager';

  @override
  String get moduleAIGrowth => 'AI Crop Growth Dashboard';

  @override
  String get modulePestForecast => 'Pest & Disease Forecasting';

  @override
  String get moduleFarmAnalytics => 'Farm Analytics & Yield Prediction';

  @override
  String get moduleMarketplace => 'Marketplace & Supply Chain';

  @override
  String get moduleIrrigation => 'Smart Irrigation & IoT';

  @override
  String get moduleFinance => 'Finance & Insurance';

  @override
  String get moduleCommunity => 'Community & Expert Q&A';

  @override
  String get moduleGovtSchemes => 'Govt Schemes & Subsidies';

  @override
  String get moduleOffline => 'Offline Mode';

  @override
  String get moduleAIChatbot => 'AI Chatbot (AgroAI Assistant)';

  @override
  String get moduleSmartNotifications => 'Smart Notifications';

  @override
  String get moduleGardening => 'Gardening & Home Farming Assistant';

  @override
  String get moduleResearchEducation => 'AI Research & Education Hub';

  @override
  String get modulePlantKnowledge => 'Plant Knowledge, Uses & Market Hub';

  @override
  String get addressLabel => 'Address';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get stateLabel => 'State';

  @override
  String get districtLabel => 'District';

  @override
  String get cityLabel => 'City';

  @override
  String get pinCodeLabel => 'PIN code';

  @override
  String get detectAgain => 'Detect again';

  @override
  String get authPhoneSignInTitle => 'Phone Sign In';

  @override
  String get authEmailSignInTitle => 'Email Sign In';

  @override
  String get authEmailSignUpTitle => 'Email Sign Up';

  @override
  String get roleSelectTitle => 'Select Your Role';

  @override
  String get roleFarmerOption => 'Farmer';

  @override
  String get roleStudentResearcherOption => 'Student / Researcher';

  @override
  String get roleChipFarmer => 'Farmer';

  @override
  String get roleChipStudentResearcher => 'Student/Researcher';

  @override
  String get roleChangeButton => 'Change';

  @override
  String get roleFarmerDescription =>
      'Guided voice & speech assistance for easier use.';

  @override
  String get roleStudentDescription =>
      'Optimized for independent exploration. You can still turn Voice Assistant on later in Profile if you want audio help.';

  @override
  String get roleFarmerLine1 =>
      'Get AI-powered crop guidance and smart farming.';

  @override
  String get roleFarmerLine2 =>
      'Use voice commands for easy, hands-free farm support.';

  @override
  String get roleFarmerLine3 =>
      'Your AI farming partner for better yields and fewer risks.';

  @override
  String get roleFarmerLine4 =>
      'Smart tips, pest alerts, and market updates — powered by AI.';

  @override
  String get roleFarmerLine5 =>
      'Farming made simple with AI-driven voice assistance.';

  @override
  String get roleStudentLine1 =>
      'Unlock AI-powered agricultural insights for smarter research.';

  @override
  String get roleStudentLine2 =>
      'Explore data-driven farming solutions with advanced AI tools.';

  @override
  String get roleStudentLine3 =>
      'Leverage AgroAI Pro for cutting-edge agri research and innovation.';

  @override
  String get roleStudentLine4 =>
      'AI-driven knowledge hub for students and agricultural researchers.';

  @override
  String get roleStudentLine5 =>
      'Discover plant uses, market values, and research insights with AI.';

  @override
  String get roleFarmerEmoji1 => '🌾';

  @override
  String get roleFarmerEmoji2 => '🎙️';

  @override
  String get roleFarmerEmoji3 => '🤖';

  @override
  String get roleFarmerEmoji4 => '🐞';

  @override
  String get roleFarmerEmoji5 => '🧑‍🌾';

  @override
  String get roleStudentEmoji1 => '🔬';

  @override
  String get roleStudentEmoji2 => '📊';

  @override
  String get roleStudentEmoji3 => '💡';

  @override
  String get roleStudentEmoji4 => '📚';

  @override
  String get roleStudentEmoji5 => '🌱';

  @override
  String get roleContinueButton => 'Continue';

  @override
  String get profileRoleLabel => 'User Role';

  @override
  String get profileChangeRole => 'Change Role';

  @override
  String get fieldDrawTitle => 'Draw your field';

  @override
  String fieldDrawAddPoints(int count) {
    return 'Tap on the map to add corners ($count points)';
  }

  @override
  String get fieldDrawRefine =>
      'Tap more points to refine. Field size updates automatically.';

  @override
  String get fieldTooLarge => 'Field too large. Please draw a smaller area.';

  @override
  String get fieldSelfIntersect => 'Polygon self-intersects. Undo last points.';

  @override
  String get fieldCreatedCongrats => 'Congratulations 🎉';

  @override
  String get fieldCreatedMessage =>
      'You created a field. You can now add a crop to unlock personalized insights.';

  @override
  String get goToField => 'Go to your field';

  @override
  String get renameField => 'Rename field';

  @override
  String get deleteField => 'Delete field';

  @override
  String get deleteFieldConfirm =>
      'Are you sure you want to delete this field?';

  @override
  String get addCrop => 'Add crop';

  @override
  String get changeCrop => 'Change';

  @override
  String get removeCrop => 'Remove';

  @override
  String get fieldDetailTitle => 'My field';

  @override
  String get cropLabel => 'Crop';

  @override
  String get nutrientQuantities => 'Nutrient quantities';

  @override
  String get seeInFertilizerCalculator => 'See in fertilizer calculator';

  @override
  String get fertilizerPlan => 'Fertilizer plan';

  @override
  String get undo => 'Undo';

  @override
  String get createField => 'Create field';

  @override
  String get sprayAdvisory => 'Spraying time';

  @override
  String get advisoryRefresh => 'Refresh advisory';

  @override
  String get optimal => 'Optimal';

  @override
  String get moderate => 'Moderate';

  @override
  String get unfavourable => 'Unfavourable';

  @override
  String advisoryLastUpdated(String time) {
    return 'Last updated $time';
  }

  @override
  String get authCreateAccountHeading => 'Create your Account';

  @override
  String get authWelcomeHeading => 'Welcome to AgroAI Pro';

  @override
  String get authSignInSubtitleFarm => 'Sign in to manage your farm';

  @override
  String get authSignUpButton => 'Sign Up';

  @override
  String get authSignInButton => 'Sign In';

  @override
  String get authOtpSendButton => 'Send OTP';

  @override
  String get authOtpVerifyButton => 'Verify OTP';

  @override
  String get authGoogleNotConfigured => 'Google sign-in not configured';

  @override
  String get authSignInWithGoogle => 'Sign in with Google';

  @override
  String get authSignInWithPhone => 'Sign in with Phone';

  @override
  String get authSignInWithEmail => 'Sign in with Email';

  @override
  String get authToggleHaveAccount => 'Already have an account?  Sign In';

  @override
  String get authToggleNoAccount => 'Need an account?  Sign Up';

  @override
  String get authVoiceAssistantInfoTooltip => 'Voice Assistant Info';

  @override
  String get authPlayPhoneHelpTooltip => 'Play phone sign in help';

  @override
  String get roleGetStartedIntro =>
      'Choose how you want to get started with AgroAI Pro.';

  @override
  String get vaGetStartedTitle => 'Get Started';

  @override
  String get vaDoNotShowIntro => 'Do not show this introduction again';

  @override
  String get vaEnableNow => 'Enable now';

  @override
  String get vaPlayDemo => 'Play Demo';

  @override
  String get vaContinueToSignIn => 'Continue to Sign In';

  @override
  String get sloganFarmer1 => 'Smart Farming Made Simple with Your Voice.';

  @override
  String get sloganFarmerEmoji1 => '🎯';

  @override
  String get sloganFarmer2 => 'Speak, and AgroAI Pro will guide you.';

  @override
  String get sloganFarmerEmoji2 => '🗣️';

  @override
  String get sloganFarmer3 =>
      'Farming help at your fingertips — no typing needed.';

  @override
  String get sloganFarmerEmoji3 => '🤝';

  @override
  String get sloganFarmer4 =>
      'Your digital farming partner, just a voice away.';

  @override
  String get sloganFarmerEmoji4 => '🤖';

  @override
  String get sloganFarmer5 =>
      'Get AI-powered crop guidance, pest detection, weather forecasts, and connect with fellow farmers across India.';

  @override
  String get sloganFarmerEmoji5 => '🌐';

  @override
  String get sloganStudent1 =>
      'Explore agriculture with data, knowledge, and insights.';

  @override
  String get sloganStudentEmoji1 => '🔎';

  @override
  String get sloganStudent2 => 'For curious minds and future innovators.';

  @override
  String get sloganStudentEmoji2 => '💡';

  @override
  String get sloganStudent3 =>
      'Your research companion for smarter agriculture.';

  @override
  String get sloganStudentEmoji3 => '📚';

  @override
  String get sloganStudent4 => 'Discover, learn, and analyze with AgroAI Pro.';

  @override
  String get sloganStudentEmoji4 => '📈';

  @override
  String get sloganGardening1 => 'Grow fresh herbs and vegetables at home.';

  @override
  String get sloganGardeningEmoji1 => '🌱';

  @override
  String get sloganGardening2 => 'From kitchen garden to cooking pot.';

  @override
  String get sloganGardeningEmoji2 => '🥗';

  @override
  String get sloganGardening3 => 'Your AI companion for home farming.';

  @override
  String get sloganGardeningEmoji3 => '🤖';

  @override
  String get sloganGardening4 => 'Smart gardening tips for healthier plants.';

  @override
  String get sloganGardeningEmoji4 => '💡';

  @override
  String get sloganGardening5 =>
      'Perfect for balcony, terrace, and small spaces.';

  @override
  String get sloganGardeningEmoji5 => '🏡';

  @override
  String get roleGardeningLine1 => 'Watering schedules and care reminders';

  @override
  String get roleGardeningEmoji1 => '💧';

  @override
  String get roleGardeningLine2 => 'Plant health tracking and diagnosis';

  @override
  String get roleGardeningEmoji2 => '🌿';

  @override
  String get roleGardeningLine3 => 'Recipe-based planting suggestions';

  @override
  String get roleGardeningEmoji3 => '🍳';

  @override
  String get roleGardeningLine4 => 'Growing guides for kitchen herbs';

  @override
  String get roleGardeningEmoji4 => '📖';

  @override
  String get roleGardeningLine5 => 'Organic pest control methods';

  @override
  String get roleGardeningEmoji5 => '🐛';

  @override
  String get homeGardeningWelcome => 'Smart Home Gardening with AI Assistant';

  @override
  String get genericWelcomeApp => 'Welcome to AgroAI Pro';

  @override
  String get weatherTomorrow => 'tomorrow';

  @override
  String weatherUntil(String time) {
    return 'until $time';
  }

  @override
  String weatherUntilWithWeekday(String weekday, String time) {
    return 'until $weekday $time';
  }

  @override
  String get weatherRestOfDay => 'Rest of the day';

  @override
  String get weatherSunrise => 'Sunrise';

  @override
  String get weatherSunset => 'Sunset';

  @override
  String weatherRainNear(String time) {
    return 'Rain near $time';
  }

  @override
  String get weatherNoRainToday => 'No rain today';

  @override
  String get tooltipRefresh => 'Refresh';
}
