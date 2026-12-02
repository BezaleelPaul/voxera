import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';
import '../providers/room_provider.dart';
import '../services/speech_service.dart';

class BharatTracksScreen extends ConsumerStatefulWidget {
  const BharatTracksScreen({super.key});

  @override
  ConsumerState<BharatTracksScreen> createState() => _BharatTracksScreenState();
}

class _BharatTracksScreenState extends ConsumerState<BharatTracksScreen> {
  final TextEditingController _voiceCtrl = TextEditingController();
  final SpeechRecognitionService _speech = SpeechRecognitionService();
  List<Map<String, dynamic>> _tracks = _fallbackTracks;
  int _selectedIdx = 0;
  bool _isProcessing = false;
  bool _isListening = false;
  bool? _engineOnline;
  bool _checkingEngine = false;
  String? _micNotice;
  Map<String, dynamic>? _result;

  static final List<Map<String, dynamic>> _fallbackTracks = [
    {
      'id': 'civic',
      'number': '01',
      'title': 'Civic Services',
      'subtitle': 'Voice-based grievance filing',
      'unlocks': "Public services for people who can't fill a form",
      'city': 'Bengaluru',
      'languages': 'Kannada + English',
      'source_language': 'kn',
      'color_hex': '#F0D7FF',
      'sample_voice': 'Um, ನನಗೆ ನೀರು ಬೇಕು, basically water supply problem in ward 12',
    },
    {
      'id': 'healthcare',
      'number': '02',
      'title': 'Healthcare',
      'subtitle': 'Symptom intake in regional languages',
      'unlocks': 'Care for patients who think in their mother tongue',
      'city': 'Madurai',
      'languages': 'Tamil + English',
      'source_language': 'ta',
      'color_hex': '#FFD6F4',
      'sample_voice': 'Uh, எனக்கு வலிக்கிறது, hospital where?',
    },
    {
      'id': 'education',
      'number': '03',
      'title': 'Education',
      'subtitle': "Spoken quizzes in a student's own language",
      'unlocks': 'Learning for first-generation students',
      'city': 'Patna',
      'languages': 'Hindi / Bhojpuri + English',
      'source_language': 'hi',
      'color_hex': '#E3ECFF',
      'sample_voice': 'Matlab, मुझे समझ नहीं आ रहा है, please speak slowly',
    },
    {
      'id': 'small_business',
      'number': '04',
      'title': 'Small Business',
      'subtitle': 'Voice bookkeeping for shopkeepers',
      'unlocks': "Digital tools for India's kirana stores",
      'city': 'Indore',
      'languages': 'Hindi + English',
      'source_language': 'hi',
      'color_hex': '#FFE2BF',
      'sample_voice': 'Arre, Ramesh ko 250 rupay udhaar likh do, UPI payment?',
    },
    {
      'id': 'everyday_access',
      'number': '05',
      'title': 'Everyday Access',
      'subtitle': 'Hands-free apps for older users',
      'unlocks': 'Independence for elders and people with disabilities',
      'city': 'Kolkata',
      'languages': 'Bengali + English',
      'source_language': 'bn',
      'color_hex': '#D6F0E0',
      'sample_voice': 'Um, আমার সাহায্য প্রয়োজন, please call a doctor',
    },
  ];

  @override
  void initState() {
    super.initState();
    _voiceCtrl.text = _tracks[0]['sample_voice'];
    _loadTracks();
  }

