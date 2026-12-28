import 'app_localizations.dart';

// Extension providing additional convenience getters for parts of the UI that
// were added after the generated localizations. These act as safe fallbacks
// so callers can use AppLocalizations.of(context).<property> even if the
// generated abstract class doesn't declare them yet.
extension AppLocalizationsExtensions on AppLocalizations {
  String get editProfileTitle => 'Edit profile';

  String get editProfileButton => 'Edit Profile';

  String get saveButton => 'Save';

  String get cancelButton => 'Cancel';

  String get fullNameLabel => 'Full name';

  String get institutionLabel => 'Institution / University';

  String get fieldOfStudyLabel => 'Field of study';

  String get academicLevelLabel => 'Academic level';

  String get researchInterestsLabel => 'Research interests';

  String get communityLanguagesLabel => 'Community languages';

  String get enableResearchToolsLabel => 'Enable Research Tools';

  String get shareAnonymizedLabel =>
      'I agree to share anonymized research data for collaboration';

  // Weather UI fallbacks (until ARB is regenerated for all locales)
  String get weatherTomorrow => 'tomorrow';
  String weatherUntil({required String time}) => 'until $time';
  String weatherUntilWithWeekday({
    required String weekday,
    required String time,
  }) => 'until $weekday $time';
  String get weatherRestOfDay => 'Rest of the day';
  String get weatherSunrise => 'Sunrise';
  String get weatherSunset => 'Sunset';
  String weatherRainNear({required String time}) => 'Rain near $time';
  String get weatherNoRainToday => 'No rain today';
  String get tooltipRefresh => 'Refresh';
}
