import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';
import '../providers/room_provider.dart';
import '../services/speech_service.dart';
import '../widgets/voxera_ui.dart';

class VoiceTranslationHistoryItem {
  final String originalText;
  final String normalizedText;
  final String translatedText;
  final String sourceLang;
  final String targetLang;
  final String dialect;
  final String timestamp;

  VoiceTranslationHistoryItem({
    required this.originalText,
    required this.normalizedText,
    required this.translatedText,
    required this.sourceLang,
    required this.targetLang,
    required this.dialect,
    required this.timestamp,
  });
}

class PushToTalkScreen extends ConsumerStatefulWidget {
  const PushToTalkScreen({super.key});

  @override
  ConsumerState<PushToTalkScreen> createState() => _PushToTalkScreenState();
}

class _PushToTalkScreenState extends ConsumerState<PushToTalkScreen> {
  final SpeechRecognitionService _speech = SpeechRecognitionService();
  bool _isHolding = false;
  String _recognizedText = '';
  String _normalizedText = '';
  String _translatedText = '';
  bool _isTranslating = false;

  final List<VoiceTranslationHistoryItem> _history = [];

  String _speakingLang = 'kn';
  String _speakingDialect = 'North Karnataka (Hubli / Dharwad / Belagavi)';
  String _targetLang = 'en';

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _speakingLang = profile.preferredLanguage;
    _targetLang = _speakingLang == 'kn' ? 'en' : 'kn';
    if (profile.preferredDialect.isNotEmpty) {
      _speakingDialect = profile.preferredDialect;
    } else {
      _speakingDialect = _currentSpeakingLanguageObj.dialects.first;
    }

