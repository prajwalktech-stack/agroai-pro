import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_kn.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('kn'),
    Locale('ta'),
    Locale('te'),
  ];

  /// Application title
  ///
  /// In en, this message translates to:
  /// **'AgroAI Pro'**
  String get appTitle;

  /// Bottom nav: Home tab
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// Bottom nav: AI Assistant tab
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get tabAssistant;

  /// Bottom nav: Marketplace tab
  ///
  /// In en, this message translates to:
  /// **'Marketplace'**
  String get tabMarketplace;

  /// Bottom nav: Analytics tab
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get tabAnalytics;

  /// Bottom nav: Community tab
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get tabCommunity;

  /// Bottom nav: Knowledge tab
  ///
  /// In en, this message translates to:
  /// **'Knowledge Hub'**
  String get tabKnowledge;

  /// Bottom nav: Profile tab
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// Welcome text on home screen
  ///
  /// In en, this message translates to:
  /// **'Smart Farming for Modern Farmers'**
  String get homeWelcome;

  /// Module card: user profiles
  ///
  /// In en, this message translates to:
  /// **'User Profiles & Farm Management'**
  String get moduleUserProfiles;

  /// Module card: AI disease detection
  ///
  /// In en, this message translates to:
  /// **'AI Plant Disease Detection'**
  String get moduleAIDisease;

  /// Module card: AI crop advisory
  ///
  /// In en, this message translates to:
  /// **'AI Crop Advisory'**
  String get moduleAICropAdvisory;

  /// Module card: Soil health
  ///
  /// In en, this message translates to:
  /// **'Soil Health & Fertility'**
  String get moduleSoilHealth;

  /// Module card: Weather intelligence
  ///
  /// In en, this message translates to:
  /// **'Weather Intelligence'**
  String get moduleWeather;

  /// Module card: Crop diary
  ///
  /// In en, this message translates to:
  /// **'Crop Diary & Task Manager'**
  String get moduleDiary;

  /// Module card: AI growth dashboard
  ///
  /// In en, this message translates to:
  /// **'AI Crop Growth Dashboard'**
  String get moduleAIGrowth;

  /// Module card: Pest forecast
  ///
  /// In en, this message translates to:
  /// **'Pest & Disease Forecasting'**
  String get modulePestForecast;

  /// Module card: Farm analytics
  ///
  /// In en, this message translates to:
  /// **'Farm Analytics & Yield Prediction'**
  String get moduleFarmAnalytics;

  /// Module card: Marketplace
  ///
  /// In en, this message translates to:
  /// **'Marketplace & Supply Chain'**
  String get moduleMarketplace;

  /// Module card: Smart irrigation
  ///
  /// In en, this message translates to:
  /// **'Smart Irrigation & IoT'**
  String get moduleIrrigation;

  /// Module card: Finance & insurance
  ///
  /// In en, this message translates to:
  /// **'Finance & Insurance'**
  String get moduleFinance;

  /// Module card: Community & Q&A
  ///
  /// In en, this message translates to:
  /// **'Community & Expert Q&A'**
  String get moduleCommunity;

  /// Module card: Government schemes
  ///
  /// In en, this message translates to:
  /// **'Govt Schemes & Subsidies'**
  String get moduleGovtSchemes;

  /// Module card: Offline mode
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get moduleOffline;

  /// Module card: AI chatbot
  ///
  /// In en, this message translates to:
  /// **'AI Chatbot (AgroAI Assistant)'**
  String get moduleAIChatbot;

  /// Module card: Smart notifications
  ///
  /// In en, this message translates to:
  /// **'Smart Notifications'**
  String get moduleSmartNotifications;

  /// Module card: Gardening assistant
  ///
  /// In en, this message translates to:
  /// **'Gardening & Home Farming Assistant'**
  String get moduleGardening;

  /// Module card: Research & education
  ///
  /// In en, this message translates to:
  /// **'AI Research & Education Hub'**
  String get moduleResearchEducation;

  /// Module card: Plant knowledge hub
  ///
  /// In en, this message translates to:
  /// **'Plant Knowledge, Uses & Market Hub'**
  String get modulePlantKnowledge;

  /// Profile/address form section heading
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressLabel;

  /// Button to auto-fill location
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useMyLocation;

  /// State field label
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get stateLabel;

  /// District field label
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get districtLabel;

  /// City field label
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get cityLabel;

  /// PIN code field label
  ///
  /// In en, this message translates to:
  /// **'PIN code'**
  String get pinCodeLabel;

  /// Retry geolocation button label
  ///
  /// In en, this message translates to:
  /// **'Detect again'**
  String get detectAgain;

  /// Auth screen title for phone sign in
  ///
  /// In en, this message translates to:
  /// **'Phone Sign In'**
  String get authPhoneSignInTitle;

  /// Auth screen title for email sign in
  ///
  /// In en, this message translates to:
  /// **'Email Sign In'**
  String get authEmailSignInTitle;

  /// Auth screen title for email registration
  ///
  /// In en, this message translates to:
  /// **'Email Sign Up'**
  String get authEmailSignUpTitle;

  /// Title for role selection screen
  ///
  /// In en, this message translates to:
  /// **'Select Your Role'**
  String get roleSelectTitle;

  /// Role option: Farmer
  ///
  /// In en, this message translates to:
  /// **'Farmer'**
  String get roleFarmerOption;

  /// Role option: Student or Researcher
  ///
  /// In en, this message translates to:
  /// **'Student / Researcher'**
  String get roleStudentResearcherOption;

  /// Chip label shown in profile for farmer role
  ///
  /// In en, this message translates to:
  /// **'Farmer'**
  String get roleChipFarmer;

  /// Chip label shown in profile for student/researcher role
  ///
  /// In en, this message translates to:
  /// **'Student/Researcher'**
  String get roleChipStudentResearcher;

  /// Button text to change current role
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get roleChangeButton;

  /// Description under farmer option
  ///
  /// In en, this message translates to:
  /// **'Guided voice & speech assistance for easier use.'**
  String get roleFarmerDescription;

  /// Description under student/researcher option
  ///
  /// In en, this message translates to:
  /// **'Optimized for independent exploration. You can still turn Voice Assistant on later in Profile if you want audio help.'**
  String get roleStudentDescription;

  /// Farmer card dynamic line 1
  ///
  /// In en, this message translates to:
  /// **'Get AI-powered crop guidance and smart farming.'**
  String get roleFarmerLine1;

  /// Farmer card dynamic line 2
  ///
  /// In en, this message translates to:
  /// **'Use voice commands for easy, hands-free farm support.'**
  String get roleFarmerLine2;

  /// Farmer card dynamic line 3
  ///
  /// In en, this message translates to:
  /// **'Your AI farming partner for better yields and fewer risks.'**
  String get roleFarmerLine3;

  /// Farmer card dynamic line 4
  ///
  /// In en, this message translates to:
  /// **'Smart tips, pest alerts, and market updates — powered by AI.'**
  String get roleFarmerLine4;

  /// Farmer card dynamic line 5
  ///
  /// In en, this message translates to:
  /// **'Farming made simple with AI-driven voice assistance.'**
  String get roleFarmerLine5;

  /// Student card dynamic line 1
  ///
  /// In en, this message translates to:
  /// **'Unlock AI-powered agricultural insights for smarter research.'**
  String get roleStudentLine1;

  /// Student card dynamic line 2
  ///
  /// In en, this message translates to:
  /// **'Explore data-driven farming solutions with advanced AI tools.'**
  String get roleStudentLine2;

  /// Student card dynamic line 3
  ///
  /// In en, this message translates to:
  /// **'Leverage AgroAI Pro for cutting-edge agri research and innovation.'**
  String get roleStudentLine3;

  /// Student card dynamic line 4
  ///
  /// In en, this message translates to:
  /// **'AI-driven knowledge hub for students and agricultural researchers.'**
  String get roleStudentLine4;

  /// Student card dynamic line 5
  ///
  /// In en, this message translates to:
  /// **'Discover plant uses, market values, and research insights with AI.'**
  String get roleStudentLine5;

  /// Farmer card emoji for line 1
  ///
  /// In en, this message translates to:
  /// **'🌾'**
  String get roleFarmerEmoji1;

  /// Farmer card emoji for line 2
  ///
  /// In en, this message translates to:
  /// **'🎙️'**
  String get roleFarmerEmoji2;

  /// Farmer card emoji for line 3
  ///
  /// In en, this message translates to:
  /// **'🤖'**
  String get roleFarmerEmoji3;

  /// Farmer card emoji for line 4
  ///
  /// In en, this message translates to:
  /// **'🐞'**
  String get roleFarmerEmoji4;

  /// Farmer card emoji for line 5
  ///
  /// In en, this message translates to:
  /// **'🧑‍🌾'**
  String get roleFarmerEmoji5;

  /// Student card emoji for line 1
  ///
  /// In en, this message translates to:
  /// **'🔬'**
  String get roleStudentEmoji1;

  /// Student card emoji for line 2
  ///
  /// In en, this message translates to:
  /// **'📊'**
  String get roleStudentEmoji2;

  /// Student card emoji for line 3
  ///
  /// In en, this message translates to:
  /// **'💡'**
  String get roleStudentEmoji3;

  /// Student card emoji for line 4
  ///
  /// In en, this message translates to:
  /// **'📚'**
  String get roleStudentEmoji4;

  /// Student card emoji for line 5
  ///
  /// In en, this message translates to:
  /// **'🌱'**
  String get roleStudentEmoji5;

  /// Continue button label on role selection
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get roleContinueButton;

  /// Label for displaying user role in profile
  ///
  /// In en, this message translates to:
  /// **'User Role'**
  String get profileRoleLabel;

  /// Button to change stored role
  ///
  /// In en, this message translates to:
  /// **'Change Role'**
  String get profileChangeRole;

  /// Bottom panel title while drawing field
  ///
  /// In en, this message translates to:
  /// **'Draw your field'**
  String get fieldDrawTitle;

  /// Instruction when fewer than 3 points
  ///
  /// In en, this message translates to:
  /// **'Tap on the map to add corners ({count} points)'**
  String fieldDrawAddPoints(int count);

  /// Instruction once polygon valid
  ///
  /// In en, this message translates to:
  /// **'Tap more points to refine. Field size updates automatically.'**
  String get fieldDrawRefine;

  /// Validation error: field exceeds size limit
  ///
  /// In en, this message translates to:
  /// **'Field too large. Please draw a smaller area.'**
  String get fieldTooLarge;

  /// Validation error: self intersect
  ///
  /// In en, this message translates to:
  /// **'Polygon self-intersects. Undo last points.'**
  String get fieldSelfIntersect;

  /// Sheet title after creating field
  ///
  /// In en, this message translates to:
  /// **'Congratulations 🎉'**
  String get fieldCreatedCongrats;

  /// Sheet body after creating field
  ///
  /// In en, this message translates to:
  /// **'You created a field. You can now add a crop to unlock personalized insights.'**
  String get fieldCreatedMessage;

  /// Button to navigate to new field
  ///
  /// In en, this message translates to:
  /// **'Go to your field'**
  String get goToField;

  /// Dialog title to rename field
  ///
  /// In en, this message translates to:
  /// **'Rename field'**
  String get renameField;

  /// Dialog title to delete field
  ///
  /// In en, this message translates to:
  /// **'Delete field'**
  String get deleteField;

  /// Delete field confirmation body
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this field?'**
  String get deleteFieldConfirm;

  /// Add crop button
  ///
  /// In en, this message translates to:
  /// **'Add crop'**
  String get addCrop;

  /// Change crop button
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeCrop;

  /// Remove crop button
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeCrop;

  /// Title on field detail screen
  ///
  /// In en, this message translates to:
  /// **'My field'**
  String get fieldDetailTitle;

  /// Label for crop section header
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get cropLabel;

  /// Section title nutrient quantities
  ///
  /// In en, this message translates to:
  /// **'Nutrient quantities'**
  String get nutrientQuantities;

  /// Button linking to fertilizer calculator
  ///
  /// In en, this message translates to:
  /// **'See in fertilizer calculator'**
  String get seeInFertilizerCalculator;

  /// Section title fertilizer plan
  ///
  /// In en, this message translates to:
  /// **'Fertilizer plan'**
  String get fertilizerPlan;

  /// Undo last point
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Button label create field
  ///
  /// In en, this message translates to:
  /// **'Create field'**
  String get createField;

  /// Section title for spraying advisory
  ///
  /// In en, this message translates to:
  /// **'Spraying time'**
  String get sprayAdvisory;

  /// Button to refresh spray advisory
  ///
  /// In en, this message translates to:
  /// **'Refresh advisory'**
  String get advisoryRefresh;

  /// Advisory status optimal
  ///
  /// In en, this message translates to:
  /// **'Optimal'**
  String get optimal;

  /// Advisory status moderate
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get moderate;

  /// Advisory status unfavourable
  ///
  /// In en, this message translates to:
  /// **'Unfavourable'**
  String get unfavourable;

  /// Timestamp for advisory
  ///
  /// In en, this message translates to:
  /// **'Last updated {time}'**
  String advisoryLastUpdated(String time);

  /// Heading shown on sign up form
  ///
  /// In en, this message translates to:
  /// **'Create your Account'**
  String get authCreateAccountHeading;

  /// Heading shown on sign in form
  ///
  /// In en, this message translates to:
  /// **'Welcome to AgroAI Pro'**
  String get authWelcomeHeading;

  /// Subtitle under sign in heading
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage your farm'**
  String get authSignInSubtitleFarm;

  /// Sign up button label
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get authSignUpButton;

  /// Sign in button label
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignInButton;

  /// Button label to send OTP
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get authOtpSendButton;

  /// Button label to verify OTP
  ///
  /// In en, this message translates to:
  /// **'Verify OTP'**
  String get authOtpVerifyButton;

  /// Snackbar when Google sign in not set
  ///
  /// In en, this message translates to:
  /// **'Google sign-in not configured'**
  String get authGoogleNotConfigured;

  /// Google sign in button
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get authSignInWithGoogle;

  /// Switch to phone sign in
  ///
  /// In en, this message translates to:
  /// **'Sign in with Phone'**
  String get authSignInWithPhone;

  /// Switch to email sign in
  ///
  /// In en, this message translates to:
  /// **'Sign in with Email'**
  String get authSignInWithEmail;

  /// Toggle text to switch to sign in
  ///
  /// In en, this message translates to:
  /// **'Already have an account?  Sign In'**
  String get authToggleHaveAccount;

  /// Toggle text to switch to sign up
  ///
  /// In en, this message translates to:
  /// **'Need an account?  Sign Up'**
  String get authToggleNoAccount;

  /// Tooltip for voice assistant info icon
  ///
  /// In en, this message translates to:
  /// **'Voice Assistant Info'**
  String get authVoiceAssistantInfoTooltip;

  /// Tooltip to play phone sign in help audio
  ///
  /// In en, this message translates to:
  /// **'Play phone sign in help'**
  String get authPlayPhoneHelpTooltip;

  /// Intro paragraph on role selection
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to get started with AgroAI Pro.'**
  String get roleGetStartedIntro;

  /// Heading on voice assistant intro
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get vaGetStartedTitle;

  /// Checkbox label to skip intro
  ///
  /// In en, this message translates to:
  /// **'Do not show this introduction again'**
  String get vaDoNotShowIntro;

  /// Label beside enable switch
  ///
  /// In en, this message translates to:
  /// **'Enable now'**
  String get vaEnableNow;

  /// Label for play demo button
  ///
  /// In en, this message translates to:
  /// **'Play Demo'**
  String get vaPlayDemo;

  /// Label for continue button to sign in
  ///
  /// In en, this message translates to:
  /// **'Continue to Sign In'**
  String get vaContinueToSignIn;

  /// Farmer slogan line 1
  ///
  /// In en, this message translates to:
  /// **'Smart Farming Made Simple with Your Voice.'**
  String get sloganFarmer1;

  /// Emoji for farmer slogan 1
  ///
  /// In en, this message translates to:
  /// **'🎯'**
  String get sloganFarmerEmoji1;

  /// Farmer slogan line 2
  ///
  /// In en, this message translates to:
  /// **'Speak, and AgroAI Pro will guide you.'**
  String get sloganFarmer2;

  /// Emoji for farmer slogan 2
  ///
  /// In en, this message translates to:
  /// **'🗣️'**
  String get sloganFarmerEmoji2;

  /// Farmer slogan line 3
  ///
  /// In en, this message translates to:
  /// **'Farming help at your fingertips — no typing needed.'**
  String get sloganFarmer3;

  /// Emoji for farmer slogan 3
  ///
  /// In en, this message translates to:
  /// **'🤝'**
  String get sloganFarmerEmoji3;

  /// Farmer slogan line 4
  ///
  /// In en, this message translates to:
  /// **'Your digital farming partner, just a voice away.'**
  String get sloganFarmer4;

  /// Emoji for farmer slogan 4
  ///
  /// In en, this message translates to:
  /// **'🤖'**
  String get sloganFarmerEmoji4;

  /// Farmer slogan line 5 (detailed)
  ///
  /// In en, this message translates to:
  /// **'Get AI-powered crop guidance, pest detection, weather forecasts, and connect with fellow farmers across India.'**
  String get sloganFarmer5;

  /// Emoji for farmer slogan 5
  ///
  /// In en, this message translates to:
  /// **'🌐'**
  String get sloganFarmerEmoji5;

  /// Student/Researcher slogan line 1
  ///
  /// In en, this message translates to:
  /// **'Explore agriculture with data, knowledge, and insights.'**
  String get sloganStudent1;

  /// Emoji for student slogan 1
  ///
  /// In en, this message translates to:
  /// **'🔎'**
  String get sloganStudentEmoji1;

  /// Student/Researcher slogan line 2
  ///
  /// In en, this message translates to:
  /// **'For curious minds and future innovators.'**
  String get sloganStudent2;

  /// Emoji for student slogan 2
  ///
  /// In en, this message translates to:
  /// **'💡'**
  String get sloganStudentEmoji2;

  /// Student/Researcher slogan line 3
  ///
  /// In en, this message translates to:
  /// **'Your research companion for smarter agriculture.'**
  String get sloganStudent3;

  /// Emoji for student slogan 3
  ///
  /// In en, this message translates to:
  /// **'📚'**
  String get sloganStudentEmoji3;

  /// Student/Researcher slogan line 4
  ///
  /// In en, this message translates to:
  /// **'Discover, learn, and analyze with AgroAI Pro.'**
  String get sloganStudent4;

  /// Emoji for student slogan 4
  ///
  /// In en, this message translates to:
  /// **'📈'**
  String get sloganStudentEmoji4;

  /// Home Gardening slogan line 1
  ///
  /// In en, this message translates to:
  /// **'Grow fresh herbs and vegetables at home.'**
  String get sloganGardening1;

  /// Emoji for gardening slogan 1
  ///
  /// In en, this message translates to:
  /// **'🌱'**
  String get sloganGardeningEmoji1;

  /// Home Gardening slogan line 2
  ///
  /// In en, this message translates to:
  /// **'From kitchen garden to cooking pot.'**
  String get sloganGardening2;

  /// Emoji for gardening slogan 2
  ///
  /// In en, this message translates to:
  /// **'🥗'**
  String get sloganGardeningEmoji2;

  /// Home Gardening slogan line 3
  ///
  /// In en, this message translates to:
  /// **'Your AI companion for home farming.'**
  String get sloganGardening3;

  /// Emoji for gardening slogan 3
  ///
  /// In en, this message translates to:
  /// **'🤖'**
  String get sloganGardeningEmoji3;

  /// Home Gardening slogan line 4
  ///
  /// In en, this message translates to:
  /// **'Smart gardening tips for healthier plants.'**
  String get sloganGardening4;

  /// Emoji for gardening slogan 4
  ///
  /// In en, this message translates to:
  /// **'💡'**
  String get sloganGardeningEmoji4;

  /// Home Gardening slogan line 5
  ///
  /// In en, this message translates to:
  /// **'Perfect for balcony, terrace, and small spaces.'**
  String get sloganGardening5;

  /// Emoji for gardening slogan 5
  ///
  /// In en, this message translates to:
  /// **'🏡'**
  String get sloganGardeningEmoji5;

  /// Gardening role feature line 1
  ///
  /// In en, this message translates to:
  /// **'Watering schedules and care reminders'**
  String get roleGardeningLine1;

  /// Emoji for gardening role line 1
  ///
  /// In en, this message translates to:
  /// **'💧'**
  String get roleGardeningEmoji1;

  /// Gardening role feature line 2
  ///
  /// In en, this message translates to:
  /// **'Plant health tracking and diagnosis'**
  String get roleGardeningLine2;

  /// Emoji for gardening role line 2
  ///
  /// In en, this message translates to:
  /// **'🌿'**
  String get roleGardeningEmoji2;

  /// Gardening role feature line 3
  ///
  /// In en, this message translates to:
  /// **'Recipe-based planting suggestions'**
  String get roleGardeningLine3;

  /// Emoji for gardening role line 3
  ///
  /// In en, this message translates to:
  /// **'🍳'**
  String get roleGardeningEmoji3;

  /// Gardening role feature line 4
  ///
  /// In en, this message translates to:
  /// **'Growing guides for kitchen herbs'**
  String get roleGardeningLine4;

  /// Emoji for gardening role line 4
  ///
  /// In en, this message translates to:
  /// **'📖'**
  String get roleGardeningEmoji4;

  /// Gardening role feature line 5
  ///
  /// In en, this message translates to:
  /// **'Organic pest control methods'**
  String get roleGardeningLine5;

  /// Emoji for gardening role line 5
  ///
  /// In en, this message translates to:
  /// **'🐛'**
  String get roleGardeningEmoji5;

  /// Welcome heading for home gardening dashboard
  ///
  /// In en, this message translates to:
  /// **'Smart Home Gardening with AI Assistant'**
  String get homeGardeningWelcome;

  /// Generic welcome text
  ///
  /// In en, this message translates to:
  /// **'Welcome to AgroAI Pro'**
  String get genericWelcomeApp;

  /// Label for tomorrow in weather UI
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get weatherTomorrow;

  /// Label: until <time>
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String weatherUntil(String time);

  /// Label: until Fri 6 pm
  ///
  /// In en, this message translates to:
  /// **'until {weekday} {time}'**
  String weatherUntilWithWeekday(String weekday, String time);

  /// Label when status holds for rest of day
  ///
  /// In en, this message translates to:
  /// **'Rest of the day'**
  String get weatherRestOfDay;

  /// Sunrise label
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get weatherSunrise;

  /// Sunset label
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get weatherSunset;

  /// Rain near <time>
  ///
  /// In en, this message translates to:
  /// **'Rain near {time}'**
  String weatherRainNear(String time);

  /// No rain expected today
  ///
  /// In en, this message translates to:
  /// **'No rain today'**
  String get weatherNoRainToday;

  /// Generic refresh tooltip
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get tooltipRefresh;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'kn', 'ta', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'kn':
      return AppLocalizationsKn();
    case 'ta':
      return AppLocalizationsTa();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
