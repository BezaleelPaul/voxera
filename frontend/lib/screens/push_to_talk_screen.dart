import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final String transliteration;
  final String translationTier;
  final String sourceLang;
  final String targetLang;
  final String dialect;
  final String timestamp;

  VoiceTranslationHistoryItem({
    required this.originalText,
    required this.normalizedText,
    required this.translatedText,
    this.transliteration = '',
    this.translationTier = '',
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
  final TextEditingController _manualCtrl = TextEditingController();
  bool _isHolding = false;
  String _recognizedText = '';
  String _normalizedText = '';
  String _translatedText = '';
  String _transliteration = '';
  String _detectedLang = 'auto';
  bool _isTranslating = false;
  bool _autoSpeak = true;
  bool? _feedbackGiven;

  final List<VoiceTranslationHistoryItem> _history = [];

  String _targetLang = 'en';

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _targetLang = profile.preferredLanguage == 'en' ? 'en' : profile.preferredLanguage;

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

  @override
  void dispose() {
    _manualCtrl.dispose();
    super.dispose();
  }

  String _languageName(String code) {
    if (code == 'auto' || code.isEmpty) return 'Auto-Detect';
    final match = AppConstants.indianLanguages.where((l) => l.code == code);
    return match.isNotEmpty ? match.first.nameEnglish : code.toUpperCase();
  }

  void _onPressDown() async {
    setState(() {
      _isHolding = true;
      _recognizedText = 'Listening... Speak in any language';
      _normalizedText = '';
      _translatedText = '';
    });

    await _speech.startListening(
      languageCode: 'auto',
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
    if (!mounted) return;
    if (_recognizedText.isNotEmpty && !_recognizedText.startsWith('Listening')) {
      if (!_isTranslating && _translatedText.isEmpty) {
        _processTranslation(_recognizedText);
      }
    } else {
      setState(() {
        _recognizedText = 'Mic unavailable or no speech detected — type below or tap a quick demo.';
      });
    }
  }

  Future<void> _copyTranslation(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    showVoxeraToast(
      context,
      title: 'Copied to clipboard',
      subtitle: text,
    );
  }

  void _setPreset(String text, {String? lang, String? dialect}) {
    setState(() {
      _recognizedText = text;
      if (lang != null) _detectedLang = lang;
    });
    _processTranslation(text);
  }

  Future<void> _processTranslation(String text, {String sourceOverride = 'auto'}) async {
    if (text.isEmpty) return;
    setState(() {
      _isTranslating = true;
      _feedbackGiven = null;
    });

    final api = ref.read(apiServiceProvider);
    try {
      final res = await api.translate(
        text: text,
        sourceLang: sourceOverride,
        targetLang: _targetLang,
      );

      final detectedSource = (res['source_language'] ?? sourceOverride).toString();
      final resultTranslated = (res['translated_text'] ?? '').toString();
      final resultTranslit = (res['transliteration'] ?? '').toString();
      final resultTier = (res['translation_tier'] ?? '').toString();

      if (!mounted) return;
      setState(() {
        _detectedLang = detectedSource;
        _normalizedText = '';
        _translatedText = resultTranslated;
        _transliteration = resultTranslit;
        _isTranslating = false;

        _history.insert(
          0,
          VoiceTranslationHistoryItem(
            originalText: text,
            normalizedText: '',
            translatedText: resultTranslated,
            transliteration: resultTranslit,
            translationTier: resultTier,
            sourceLang: detectedSource,
            targetLang: _targetLang,
            dialect: _languageName(detectedSource),
            timestamp: 'Just now',
          ),
        );
      });

      if (_autoSpeak && _translatedText.isNotEmpty) {
        ref.read(ttsServiceProvider).speak(_translatedText, language: _targetLang);
      }
    } catch (_) {
      if (mounted) setState(() => _isTranslating = false);
    }
  }

  Future<void> _confirmIntended() async {
    setState(() => _feedbackGiven = true);
    await ref.read(apiServiceProvider).submitTranslationFeedback(
      originalText: _recognizedText,
      detectedLanguage: _detectedLang,
      targetLanguage: _targetLang,
      translatedText: _translatedText,
      intended: true,
    );
    if (mounted) {
      showVoxeraToast(context, title: 'Saved', subtitle: 'Confirmed translation accuracy');
    }
  }

  Future<void> _openManualCorrectionSheet() async {
    String manualSource = _detectedLang == 'auto' ? 'kn' : _detectedLang;
    String manualTarget = _targetLang;
    final editCtrl = TextEditingController(text: _recognizedText);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Fix Language Conversion',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pick which language you spoke and which language to convert to.',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.inkMuted),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: editCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Spoken / Input Text',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: manualSource,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'From',
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                          items: AppConstants.indianLanguages
                              .map((l) => DropdownMenuItem(value: l.code, child: Text(l.nameEnglish, overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setSheetState(() => manualSource = v);
                          },
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.arrow_forward_rounded, size: 20, color: AppTheme.primaryTeal),
                      ),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: manualTarget,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'To',
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                          items: AppConstants.indianLanguages
                              .map((l) => DropdownMenuItem(value: l.code, child: Text(l.nameEnglish, overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setSheetState(() => manualTarget = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      final correctedInput = editCtrl.text.trim();
                      if (correctedInput.isEmpty) return;
                      Navigator.pop(ctx);
                      setState(() {
                        _recognizedText = correctedInput;
                        _targetLang = manualTarget;
                      });
                      await _processTranslation(correctedInput, sourceOverride: manualSource);
                      setState(() => _feedbackGiven = false);
                      await ref.read(apiServiceProvider).submitTranslationFeedback(
                        originalText: correctedInput,
                        detectedLanguage: _detectedLang,
                        manualSourceLanguage: manualSource,
                        targetLanguage: manualTarget,
                        translatedText: _translatedText,
                        intended: false,
                      );
                    },
                    icon: const Icon(Icons.translate_rounded, size: 18),
                    label: const Text('Convert & Speak'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    editCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final hc = profile.highContrast;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Push-to-Talk Voice Bridge'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VoxeraSurfaceCard(
              highContrast: hc,
              padding: const EdgeInsets.all(14),
              borderRadius: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryTeal.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.auto_awesome_rounded, size: 14, color: AppTheme.primaryTeal),
                            const SizedBox(width: 5),
                            Text(
                              _detectedLang == 'auto'
                                  ? 'Auto-Detect Input'
                                  : 'Detected: ${_languageName(_detectedLang)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryTeal,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Icon(
                            _autoSpeak ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                            size: 16,
                            color: _autoSpeak ? AppTheme.primaryTeal : AppTheme.inkMuted,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Auto-Speak Translation',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 4),
                          Switch.adaptive(
                            value: _autoSpeak,
                            onChanged: (v) => setState(() => _autoSpeak = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    key: ValueKey('target_$_targetLang'),
                    initialValue: _targetLang,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Translate To',
                      prefixIcon: Icon(Icons.translate_rounded, size: 18),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: AppConstants.indianLanguages
                        .map((l) => DropdownMenuItem(value: l.code, child: Text('${l.nameEnglish} (${l.nameNative})', overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _targetLang = v);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Tactile Voice Orb
            Center(
              child: GestureDetector(
                onTapDown: (_) => _onPressDown(),
                onTapUp: (_) => _onPressUp(),
                onTapCancel: _onPressUp,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: _isHolding ? 150 : 136,
                  height: _isHolding ? 150 : 136,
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
                        color: (_isHolding ? AppTheme.saffronGlow : AppTheme.primaryTeal).withValues(alpha: 0.34),
                        blurRadius: _isHolding ? 28 : 18,
                        spreadRadius: _isHolding ? 5 : 1,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isHolding ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                      const SizedBox(height: 6),
                      VoxeraWaveform(
                        isActive: _isHolding || _isTranslating,
                        color: Colors.white,
                        height: 16,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _isHolding ? 'RELEASE TO TRANSLATE' : 'HOLD TO SPEAK',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Type-to-Translate Fallback (for devices without mic permission)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _manualCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Or type Hinglish / Kanglish / any phrase...',
                      prefixIcon: Icon(Icons.keyboard_rounded),
                      isDense: true,
                    ),
                    onSubmitted: (val) {
                      final t = val.trim();
                      if (t.isNotEmpty) {
                        _manualCtrl.clear();
                        _setPreset(t);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () {
                    final t = _manualCtrl.text.trim();
                    if (t.isNotEmpty) {
                      _manualCtrl.clear();
                      _setPreset(t);
                    }
                  },
                  icon: const Icon(Icons.translate_rounded, size: 18),
                  label: const Text('Speak'),
                ),
              ],
            ),
            const SizedBox(height: 16),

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
                      const Divider(height: 18),
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryTeal.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${_languageName(_detectedLang)} → ${_languageName(_targetLang)}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryTeal,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _translatedText,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primaryTeal,
                                  ),
                                ),
                                if (_transliteration.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Pronounce: $_transliteration',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? Colors.white70 : AppTheme.inkMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _copyTranslation(_translatedText),
                            icon: const Icon(Icons.copy_rounded, size: 20),
                            tooltip: 'Copy Translation',
                          ),
                          IconButton.filledTonal(
                            onPressed: () => ref.read(ttsServiceProvider).speak(_translatedText, language: _targetLang),
                            icon: const Icon(Icons.volume_up_rounded),
                            tooltip: 'Replay Audio',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : AppTheme.surfaceCream2,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _feedbackGiven == true
                                    ? 'Confirmed — saved for improvement'
                                    : _feedbackGiven == false
                                        ? 'Corrected & saved'
                                        : 'Did this reply as you intended?',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (_feedbackGiven == null) ...[
                              TextButton(
                                onPressed: _confirmIntended,
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  foregroundColor: AppTheme.primaryTeal,
                                ),
                                child: const Text('Yes', style: TextStyle(fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 4),
                              FilledButton.tonal(
                                onPressed: _openManualCorrectionSheet,
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                ),
                                child: const Text('No, fix', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ),
                            ] else
                              IconButton(
                                onPressed: _openManualCorrectionSheet,
                                icon: const Icon(Icons.edit_rounded, size: 16),
                                tooltip: 'Change language manually',
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Recent Voice Translations', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                if (_history.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(() => _history.clear()),
                    icon: const Icon(Icons.delete_sweep_rounded, size: 17),
                    label: const Text('Clear'),
                  ),
              ],
            ),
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
                          Flexible(
                            child: Text(
                              '${item.sourceLang.toUpperCase()} → ${item.targetLang.toUpperCase()} • ${item.dialect}',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white60 : AppTheme.inkMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(item.timestamp, style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(item.originalText, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.translatedText,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.primaryTeal),
                                ),
                                if (item.transliteration.isNotEmpty)
                                  Text(
                                    'Pronounce: ${item.transliteration}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isDark ? Colors.white60 : AppTheme.inkMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 17),
                            tooltip: 'Copy',
                            onPressed: () => _copyTranslation(item.translatedText),
                          ),
                          IconButton(
                            icon: const Icon(Icons.volume_up_rounded, size: 19),
                            tooltip: 'Replay Audio',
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