    _history.addAll([
      VoiceTranslationHistoryItem(
        originalText: 'ಏನ್ ಮಾಡಾಕತ್ತೀರಿ?',
        normalizedText: 'ಏನು ಮಾಡುತ್ತಿದ್ದೀರಿ?',
        translatedText: 'What are you doing?',
        sourceLang: 'kn',
        targetLang: 'en',
        dialect: 'North Karnataka (Hubli / Dharwad)',
        timestamp: 'Just now',
      ),
      VoiceTranslationHistoryItem(
        originalText: 'ನನಗೆ ನೀರು ಬೇಕು',
        normalizedText: '',
        translatedText: 'I need water',
        sourceLang: 'kn',
        targetLang: 'en',
        dialect: 'Standard Bangalore',
        timestamp: '2 min ago',
      ),
    ]);
  }

  IndianLanguage get _currentSpeakingLanguageObj {
    return AppConstants.indianLanguages.firstWhere(
      (l) => l.code == _speakingLang,
      orElse: () => AppConstants.indianLanguages.first,
    );
  }

  void _swapLanguages() {
    setState(() {
      final prev = _speakingLang;
      _speakingLang = _targetLang;
      _targetLang = prev;
      _speakingDialect = _currentSpeakingLanguageObj.dialects.first;
    });
  }

  void _onPressDown() async {
    setState(() {
      _isHolding = true;
      _recognizedText = 'Listening... Speak now';
      _normalizedText = '';
      _translatedText = '';
    });

    await _speech.startListening(
      languageCode: _speakingLang,
      onResult: (words, isFinal) {
        if (!mounted) return;
        setState(() => _recognizedText = words);
        if (isFinal) {
          _processTranslation(words);
        }
      },
    );
  }

  void _onPressUp() async {
    setState(() => _isHolding = false);
    await _speech.stopListening();
    if (_recognizedText.isNotEmpty && !_recognizedText.startsWith('Listening')) {
      _processTranslation(_recognizedText);
    }
  }

  void _setPreset(String text, {String? lang, String? dialect}) {
    if (lang != null) _speakingLang = lang;
    if (dialect != null) _speakingDialect = dialect;
    setState(() => _recognizedText = text);
    _processTranslation(text);
  }

  Future<void> _processTranslation(String text) async {
    if (text.isEmpty) return;
    setState(() => _isTranslating = true);

    final api = ref.read(apiServiceProvider);
    try {
      final normResult = await api.normalizeDialect(
        text: text,
        language: _speakingLang,
        dialect: _speakingDialect,
      );

      final normalized = normResult['normalized_text'] ?? text;
      final bool wasNormalized = normResult['applied'] == true;

      final res = await api.translate(
        text: normalized,
        sourceLang: _speakingLang,
        targetLang: _targetLang,
      );

      final resultTranslated = res['translated_text'] ?? '';

      if (!mounted) return;
      setState(() {
        _normalizedText = wasNormalized ? normalized : '';
        _translatedText = resultTranslated;
        _isTranslating = false;

        _history.insert(
          0,
          VoiceTranslationHistoryItem(
            originalText: text,
            normalizedText: _normalizedText,
            translatedText: resultTranslated,
            sourceLang: _speakingLang,
            targetLang: _targetLang,
            dialect: _speakingDialect,
            timestamp: 'Just now',
          ),
        );
      });

      if (_translatedText.isNotEmpty) {
        ref.read(ttsServiceProvider).speak(_translatedText, language: _targetLang);
      }
    } catch (_) {
      if (mounted) setState(() => _isTranslating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final hc = profile.highContrast;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialects = _currentSpeakingLanguageObj.dialects;
    if (!dialects.contains(_speakingDialect)) {
      _speakingDialect = dialects.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Push-to-Talk Voice Bridge'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VoxeraSurfaceCard(
              highContrast: hc,
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _speakingLang,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Speaking',
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: AppConstants.indianLanguages
                              .map((l) => DropdownMenuItem(value: l.code, child: Text('${l.nameEnglish} (${l.nameNative})', overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _speakingLang = v;
                              _speakingDialect = _currentSpeakingLanguageObj.dialects.first;
                            });
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: IconButton.filledTonal(
                          onPressed: _swapLanguages,
                          icon: const Icon(Icons.swap_horiz_rounded),
                          tooltip: 'Swap Languages',
                        ),
                      ),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _targetLang,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Target',
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: AppConstants.indianLanguages
                              .map((l) => DropdownMenuItem(value: l.code, child: Text('${l.nameEnglish} (${l.nameNative})', overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _targetLang = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _speakingDialect,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Regional Dialect',
                      prefixIcon: Icon(Icons.record_voice_over_rounded, size: 18),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: dialects
                        .map((d) => DropdownMenuItem(value: d, child: Text(d, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _speakingDialect = v);
                    },
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 280.ms),
            const SizedBox(height: 24),

            // Tactile Voice Orb
            Center(
              child: GestureDetector(
                onTapDown: (_) => _onPressDown(),
                onTapUp: (_) => _onPressUp(),
                onTapCancel: _onPressUp,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: _isHolding ? 176 : 160,
                  height: _isHolding ? 176 : 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _isHolding
                          ? [AppTheme.saffronGlow, AppTheme.errorCoral]
                          : [AppTheme.primaryTeal, AppTheme.secondaryIndigo],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_isHolding ? AppTheme.saffronGlow : AppTheme.primaryTeal).withValues(alpha: 0.38),
                        blurRadius: _isHolding ? 34 : 22,
                        spreadRadius: _isHolding ? 6 : 1,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isHolding ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                        color: Colors.white,
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      VoxeraWaveform(
                        isActive: _isHolding || _isTranslating,
                        color: Colors.white,
                        height: 20,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isHolding ? 'RELEASE TO TRANSLATE' : 'HOLD TO SPEAK',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            if (_recognizedText.isNotEmpty || _isTranslating)
              VoxeraSurfaceCard(
                highContrast: hc,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const VoxeraModalityBadge(modality: 'speech', compact: true),
                        const Spacer(),
                        if (_isTranslating)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _recognizedText,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    if (_normalizedText.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.accentAmber.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Normalized: $_normalizedText',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                    if (_translatedText.isNotEmpty) ...[
                      const Divider(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _translatedText,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryTeal,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: () => ref.read(ttsServiceProvider).speak(_translatedText, language: _targetLang),
                            icon: const Icon(Icons.volume_up_rounded),
                            tooltip: 'Replay Audio',
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ).animate().fadeIn(duration: 240.ms),

            const SizedBox(height: 18),
            const Text('Quick Dialect Demos (Tap to Test)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.play_arrow_rounded, size: 16, color: AppTheme.primaryTeal),
                  label: const Text('ಏನ್ ಮಾಡಾಕತ್ತೀರಿ? (Hubli Kannada)'),
                  onPressed: () => _setPreset(
                    'ಏನ್ ಮಾಡಾಕತ್ತೀರಿ?',
                    lang: 'kn',
                    dialect: 'North Karnataka (Hubli / Dharwad / Belagavi)',
                  ),
                ),
                ActionChip(
                  avatar: const Icon(Icons.play_arrow_rounded, size: 16, color: AppTheme.secondaryIndigo),
                  label: const Text('ನನಗೆ ನೀರು ಬೇಕು (Kannada)'),
                  onPressed: () => _setPreset('ನನಗೆ ನೀರು ಬೇಕು', lang: 'kn'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.play_arrow_rounded, size: 16, color: AppTheme.saffronGlow),
                  label: const Text('मुझे मदद चाहिए (Hindi)'),
                  onPressed: () => _setPreset('मुझे मदद चाहिए', lang: 'hi'),
                ),
              ],
            ),

            const SizedBox(height: 22),
            const Text('Recent Voice Translations', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 10),
            ..._history.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: VoxeraSurfaceCard(
                  highContrast: hc,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${item.sourceLang.toUpperCase()} → ${item.targetLang.toUpperCase()} • ${item.dialect}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white60 : AppTheme.inkMuted,
                            ),
                          ),
                          Text(item.timestamp, style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(item.originalText, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.translatedText,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.primaryTeal),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.volume_up_rounded, size: 19),
                            onPressed: () => ref.read(ttsServiceProvider).speak(item.translatedText, language: item.targetLang),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
