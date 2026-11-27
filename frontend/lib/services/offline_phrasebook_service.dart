import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

/// Offline-first phrasebook cache for low-connectivity regions in India.
/// Syncs `/api/v1/translate/phrasebook/{lang}` into SharedPreferences and
/// serves instant local lookups when the network is unavailable.
class OfflinePhrasebookService {
  static const String _prefix = 'voxera_phrasebook_';
  final ApiService _api;

  OfflinePhrasebookService(this._api);

  Future<List<Map<String, dynamic>>> syncLanguage(String langCode) async {
    try {
      final data = await _api.getOfflinePhrasebook(langCode);
      final entries = (data['entries'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (entries.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('$_prefix$langCode', jsonEncode(entries));
      }
      return entries;
    } catch (_) {
      return getCachedPhrasebook(langCode);
    }
  }

  Future<List<Map<String, dynamic>>> getCachedPhrasebook(String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$langCode');
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>?> lookupOffline(String query, String targetLang) async {
    final entries = await getCachedPhrasebook(targetLang);
    final q = query.trim().toLowerCase();
    for (final entry in entries) {
      final en = (entry['english'] ?? '').toString().toLowerCase();
      final native = (entry['native_text'] ?? '').toString().toLowerCase();
      final translit = (entry['transliteration'] ?? '').toString().toLowerCase();
      if (q == en || q == native || q == translit) {
        return entry;
      }
    }
    return null;
  }
}
