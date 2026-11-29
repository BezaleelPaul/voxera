import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';
import '../providers/room_provider.dart';
import '../services/offline_phrasebook_service.dart';

class OfflinePhrasebookScreen extends ConsumerStatefulWidget {
  const OfflinePhrasebookScreen({super.key});

  @override
  ConsumerState<OfflinePhrasebookScreen> createState() => _OfflinePhrasebookScreenState();
}

class _OfflinePhrasebookScreenState extends ConsumerState<OfflinePhrasebookScreen> {
  String _selectedLang = 'kn';
  List<Map<String, dynamic>> _entries = [];
  bool _isLoading = true;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _selectedLang = ref.read(profileProvider).preferredLanguage;
    _loadPhrasebook();
  }

  Future<void> _loadPhrasebook() async {
    setState(() => _isLoading = true);
    final api = ref.read(apiServiceProvider);
    final service = OfflinePhrasebookService(api);
    final entries = await service.syncLanguage(_selectedLang);
    if (mounted) {
      setState(() {
        _entries = entries;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tts = ref.read(ttsServiceProvider);
    final filtered = _entries.where((e) {
      if (_filter.isEmpty) return true;
      final q = _filter.toLowerCase();
      return e['english'].toString().toLowerCase().contains(q) ||
          e['native_text'].toString().toLowerCase().contains(q) ||
          e['transliteration'].toString().toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('22-Language Offline Phrasebook'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sync Offline Cache',
            onPressed: _loadPhrasebook,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: AppConstants.allIndianLanguages.containsKey(_selectedLang)
                        ? _selectedLang
                        : 'kn',
                    decoration: const InputDecoration(
                      labelText: 'Target Language',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: AppConstants.indianLanguages.map((lang) {
                      return DropdownMenuItem(
                        value: lang.code,
                        child: Text(
                          '${lang.nameEnglish} (${lang.nameNative})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedLang = val);
                        _loadPhrasebook();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Search phrase...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _filter = v),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? const Center(child: Text('No cached phrases found. Connect once to sync.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final nativeText = item['native_text']?.toString() ?? '';
                          final translit = item['transliteration']?.toString() ?? '';
                          final english = item['english']?.toString() ?? '';
                          return Card(
                            child: ListTile(
                              title: Text(
                                nativeText,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (translit.isNotEmpty)
                                    Text(
                                      'Pronounce: $translit',
                                      style: const TextStyle(
                                        color: AppTheme.primaryTeal,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  Text(english),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.volume_up, color: AppTheme.primaryTeal),
                                onPressed: () => tts.speak(nativeText, language: _selectedLang),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