  @override
  void dispose() {
    _speech.stopListening();
    _voiceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTracks() async {
    if (mounted) setState(() => _checkingEngine = true);
    try {
      final fetched = await ref.read(apiServiceProvider).getBharatTracks();
      if (fetched.isNotEmpty && mounted) {
        setState(() {
          _tracks = fetched;
          _voiceCtrl.text = _tracks[_selectedIdx]['sample_voice'] ?? '';
          _engineOnline = true;
          _checkingEngine = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _engineOnline = false;
          _checkingEngine = false;
        });
      }
    }
  }

  Color _trackColor(int idx) {
    const palette = [
      AppTheme.trackCivic,
      AppTheme.trackHealthcare,
      AppTheme.trackEducation,
      AppTheme.trackBusiness,
      AppTheme.trackAccess,
    ];
    return palette[idx % palette.length];
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stopListening();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    final available = await _speech.initialize(onError: _handleMicError);
    if (!available) {
      if (mounted) {
        setState(() {
          _isListening = false;
          _micNotice =
              'Microphone recognition is unavailable in this browser. The sample transcript below is ready — edit it and tap Run.';
        });
      }
      return;
    }

    try {
      final language = (_tracks[_selectedIdx]['source_language'] ?? 'kn').toString();
      await _speech.startListening(
        languageCode: language,
        onResult: (words, isFinal) {
          if (!mounted) return;
          setState(() {
            _voiceCtrl.text = words;
            _voiceCtrl.selection = TextSelection.collapsed(offset: words.length);
            _isListening = !isFinal && _speech.isListening;
            _micNotice = null;
          });
        },
        onError: _handleMicError,
      );
      if (mounted) setState(() => _isListening = _speech.isListening);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isListening = false;
          _micNotice =
              'Could not start the microphone. Check browser permission, or use the editable sample transcript below.';
        });
      }
    }
  }

  void _handleMicError(String message) {
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _micNotice =
          'Microphone error: $message. You can still edit the sample transcript below and tap Run.';
    });
  }

  Future<void> _speakTranslation() async {
    final translation = _result?['translation'] as Map<String, dynamic>?;
    final text = translation?['translated_text']?.toString().trim() ?? '';
    if (text.isEmpty) return;
    final language = ref.read(profileProvider).preferredLanguage;
    try {
      // Use the shared TTS service so the live Render backend's neural voices
      // are used (with the local browser/device voice only as a fallback).
      await ref.read(ttsServiceProvider).speak(text, language: language);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Speech playback is unavailable on this device.')),
        );
      }
    }
  }

  Future<void> _processVoice() async {
    final text = _voiceCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _isProcessing = true);
    final track = _tracks[_selectedIdx];
    final targetLang = ref.read(profileProvider).preferredLanguage;
    try {
      final res = await ref.read(apiServiceProvider).processVoiceFlow(
        rawVoiceText: text,
        trackId: track['id'],
        sourceLanguage: track['source_language'] ?? 'hi',
        targetLanguage: targetLang,
      );
      if (mounted) {
        setState(() {
          _result = res;
          _isProcessing = false;
          _engineOnline = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _engineOnline = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voice engine unavailable: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _tracks[_selectedIdx];

    return Scaffold(
      appBar: AppBar(
        title: const Text('VOXERA · Voice-first India'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Editorial Hero Banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'COMMUNICATE BEYOND LANGUAGE',
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Speak naturally. Be understood.',
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Kannada ↔ English • Voice-first • Accessible communication',
                    style: TextStyle(color: Color(0xFFFFD6F4), fontSize: 12),
                  ),
                ],
              ),
            ),
            if (_checkingEngine || _engineOnline == false) ...[
              const SizedBox(height: 12),
              _EngineStatusBanner(
                checking: _checkingEngine,
                onRetry: _loadTracks,
              ),
            ],
            if (_micNotice != null) ...[
              const SizedBox(height: 12),
              _MicNoticeBanner(
                message: _micNotice!,
                onDismiss: () => setState(() => _micNotice = null),
              ),
            ],
            const SizedBox(height: 16),

            // 5 Bharat Cities & Tracks Carousel
            SizedBox(
              height: 148,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _tracks.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  final t = _tracks[idx];
                  final isSel = idx == _selectedIdx;
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedIdx = idx;
                        _voiceCtrl.text = t['sample_voice'] ?? '';
                        _result = null;
                      });
                    },
                    child: Container(
                      width: 185,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _trackColor(idx),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSel ? AppTheme.primaryTeal : Colors.black12,
                          width: isSel ? 2.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${t['number']} · ${t['city']}',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.inkMuted),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t['title'] ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.inkDark),
                          ),
                          const Spacer(),
                          Text(
                            t['languages'] ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: AppTheme.primaryTeal, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Selected Track Brief
            Card(
              color: AppTheme.surfaceCream2,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Track ${selected['number']} · ${selected['title']} (${selected['city']})',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text('e.g. ${selected['subtitle']}', style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(
                      'Unlocks: ${selected['unlocks']}',
                      style: const TextStyle(fontSize: 12, color: AppTheme.primaryTeal, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing ? null : _toggleListening,
                    icon: Icon(_isListening ? Icons.stop_circle_outlined : Icons.mic),
                    label: Text(_isListening ? 'Stop listening' : 'Speak naturally'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isListening ? Colors.red.shade700 : AppTheme.primaryTeal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                if (_isListening) ...[
                  const SizedBox(width: 10),
                  Semantics(
                    liveRegion: true,
                    child: Text('Listening…', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Microphone is optional. The sample transcript below is ready — edit it and tap Run.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppTheme.inkMuted),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _voiceCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText:
                    'Transcript · sample loaded — edit or speak, then run',
                hintText: 'Speak or type naturally in your language...',
              ),
            ),
            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: _isProcessing ? null : _processVoice,
              icon: _isProcessing
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.graphic_eq),
              label: const Text('Run Wispr Voice Flow & Extract Action'),
            ),

            if (_result != null) ...[
              const SizedBox(height: 18),
              _buildResultCard(_result!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(Map<String, dynamic> res) {
    final translation = res['translation'] as Map<String, dynamic>? ?? {};
    final outcome = res['structured_outcome'] as Map<String, dynamic>? ?? {};
    final fillers = (res['removed_fillers'] as List<dynamic>? ?? []).join(', ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (res['filler_removed'] == true)
                  Chip(
                    avatar: const Icon(Icons.auto_fix_high, size: 16, color: AppTheme.primaryTeal),
                    label: Text('Filler removed ($fillers)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    backgroundColor: AppTheme.trackAccess,
                  ),
                const Spacer(),
                Text(
                  translation['translation_tier']?.toString() ?? '',
                  style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Cleaned Voice: "${res['cleaned_text']}"',
              style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: AppTheme.inkMuted),
            ),
            const Divider(height: 20),
            Text(
              translation['translated_text']?.toString() ?? '',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: (translation['translated_text']?.toString().isNotEmpty ?? false)
                  ? _speakTranslation
                  : null,
              icon: const Icon(Icons.volume_up),
              label: const Text('Play translated response'),
            ),
            if ((translation['transliteration'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Pronounce: ${translation['transliteration']}',
                style: const TextStyle(color: AppTheme.primaryTeal, fontWeight: FontWeight.w600),
              ),
            ],
            const Divider(height: 20),
            const Text('Structured Bharat Action:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 6),
            ...outcome.entries.where((e) => e.key != 'disclaimer').map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text('• ${e.key}: ${e.value}', style: const TextStyle(fontSize: 13)),
            )),
            if ((outcome['disclaimer'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  outcome['disclaimer'].toString(),
                  style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EngineStatusBanner extends StatelessWidget {
  const _EngineStatusBanner({required this.checking, required this.onRetry});

  final bool checking;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8C56A)),
      ),
      child: Row(
        children: [
          Icon(
            checking ? Icons.sync_rounded : Icons.cloud_off_rounded,
            size: 18,
            color: const Color(0xFF8A5A00),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              checking
                  ? 'Connecting to the voice engine…'
                  : 'Voice engine is waking. The sample transcript still works locally.',
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFF6B4700),
                height: 1.35,
              ),
            ),
          ),
          if (!checking)
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}

class _MicNoticeBanner extends StatelessWidget {
  const _MicNoticeBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8C56A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.mic_off_rounded,
            size: 18,
            color: Color(0xFF8A5A00),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFF6B4700),
                height: 1.35,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
            color: const Color(0xFF8A5A00),
          ),
        ],
      ),
    );
  }
}
