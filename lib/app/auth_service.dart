import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'local_store.dart';
import 'app_routes.dart';
import '../services/firebase_service.dart';

class AuthService {
  /// Clears local user state and navigates to the auth screen, removing
  /// all previous routes.
  static Future<void> signOut(BuildContext context) async {
    // Clear stored profile and role (best-effort)
    try {
      await LocalStore.clearProfile();
    } catch (_) {}
    try {
      await LocalStore.clearUserRole();
    } catch (_) {}
    try {
      await LocalStore.clearProfileSpokenFields();
    } catch (_) {}

    // Clear ALL student and researcher specific data
    try {
      final prefs = await SharedPreferences.getInstance();

      // Student profile data
      await prefs.remove('student_profile_name');
      await prefs.remove('student_profile_email_or_id');
      await prefs.remove('student_profile_country');
      await prefs.remove('student_profile_state');
      await prefs.remove('student_profile_city');
      await prefs.remove('student_profile_district');
      await prefs.remove('student_profile_institute');
      await prefs.remove('student_profile_university');
      await prefs.remove('student_profile_field_of_study');
      await prefs.remove('student_profile_academic_level');
      await prefs.remove('student_profile_research_interests');
      await prefs.remove('student_profile_community_langs');
      await prefs.remove('student_profile_enable_research_tools');
      await prefs.remove('student_profile_share_anonymized');
      await prefs.remove('student_profile_photo_path');
      await prefs.remove('student_profile_photo_thumb_path');

      // Researcher profile data
      await prefs.remove('researcher_profile_organization');
      await prefs.remove('researcher_profile_field');
      await prefs.remove('researcher_profile_website');
      await prefs.remove('researcher_profile_orcid');

      // Student dashboard data
      await prefs.remove('student_recent_papers.v1');
      await prefs.remove('student_saved_datasets.v1');
      await prefs.remove('student_experiments.v1');
      await prefs.remove('student_notifications.v1');
      await prefs.remove('student_research_challenges.v1');
      await prefs.remove('student_upcoming_events.v1');
      await prefs.remove('student_daily_insights.v1');
      await prefs.remove('student_theme_mode.v1');
      await prefs.remove('student_saved_workspace.v1');

      // Researcher dashboard data
      await prefs.remove('researcher_publications.v1');
      await prefs.remove('researcher_projects.v1');
      await prefs.remove('researcher_grants.v1');
      await prefs.remove('researcher_collaborations.v1');
      await prefs.remove('researcher_field_trials.v1');
      await prefs.remove('researcher_notifications.v1');
      await prefs.remove('researcher_conferences.v1');

      // Legacy student keys
      await prefs.remove('_student_name');
      await prefs.remove('student_name');
      await prefs.remove('_student_email');
      await prefs.remove('student_email');
      await prefs.remove('_student_photo');
      await prefs.remove('student_photo');
    } catch (_) {}

    // Also sign out from Firebase Auth if signed in.
    try {
      await FirebaseService.auth.signOut();
    } catch (_) {}

    if (!context.mounted) return;
    // After sign-out, send user to language selection so they can choose language
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.language, (r) => false);
  }
}
