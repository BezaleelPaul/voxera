import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:math';
import '../core/constants/app_constants.dart';
import '../models/communication_profile.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize in main()');
});

class ProfileNotifier extends Notifier<CommunicationProfile> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  CommunicationProfile build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString('voxera_profile');
    if (raw != null) {
      try {
        return CommunicationProfile.fromJson(jsonDecode(raw));
      } catch (_) {}
    }
    final randomId = 'user_${Random().nextInt(999999)}';
    return CommunicationProfile(
      userId: randomId,
      displayName: 'Participant',
      preferredLanguage: 'en',
      inputMethod: 'speech',
      outputMethod: 'speech_and_text',
      textScale: 1.0,
      highContrast: false,
      scanningSpeedMs: 1500,
    );
  }

  void updateProfile(CommunicationProfile updated) {
    state = updated;
    _prefs.setString('voxera_profile', jsonEncode(updated.toJson()));
  }

  void setLanguage(String lang) {
    // Select first dialect default
    final langInfo = AppConstants.allIndianLanguages[lang];
    final defaultDialect = (langInfo?['dialects'] as List<String>?)?.first ?? 'Standard';
    updateProfile(state.copyWith(preferredLanguage: lang, preferredDialect: defaultDialect));
  }

  void setDialect(String dialect) {
    updateProfile(state.copyWith(preferredDialect: dialect));
  }

  void setOutputLanguages(List<String> languages) {
    if (languages.isEmpty) return;
    updateProfile(state.copyWith(outputLanguages: List<String>.from(languages)));
  }

  void setInputMethod(String method) {
    updateProfile(state.copyWith(inputMethod: method));
  }

  void setOutputMethod(String method) {
    updateProfile(state.copyWith(outputMethod: method));
  }

  void setHighContrast(bool enabled) {
    updateProfile(state.copyWith(highContrast: enabled));
  }

  void setTextScale(double scale) {
    updateProfile(state.copyWith(textScale: scale));
  }

  void setScanningSpeed(int speedMs) {
    updateProfile(state.copyWith(scanningSpeedMs: speedMs));
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, CommunicationProfile>(ProfileNotifier.new);
