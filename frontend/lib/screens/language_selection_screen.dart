import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';

class LanguageSelectionScreen extends ConsumerStatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  ConsumerState<LanguageSelectionScreen> createState() => _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends ConsumerState<LanguageSelectionScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final allLangs = AppConstants.allIndianLanguages.entries.toList();

    final filtered = allLangs.where((entry) {
      final name = (entry.value['name'] as String).toLowerCase();
      final native = (entry.value['native'] as String).toLowerCase();
      final region = (entry.value['region'] as String).toLowerCase();
      final q = _searchQuery.toLowerCase();
      return name.contains(q) || native.contains(q) || region.contains(q);
    }).toList();

    final currentLangInfo = AppConstants.allIndianLanguages[profile.preferredLanguage];
    final availableDialects = (currentLangInfo?['dialects'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? ['Standard'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('All 22 Languages of India'),
      ),
      body: Column(
        children: [
          // Header Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primaryTeal.withOpacity(0.12), AppTheme.accentAmber.withOpacity(0.08)],
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.translate, color: AppTheme.primaryTeal, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'India Language & Dialect Network',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        'Select from all 22 official languages + regional spoken dialects.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF4A4A43)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Search Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search language, script, or state (e.g. Kannada, Tamil, Bihar)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _searchQuery = ''))
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
            ),
          ),

          // Active Selection & Regional Dialect Bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primaryTeal.withOpacity(0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.primaryTeal.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Selected: ${currentLangInfo?['native']} (${currentLangInfo?['name']})',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.primaryTeal),
                    ),
                    const Icon(Icons.check_circle, color: AppTheme.primaryTeal, size: 20),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Regional Dialect: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    Expanded(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: availableDialects.contains(profile.preferredDialect)
                            ? profile.preferredDialect
                            : availableDialects.first,
                        underline: const SizedBox(),
                        style: const TextStyle(color: Colors.black87, fontSize: 12, fontWeight: FontWeight.bold),
                        items: availableDialects.map((d) {
                          return DropdownMenuItem<String>(
                            value: d,
                            child: Text(d, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            ref.read(profileProvider.notifier).setDialect(val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // 22 Languages Grid List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              itemCount: filtered.length,
              itemBuilder: (context, i) {
                final entry = filtered[i];
                final code = entry.key;
                final info = entry.value;
                final isSelected = profile.preferredLanguage == code;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () {
                      ref.read(profileProvider.notifier).setLanguage(code);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryTeal.withOpacity(0.12)
                            : Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? AppTheme.primaryTeal : Colors.grey.shade200,
                          width: isSelected ? 2.2 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.primaryTeal : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                info['native']!.isNotEmpty ? info['native']![0] : 'A',
                                style: TextStyle(
                                  color: isSelected ? Colors.white : AppTheme.primaryTeal,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      info['native']!,
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '(${info['name']!})',
                                      style: const TextStyle(fontSize: 14, color: Color(0xFF4A4A43)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Region: ${info['region']}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.radio_button_checked, color: AppTheme.primaryTeal)
                          else
                            const Icon(Icons.radio_button_off, color: Color(0xFF4A4A43)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Bottom Continue Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () => context.go('/profile-setup'),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Confirm Language & Dialect'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
