import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';
import '../providers/room_provider.dart';
import '../widgets/voxera_ui.dart';

class AACPhraseItem {
  final String labelEn;
  final String labelKn;
  final IconData icon;
  final String symbolKey;
  final Color color;

  AACPhraseItem({
    required this.labelEn,
    required this.labelKn,
    required this.icon,
    required this.symbolKey,
    required this.color,
  });
}

class AACBoardScreen extends ConsumerStatefulWidget {
  const AACBoardScreen({super.key});

  @override
  ConsumerState<AACBoardScreen> createState() => _AACBoardScreenState();
}

class _AACBoardScreenState extends ConsumerState<AACBoardScreen> {
  int _selectedCategoryIndex = 0;
  final List<AACPhraseItem> _constructedMessage = [];

  final List<String> _categories = [
    'Basic Needs',
    'Food & Water',
    'Health & Discomfort',
    'Emotions',
    'Questions',
    'Social',
    'Emergency',
  ];

  late final Map<int, List<AACPhraseItem>> _categoryItems;

  @override
  void initState() {
    super.initState();
    _categoryItems = {
      0: [
        AACPhraseItem(labelEn: 'I need', labelKn: 'ನನಗೆ ಬೇಕು', icon: Icons.pan_tool, symbolKey: 'need', color: Colors.blue),
        AACPhraseItem(labelEn: 'Water', labelKn: 'ನೀರು', icon: Icons.water_drop, symbolKey: 'water_drop', color: Colors.lightBlue),
        AACPhraseItem(labelEn: 'Washroom', labelKn: 'ಶೌಚಾಲಯ', icon: Icons.wc, symbolKey: 'washroom', color: Colors.cyan),
        AACPhraseItem(labelEn: 'Rest / Sleep', labelKn: 'ವಿಶ್ರಾಂತಿ', icon: Icons.bed, symbolKey: 'bed', color: Colors.indigo),
        AACPhraseItem(labelEn: 'Go Home', labelKn: 'ಮನೆ', icon: Icons.home, symbolKey: 'home', color: Colors.teal),
        AACPhraseItem(labelEn: 'Yes', labelKn: 'ಹೌದು', icon: Icons.check_circle, symbolKey: 'check_circle', color: Colors.green),
        AACPhraseItem(labelEn: 'No', labelKn: 'ಇಲ್ಲ', icon: Icons.cancel, symbolKey: 'cancel', color: Colors.red),
      ],
      1: [
        AACPhraseItem(labelEn: 'Food / Meals', labelKn: 'ಊಟ', icon: Icons.restaurant, symbolKey: 'restaurant', color: Colors.orange),
        AACPhraseItem(labelEn: 'Water', labelKn: 'ನೀರು', icon: Icons.water_drop, symbolKey: 'water_drop', color: Colors.blue),
        AACPhraseItem(labelEn: 'Hungry', labelKn: 'ಹಸಿವು', icon: Icons.fastfood, symbolKey: 'hungry', color: Colors.amber),
        AACPhraseItem(labelEn: 'Thirsty', labelKn: 'ಬಾಯಾರಿಕೆ', icon: Icons.local_drink, symbolKey: 'thirsty', color: Colors.lightBlue),
        AACPhraseItem(labelEn: 'Tea / Coffee', labelKn: 'ಚಹಾ / ಕಾಫಿ', icon: Icons.coffee, symbolKey: 'coffee', color: Colors.brown),
      ],
      2: [
        AACPhraseItem(labelEn: 'Pain / Hurts', labelKn: 'ನೋವು', icon: Icons.healing, symbolKey: 'healing', color: Colors.deepOrange),
        AACPhraseItem(labelEn: 'Doctor', labelKn: 'ವೈದ್ಯರು', icon: Icons.medical_services, symbolKey: 'medical_services', color: Colors.red),
        AACPhraseItem(labelEn: 'Medicine', labelKn: 'ಔಷಧ', icon: Icons.medication, symbolKey: 'medication', color: Colors.purple),
        AACPhraseItem(labelEn: 'Cold', labelKn: 'ಚಳಿ', icon: Icons.ac_unit, symbolKey: 'cold', color: Colors.blueGrey),
        AACPhraseItem(labelEn: 'Hot', labelKn: 'ಬಿಸಿ', icon: Icons.whatshot, symbolKey: 'hot', color: Colors.orange),
        AACPhraseItem(labelEn: 'Dizzy / Tired', labelKn: 'ದಣಿವು', icon: Icons.sick, symbolKey: 'tired', color: Colors.brown),
      ],
      3: [
        AACPhraseItem(labelEn: 'Happy', labelKn: 'ಸಂತೋಷ', icon: Icons.sentiment_very_satisfied, symbolKey: 'happy', color: Colors.green),
        AACPhraseItem(labelEn: 'Sad', labelKn: 'ದುಃಖ', icon: Icons.sentiment_dissatisfied, symbolKey: 'sad', color: Colors.blue),
        AACPhraseItem(labelEn: 'Scared / Anxious', labelKn: 'ಭಯ', icon: Icons.sentiment_very_dissatisfied, symbolKey: 'scared', color: Colors.purple),
        AACPhraseItem(labelEn: 'Angry', labelKn: 'ಕೋಪ', icon: Icons.mood_bad, symbolKey: 'angry', color: Colors.red),
        AACPhraseItem(labelEn: 'Comfortable', labelKn: 'ಆರಾಮ', icon: Icons.sentiment_satisfied, symbolKey: 'comfortable', color: Colors.teal),
      ],
      4: [
        AACPhraseItem(labelEn: 'Where?', labelKn: 'ಎಲ್ಲಿ?', icon: Icons.place, symbolKey: 'where', color: Colors.indigo),
        AACPhraseItem(labelEn: 'When?', labelKn: 'ಯಾವಾಗ?', icon: Icons.schedule, symbolKey: 'when', color: Colors.deepPurple),
        AACPhraseItem(labelEn: 'Who?', labelKn: 'ಯಾರು?', icon: Icons.person_search, symbolKey: 'who', color: Colors.cyan),
        AACPhraseItem(labelEn: 'What is this?', labelKn: 'ಇದು ಏನು?', icon: Icons.help_outline, symbolKey: 'what', color: Colors.amber),
      ],
      5: [
        AACPhraseItem(labelEn: 'Hello / Namaste', labelKn: 'ನಮಸ್ಕಾರ', icon: Icons.waving_hand, symbolKey: 'waving_hand', color: Colors.teal),
        AACPhraseItem(labelEn: 'Thank you', labelKn: 'ಧನ್ಯವಾದಗಳು', icon: Icons.favorite, symbolKey: 'favorite', color: Colors.pink),
        AACPhraseItem(labelEn: 'Please', labelKn: 'ದಯವಿಟ್ಟು', icon: Icons.volunteer_activism, symbolKey: 'please', color: Colors.blue),
        AACPhraseItem(labelEn: 'How are you?', labelKn: 'ನೀವು ಹೇಗಿದ್ದೀರಿ?', icon: Icons.chat_bubble_outline, symbolKey: 'how_are_you', color: Colors.indigo),
      ],
      6: [
        AACPhraseItem(labelEn: 'EMERGENCY HELP', labelKn: 'ತುರ್ತು ಸಹಾಯ', icon: Icons.warning, symbolKey: 'warning', color: Colors.red.shade900),
        AACPhraseItem(labelEn: 'Call Ambulance', labelKn: 'ಆಂಬ್ಯುಲೆನ್ಸ್ ಕರೆಯಿರಿ', icon: Icons.emergency, symbolKey: 'ambulance', color: Colors.red),
        AACPhraseItem(labelEn: 'Call Family', labelKn: 'ಕುಟುಂಬವನ್ನು ಕರೆಯಿರಿ', icon: Icons.contact_phone, symbolKey: 'family', color: Colors.deepOrange),
      ],
    };
  }

