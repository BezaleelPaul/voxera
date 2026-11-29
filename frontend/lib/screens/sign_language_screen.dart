import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/isl_phrase.dart';
import '../providers/room_provider.dart';

class SignLanguageScreen extends ConsumerStatefulWidget {
  const SignLanguageScreen({super.key});

  @override
  ConsumerState<SignLanguageScreen> createState() => _SignLanguageScreenState();
}

class _SignLanguageScreenState extends ConsumerState<SignLanguageScreen> {
  List<ISLPhrase> _phrases = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadPhrases();
  }

  Future<void> _loadPhrases() async {
    setState(() => _isLoading = true);
    final api = ref.read(apiServiceProvider);
    try {
      final list = await api.getISLPhrases(query: _searchQuery);
      setState(() {
        _phrases = list;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  void _showPhraseDetail(ISLPhrase phrase) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Chip(label: Text(phrase.category), backgroundColor: AppTheme.primaryTeal.withValues(alpha: 0.1)),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 12),
              Text(phrase.titleEn, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              Text(
                phrase.titleHi.isNotEmpty
                    ? '${phrase.titleKn}  •  ${phrase.titleHi}'
                    : phrase.titleKn,
                style: const TextStyle(fontSize: 16, color: Color(0xFF4A4A43)),
              ),
              const SizedBox(height: 20),

              // Visual Sign Demonstration Simulation Frame
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.sign_language, size: 72, color: AppTheme.accentAmber),
                    const SizedBox(height: 12),
                    Text(
                      'Verified ISL Gesture: ${phrase.id.toUpperCase()}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text('Official Indian Sign Language Standard', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              const Text('Gesture Movement Instruction:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 6),
              Text(phrase.description, style: const TextStyle(fontSize: 14, height: 1.4)),
              if (phrase.gestureSteps.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...phrase.gestureSteps.asMap().entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${entry.key + 1}. ', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryTeal)),
                      Expanded(child: Text(entry.value, style: const TextStyle(fontSize: 13))),
                    ],
                  ),
                )),
              ],
              const SizedBox(height: 24),

              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Send to room
                    await ref.read(roomProvider.notifier).sendMessage(
                      rawContent: phrase.titleEn,
                      sourceLanguage: 'en',
                      sourceModality: 'sign_language',
                    );
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Shared ISL Phrase "${phrase.titleEn}" to room!')),
                      );
                    }
                  },
                  icon: const Icon(Icons.send),
                  label: const Text('Send Sign Phrase to Conversation Room'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Indian Sign Language (ISL) Library')),
      body: Column(
        children: [
          // Information Notice
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.amber.shade50,
            child: Row(
              children: [
                Icon(Icons.verified, color: Colors.amber.shade800, size: 24),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Curated library of verified ISL phrases designed in collaboration with the Deaf community. Alphabet gestures alone are not substituted for language.',
                    style: TextStyle(fontSize: 12, height: 1.3),
                  ),
                ),
              ],
            ),
          ),

          // Search Field
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search sign phrases (e.g. water, help, hospital)...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onChanged: (val) {
                _searchQuery = val;
                _loadPhrases();
              },
            ),
          ),

          // Phrases List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _phrases.isEmpty
                    ? const Center(child: Text('No verified sign phrases found.'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _phrases.length,
                        itemBuilder: (context, i) {
                          final phrase = _phrases[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryTeal.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.sign_language, color: AppTheme.primaryTeal),
                              ),
                              title: Text(phrase.titleEn, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(phrase.titleKn),
                              trailing: const Icon(Icons.play_circle_outline, color: AppTheme.primaryTeal, size: 30),
                              onTap: () => _showPhraseDetail(phrase),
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
