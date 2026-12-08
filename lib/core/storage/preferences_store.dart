import 'package:shared_preferences/shared_preferences.dart';

/// Non-sensitive application preferences. Authentication tokens never belong
/// in SharedPreferences.
class PreferencesStore {
  static const _instanceKey = 'instance_url';
  static const _onboardingKey = 'onboarding_complete';

  Future<String?> readInstanceUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_instanceKey);
  }

  Future<void> writeInstanceUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_instanceKey, url);
  }

  Future<bool> readOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  Future<void> writeOnboardingComplete(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, value);
  }

  Future<void> clearInstance() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_instanceKey);
    await prefs.remove(_onboardingKey);
  }
}
