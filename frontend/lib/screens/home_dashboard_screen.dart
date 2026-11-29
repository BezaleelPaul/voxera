import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/room_state.dart';
import '../providers/profile_provider.dart';
import '../providers/room_provider.dart';
import '../services/speech_service.dart';
import '../widgets/voxera_ui.dart';

class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  final SpeechRecognitionService _speech = SpeechRecognitionService();
  List<RoomState> _activeRooms = [];
  bool _isLoadingRooms = false;

  // Quick Home Mic state
  bool _isHoldingMic = false;
  bool _isTranslating = false;
  bool _showTypeInput = false;
  bool _showMoreTools = false;
  final TextEditingController _typeCtrl = TextEditingController();
  String _targetLang = 'en';
  String _detectedLang = 'auto';
  String _spokenText = '';
  String _translatedText = '';
  bool? _feedbackGiven;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _targetLang = profile.preferredLanguage.isNotEmpty ? profile.preferredLanguage : 'en';
    _fetchActiveRooms();
  }

  @override
  void dispose() {
    _typeCtrl.dispose();
    super.dispose();
  }

  String _languageName(String code) {
    if (code == 'auto' || code.isEmpty) return 'Auto-Detect';
    final match = AppConstants.indianLanguages.where((l) => l.code == code);
    return match.isNotEmpty ? match.first.nameEnglish : code.toUpperCase();
  }

  Future<void> _onMicPressDown() async {
    setState(() {
      _isHoldingMic = true;
      _spokenText = 'Listening... Speak in any language';
      _translatedText = '';
      _feedbackGiven = null;
    });

    await _speech.startListening(
      languageCode: 'auto',
      onResult: (words, isFinal) {
        if (!mounted) return;
        setState(() => _spokenText = words);
        if (isFinal) {
          _translateQuickSpeech(words);
        }
      },
    );
  }

  Future<void> _onMicPressUp() async {
    setState(() => _isHoldingMic = false);
    await _speech.stopListening();
    if (!mounted) return;
    if (_spokenText.isNotEmpty && !_spokenText.startsWith('Listening')) {
      if (!_isTranslating && _translatedText.isEmpty) {
        _translateQuickSpeech(_spokenText);
      }
    } else {
      setState(() {
        _spokenText = 'No speech detected — hold mic & speak, or tap Push-to-Talk below.';
      });
    }
  }

  Future<void> _translateQuickSpeech(String text, {String sourceOverride = 'auto'}) async {
    if (text.trim().isEmpty) return;
    setState(() {
      _isTranslating = true;
      _feedbackGiven = null;
    });

    try {
      final res = await ref.read(apiServiceProvider).translate(
        text: text,
        sourceLang: sourceOverride,
        targetLang: _targetLang,
      );
      final detected = (res['source_language'] ?? sourceOverride).toString();
      final translated = (res['translated_text'] ?? '').toString();
      if (!mounted) return;
      setState(() {
        _detectedLang = detected;
        _translatedText = translated;
        _isTranslating = false;
      });
      if (translated.isNotEmpty) {
        ref.read(ttsServiceProvider).speak(translated, language: _targetLang);
      }
    } catch (_) {
      if (mounted) setState(() => _isTranslating = false);
    }
  }

  Future<void> _confirmHomeFeedback() async {
    setState(() => _feedbackGiven = true);
    await ref.read(apiServiceProvider).submitTranslationFeedback(
      originalText: _spokenText,
      detectedLanguage: _detectedLang,
      targetLanguage: _targetLang,
      translatedText: _translatedText,
      intended: true,
    );
    if (mounted) {
      showVoxeraToast(context, title: 'Saved', subtitle: 'Confirmed translation accuracy');
    }
  }

  Future<void> _openHomeManualFixSheet() async {
    String manualSource = _detectedLang == 'auto' ? 'kn' : _detectedLang;
    String manualTarget = _targetLang;
    final editCtrl = TextEditingController(text: _spokenText);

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
                        _spokenText = correctedInput;
                        _targetLang = manualTarget;
                      });
                      await _translateQuickSpeech(correctedInput, sourceOverride: manualSource);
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

  Future<void> _fetchActiveRooms() async {
    setState(() => _isLoadingRooms = true);
    try {
      final api = ref.read(apiServiceProvider);
      final rooms = await api.getRooms();
      if (mounted) {
        setState(() {
          _activeRooms = rooms;
          _isLoadingRooms = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingRooms = false);
    }
  }

  void _speakQuickPhrase(String text, String lang) {
    ref.read(ttsServiceProvider).speak(text, language: lang);
    showVoxeraToast(
      context,
      title: 'Speaking "$text"',
      subtitle: 'Language: ${lang.toUpperCase()}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hc = profile.highContrast;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.record_voice_over_rounded, size: 19, color: Colors.white),
            ),
            const SizedBox(width: 10),
            const Text(
              'VOXERA',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.4, fontSize: 18),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Quick Command & SOS',
            onPressed: () => VoxeraQuickCommandSheet.show(
              context,
              preferredLanguage: profile.preferredLanguage,
              ttsService: ref.read(ttsServiceProvider),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.accessibility_new_rounded),
            tooltip: 'Accessibility Settings',
            onPressed: () => context.push('/accessibility'),
          ),
          IconButton(
            icon: const Icon(Icons.person_rounded),
            tooltip: 'User Profile',
            onPressed: () => context.push('/profile'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _fetchActiveRooms,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildQuickHoldMicCard(hc, isDark),
                  const SizedBox(height: 14),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => setState(() => _showMoreTools = !_showMoreTools),
                      icon: Icon(
                        _showMoreTools ? Icons.keyboard_arrow_up_rounded : Icons.apps_rounded,
                        size: 18,
                      ),
                      label: Text(
                        _showMoreTools ? 'Hide Tools & Rooms' : 'More Tools & Rooms',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                  ),
                  if (_showMoreTools) ...[
                    const SizedBox(height: 10),
                    _buildHeroConfluenceCard(context, hc),
                    const SizedBox(height: 16),
                    _buildSectionHeader(
                      title: 'Multimodal Access Tools',
                      actionLabel: 'Customize',
                      actionIcon: Icons.tune_rounded,
                      onAction: () => context.push('/accessibility'),
                    ),
                    const SizedBox(height: 8),
                    _buildToolsBentoGrid(context, hc, isDark),
                    const SizedBox(height: 16),
                    _buildSectionHeader(
                      title: '5 Bharat Impact Tracks',
                      actionLabel: 'Explore All',
                      actionIcon: Icons.arrow_forward_rounded,
                      onAction: () => context.push('/bharat-tracks'),
                    ),
                    const SizedBox(height: 8),
                    _buildBharatTracksStrip(context, hc),
                    const SizedBox(height: 16),
                    _buildQuickEmergencySection(profile, hc, isDark),
                    const SizedBox(height: 16),
                    _buildActiveRoomsSection(context, hc),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: _buildFloatingDock(context, profile, hc),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickHoldMicCard(bool hc, bool isDark) {
    return VoxeraSurfaceCard(
      highContrast: hc,
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome_rounded, size: 13, color: AppTheme.primaryTeal),
                    const SizedBox(width: 4),
                    Text(
                      _detectedLang == 'auto'
                          ? 'Auto-Detect'
                          : _languageName(_detectedLang),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryTeal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, size: 14, color: AppTheme.inkMuted),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('home_target_$_targetLang'),
                  initialValue: _targetLang,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Translate To',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  items: AppConstants.indianLanguages
                      .map((l) => DropdownMenuItem(value: l.code, child: Text(l.nameEnglish, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _targetLang = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: GestureDetector(
              onTapDown: (_) => _onMicPressDown(),
              onTapUp: (_) => _onMicPressUp(),
              onTapCancel: _onMicPressUp,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: _isHoldingMic ? 148 : 134,
                height: _isHoldingMic ? 148 : 134,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _isHoldingMic
                        ? [AppTheme.saffronGlow, AppTheme.errorCoral]
                        : [AppTheme.primaryTeal, AppTheme.secondaryIndigo],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (_isHoldingMic ? AppTheme.saffronGlow : AppTheme.primaryTeal).withValues(alpha: 0.34),
                      blurRadius: _isHoldingMic ? 26 : 16,
                      spreadRadius: _isHoldingMic ? 5 : 1,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isHoldingMic ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                      color: Colors.white,
                      size: 44,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isHoldingMic ? 'RELEASE' : 'HOLD TO SPEAK',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: () => setState(() => _showTypeInput = !_showTypeInput),
              icon: Icon(_showTypeInput ? Icons.close_rounded : Icons.keyboard_rounded, size: 16),
              label: Text(
                _showTypeInput ? 'Hide keyboard' : 'Type instead',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          if (_showTypeInput) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _typeCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Type in any language...',
                      isDense: true,
                    ),
                    onSubmitted: (val) {
                      final t = val.trim();
                      if (t.isNotEmpty) {
                        _typeCtrl.clear();
                        setState(() => _spokenText = t);
                        _translateQuickSpeech(t);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final t = _typeCtrl.text.trim();
                    if (t.isNotEmpty) {
                      _typeCtrl.clear();
                      setState(() => _spokenText = t);
                      _translateQuickSpeech(t);
                    }
                  },
                  child: const Text('Go'),
                ),
              ],
            ),
          ],
          if (_spokenText.isNotEmpty || _isTranslating) ...[
            const SizedBox(height: 12),
            Text(
              _spokenText,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            if (_isTranslating) ...[
              const SizedBox(height: 8),
              const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ],
            if (_translatedText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      _translatedText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryTeal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filledTonal(
                    onPressed: () => ref.read(ttsServiceProvider).speak(_translatedText, language: _targetLang),
                    icon: const Icon(Icons.volume_up_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Replay Audio',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.06) : AppTheme.surfaceCream2,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _feedbackGiven == true
                            ? 'Confirmed — saved'
                            : _feedbackGiven == false
                                ? 'Corrected & saved'
                                : 'Did this reply as you intended?',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (_feedbackGiven == null) ...[
                      TextButton(
                        onPressed: _confirmHomeFeedback,
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        child: const Text('Yes', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      FilledButton.tonal(
                        onPressed: _openHomeManualFixSheet,
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: const Text('No, fix', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                    ] else
                      IconButton(
                        onPressed: _openHomeManualFixSheet,
                        icon: const Icon(Icons.edit_rounded, size: 16),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildHeroConfluenceCard(BuildContext context, bool hc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: hc
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF034F46), Color(0xFF0038A8)],
              ),
        color: hc ? Colors.black : null,
        borderRadius: BorderRadius.circular(20),
        border: hc ? Border.all(color: AppTheme.highContrastYellow, width: 3) : null,
        boxShadow: hc
            ? null
            : [
                BoxShadow(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.hub_rounded, size: 12, color: AppTheme.accentAmber),
                    SizedBox(width: 5),
                    Text(
                      'LIVE MULTIMODAL CONFLUENCE',
                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const VoxeraWaveform(isActive: false, color: AppTheme.accentAmber, height: 16),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'One Room. Four Modalities.',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, height: 1.15),
          ),
          const SizedBox(height: 4),
          Text(
            'Voice, AAC symbols, ISL signs & text — translated live for every participant.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5, height: 1.35),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentAmber,
                    foregroundColor: Colors.black,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.meeting_room_rounded, size: 18),
                  label: const Text('Enter Live Demo Room', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                  onPressed: () async {
                    await ref.read(roomProvider.notifier).joinExistingRoom('demo-room-1');
                    if (context.mounted) context.push('/conversation');
                  },
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => context.push('/create-room'),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String actionLabel,
    required IconData actionIcon,
    required VoidCallback onAction,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        TextButton.icon(
          onPressed: onAction,
          icon: Icon(actionIcon, size: 16),
          label: Text(actionLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _buildToolsBentoGrid(BuildContext context, bool hc, bool isDark) {
    final tools = [
      ('Push-to-Talk', 'Live dialect voice', Icons.mic_rounded, AppTheme.primaryTeal, '/push-to-talk'),
      ('AAC Board', 'Symbol composer', Icons.grid_view_rounded, AppTheme.secondaryIndigo, '/aac-board'),
      ('ISL Bridge', 'Sign language steps', Icons.sign_language_rounded, AppTheme.saffronGlow, '/sign-language'),
      ('Dialect Lab', '86 regional idioms', Icons.psychology_rounded, const Color(0xFF7C3AED), '/dialect-lab'),
      ('Phrasebook', '22-lang offline', Icons.menu_book_rounded, const Color(0xFF0F766E), '/phrasebook'),
      ('Switch Access', 'Dwell & scan mode', Icons.accessibility_new_rounded, const Color(0xFF0284C7), '/alternative-access'),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tools.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.25,
      ),
      itemBuilder: (context, index) {
        final t = tools[index];
        return VoxeraSurfaceCard(
          highContrast: hc,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          borderRadius: 14,
          onTap: () => context.push(t.$5),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: t.$4.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(t.$3, color: t.$4, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      t.$1,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      t.$2,
                      style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : AppTheme.inkMuted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBharatTracksStrip(BuildContext context, bool hc) {
    final tracks = [
      ('Civic', Icons.account_balance_rounded, AppTheme.trackCivic),
      ('Healthcare', Icons.local_hospital_rounded, AppTheme.trackHealthcare),
      ('Education', Icons.school_rounded, AppTheme.trackEducation),
      ('Business', Icons.storefront_rounded, AppTheme.trackBusiness),
      ('Accessibility', Icons.accessible_forward_rounded, AppTheme.trackAccess),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tracks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final tr = tracks[index];
          return InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => context.push('/bharat-tracks'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: hc ? Colors.black : tr.$3,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: hc ? AppTheme.highContrastYellow : Colors.black.withValues(alpha: 0.1),
                  width: hc ? 2 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(tr.$2, size: 16, color: hc ? AppTheme.highContrastYellow : AppTheme.inkDark),
                  const SizedBox(width: 6),
                  Text(
                    tr.$1,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: hc ? Colors.white : AppTheme.inkDark,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickEmergencySection(dynamic profile, bool hc, bool isDark) {
    final phrases = [
      ('I need help', Icons.emergency_rounded, AppTheme.errorCoral),
      ('I need water', Icons.water_drop_rounded, AppTheme.secondaryIndigo),
      ('Call a doctor', Icons.medical_services_rounded, AppTheme.saffronGlow),
      ('Thank you', Icons.favorite_rounded, AppTheme.primaryTeal),
    ];

    return VoxeraSurfaceCard(
      highContrast: hc,
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.volume_up_rounded, size: 17, color: AppTheme.errorCoral),
              SizedBox(width: 8),
              Text('Instant Spoken Phrases', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: phrases.map((p) {
              return ActionChip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(p.$2, size: 15, color: p.$3),
                label: Text(p.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                backgroundColor: isDark ? const Color(0xFF152C27) : p.$3.withValues(alpha: 0.08),
                side: BorderSide(color: p.$3.withValues(alpha: 0.35)),
                onPressed: () => _speakQuickPhrase(p.$1, profile.preferredLanguage),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveRoomsSection(BuildContext context, bool hc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Active Community Rooms (${_activeRooms.length})',
          actionLabel: 'Join Code',
          actionIcon: Icons.qr_code_rounded,
          onAction: () => context.push('/join-room'),
        ),
        const SizedBox(height: 8),
        if (_isLoadingRooms)
          Skeletonizer(
            enabled: true,
            child: Column(
              children: List.generate(
                2,
                (_) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: VoxeraSurfaceCard(
                    highContrast: hc,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryTeal.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Multimodal Community Room', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                              Text('Code: demo-room • 4 active', style: TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        else if (_activeRooms.isEmpty)
          VoxeraSurfaceCard(
            highContrast: hc,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppTheme.primaryTeal),
                const SizedBox(width: 12),
                const Expanded(child: Text('No active public rooms right now. Create or enter the Demo Room above.')),
                TextButton(onPressed: _fetchActiveRooms, child: const Text('Refresh')),
              ],
            ),
          )
        else
          ..._activeRooms.map((room) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: VoxeraSurfaceCard(
                highContrast: hc,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                onTap: () async {
                  await ref.read(roomProvider.notifier).joinExistingRoom(room.roomId);
                  if (context.mounted) context.push('/conversation');
                },
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryTeal.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.forum_rounded, color: AppTheme.primaryTeal, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(room.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                          Text(
                            'Code: ${room.roomId} • ${room.participants.length} active',
                            style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildFloatingDock(BuildContext context, dynamic profile, bool hc) {
    return VoxeraGlassPill(
      highContrast: hc,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _dockItem(context, Icons.home_rounded, 'Home', true, () {}),
          _dockItem(context, Icons.mic_rounded, 'Voice', false, () => context.push('/push-to-talk')),
          _dockItem(context, Icons.grid_view_rounded, 'AAC', false, () => context.push('/aac-board')),
          _dockItem(context, Icons.menu_book_rounded, 'Offline', false, () => context.push('/phrasebook')),
          _dockItem(context, Icons.bolt_rounded, 'Quick', false, () {
            VoxeraQuickCommandSheet.show(
              context,
              preferredLanguage: profile.preferredLanguage,
              ttsService: ref.read(ttsServiceProvider),
            );
          }),
        ],
      ),
    );
  }

  Widget _dockItem(BuildContext context, IconData icon, String label, bool selected, VoidCallback onTap) {
    final color = selected ? AppTheme.primaryTeal : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.72);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 21, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