  void _addSymbol(AACPhraseItem item) {
    setState(() => _constructedMessage.add(item));
    ref.read(ttsServiceProvider).speak(item.labelEn);
  }

  void _loadQuickPhrase(String enPhrase, List<String> symbolKeys) {
    _constructedMessage.clear();
    for (final key in symbolKeys) {
      for (final list in _categoryItems.values) {
        final found = list.where((x) => x.symbolKey == key);
        if (found.isNotEmpty) {
          _constructedMessage.add(found.first);
          break;
        }
      }
    }
    setState(() {});
    ref.read(ttsServiceProvider).speak(enPhrase);
  }

  void _clearMessage() {
    setState(() => _constructedMessage.clear());
  }

  void _speakSentence() {
    if (_constructedMessage.isEmpty) return;
    final sentence = _constructedMessage.map((e) => e.labelEn).join(' ');
    ref.read(ttsServiceProvider).speak(sentence);
  }

  Future<void> _confirmAndSend() async {
    if (_constructedMessage.isEmpty) return;
    final sentence = _constructedMessage.map((e) => e.labelEn).join(' ');
    final symbols = _constructedMessage.map((e) => e.symbolKey).toList();

    await ref.read(roomProvider.notifier).sendMessage(
          rawContent: sentence,
          sourceLanguage: 'en',
          sourceModality: 'aac',
          aacSymbols: symbols,
        );

    ref.read(ttsServiceProvider).speak(sentence);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.primaryTeal,
          content: Text('Broadcasting AAC: "$sentence"'),
        ),
      );
      _clearMessage();
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final hc = profile.highContrast;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentItems = _categoryItems[_selectedCategoryIndex] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('AAC Symbol Board'),
        actions: [
          IconButton(
            icon: const Icon(Icons.alt_route_rounded),
            tooltip: 'Switch Scanning Access',
            onPressed: () => context.push('/alternative-access'),
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Sentence Composer Strip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: VoxeraSurfaceCard(
              highContrast: hc,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const VoxeraModalityBadge(modality: 'aac', compact: true),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Sentence Composer',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                      ),
                      if (_constructedMessage.isNotEmpty)
                        TextButton.icon(
                          onPressed: _clearMessage,
                          icon: const Icon(Icons.backspace_outlined, size: 16),
                          label: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    constraints: const BoxConstraints(minHeight: 54),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0A1714) : AppTheme.surfaceWarm,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? AppTheme.primaryTeal.withValues(alpha: 0.3) : const Color(0xFFD5D4BE),
                      ),
                    ),
                    child: _constructedMessage.isEmpty
                        ? Center(
                            child: Text(
                              'Tap symbols below to build a spoken sentence...',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isDark ? Colors.white54 : AppTheme.inkMuted,
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: List.generate(_constructedMessage.length, (i) {
                                final item = _constructedMessage[i];
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Chip(
                                    avatar: Icon(item.icon, size: 16, color: item.color),
                                    label: Text(item.labelEn, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                    onDeleted: () => setState(() => _constructedMessage.removeAt(i)),
                                  ),
                                );
                              }),
                            ),
                          ),
                  ),
                  if (_constructedMessage.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _speakSentence,
                            icon: const Icon(Icons.volume_up_rounded, size: 18),
                            label: const Text('Speak Now'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _confirmAndSend,
                            icon: const Icon(Icons.send_rounded, size: 18),
                            label: const Text('Send to Room'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 2. Quick Everyday Phrases
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ActionChip(
                  avatar: const Icon(Icons.water_drop_rounded, size: 15, color: Colors.blue),
                  label: const Text('I need water', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  onPressed: () => _loadQuickPhrase('I need water', ['need', 'water_drop']),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.medical_services_rounded, size: 15, color: Colors.red),
                  label: const Text('Need Doctor', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  onPressed: () => _loadQuickPhrase('I need Doctor', ['need', 'medical_services']),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.favorite_rounded, size: 15, color: Colors.pink),
                  label: const Text('Thank you', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  onPressed: () => _loadQuickPhrase('Thank you', ['favorite']),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 3. Category Filter Strip
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final selected = _selectedCategoryIndex == index;
                return ChoiceChip(
                  selected: selected,
                  label: Text(
                    _categories[index],
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: selected ? Colors.white : null,
                    ),
                  ),
                  selectedColor: AppTheme.primaryTeal,
                  onSelected: (_) => setState(() => _selectedCategoryIndex = index),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // 4. Symbol Grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: currentItems.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.25,
              ),
              itemBuilder: (context, index) {
                final item = currentItems[index];
                return VoxeraSurfaceCard(
                  highContrast: hc,
                  padding: const EdgeInsets.all(14),
                  borderRadius: 18,
                  onTap: () => _addSymbol(item),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: item.color.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(item.icon, size: 30, color: item.color),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.labelEn,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.labelKn,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark ? Colors.white60 : AppTheme.inkMuted,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: (40 * index).ms, duration: 220.ms).scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1));
              },
            ),
          ),
        ],
      ),
    );
  }
}
