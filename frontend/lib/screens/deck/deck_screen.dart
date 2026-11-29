import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/design/voxera_design.dart';
import '../../models/room_state.dart';
import '../../providers/profile_provider.dart';
import '../../providers/room_provider.dart';
import '../../services/speech_service.dart';
import '../../widgets/aurora_kit.dart';

/// The whole product on one screen.
///
/// Everything above the composer is output: partial speech, translated
/// sentences, pronunciation, language routing and confidence. Every other
/// capability lives in a sheet so the user never loses the conversation.
class DeckScreen extends ConsumerStatefulWidget {
  const DeckScreen({super.key});

  @override
  ConsumerState<DeckScreen> createState() => _DeckScreenState();
}

class _DeckScreenState extends ConsumerState<DeckScreen> {
  final SpeechRecognitionService _speech = SpeechRecognitionService();
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  final List<_Output> _outputs = [];

  bool _listening = false;
  bool _busy = false;
  bool _autoSpeak = true;
  String _partial = '';
  String _target = 'en';

  @override
  void initState() {
    super.initState();
    final preferred = ref.read(profileProvider).preferredLanguage;
    // English is the default profile on a fresh install; make the first
    // translation meaningful by writing back into an Indic language.
    _target = preferred == 'en' ? 'kn' : preferred;
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _native(String code) {
    if (code == 'auto') return 'Auto';
    return AppConstants.allIndianLanguages[code]?['native'] as String? ??
        code.toUpperCase();
  }

  String _english(String code) {
    if (code == 'auto') return 'Auto-detect';
    return AppConstants.allIndianLanguages[code]?['name'] as String? ??
        code.toUpperCase();
  }

  void _scrollTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      setState(() => _listening = false);
      final text = _partial.trim();
      await _speech.stopListening();
      if (text.isNotEmpty) await _submit(text);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _listening = true;
      _partial = '';
    });
    await _speech.startListening(
      languageCode: 'auto',
      onResult: (words, isFinal) {
        if (!mounted) return;
        setState(() => _partial = words);
        if (isFinal && words.trim().isNotEmpty) {
          if (_listening) setState(() => _listening = false);
          _submit(words);
        }
      },
    );
  }

  Future<void> _submit(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _busy) return;
    if (_outputs.isNotEmpty && _outputs.first.source == text) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _partial = '';
    });

    try {
      final res = await ref
          .read(apiServiceProvider)
          .translate(text: text, sourceLang: 'auto', targetLang: _target);
      if (!mounted) return;
      final translated = (res['translated_text'] ?? '').toString();
      setState(() {
        _busy = false;
        _outputs.insert(
          0,
          _Output(
            source: (res['original_text'] ?? text).toString(),
            translated: translated,
            transliteration: (res['transliteration'] ?? '').toString(),
            detected: (res['source_language'] ?? 'auto').toString(),
            target: (res['target_language'] ?? _target).toString(),
            confidence: (res['confidence'] as num?)?.toDouble() ?? 0,
            tier: (res['translation_tier'] ?? '').toString().replaceAll(
              '_',
              ' ',
            ),
            at: DateTime.now(),
          ),
        );
      });
      if (_autoSpeak && translated.isNotEmpty) {
        ref.read(ttsServiceProvider).speak(translated, language: _target);
      }
      _scrollTop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Translation engine unreachable. Is the backend running?',
          ),
        ),
      );
    }
  }

  void _sendTyped() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    _submit(text);
  }

  Future<void> _pickTarget() async {
    final picked = await showLanguagePicker(
      context,
      title: 'Speak to them in',
      options: AppConstants.supportedLanguages.entries.toList(),
      selected: _target,
    );
    if (picked == null) return;
    setState(() => _target = picked);
    ref.read(profileProvider.notifier).setLanguage(picked);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Output language: ${_english(picked)}')),
      );
    }
  }

  Future<void> _openRooms() async {
    final room = await showModalBottomSheet<RoomState>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _RoomsSheet(),
    );
    if (room == null || !mounted) return;
    await ref.read(roomProvider.notifier).joinExistingRoom(room.roomId);
    if (!mounted) return;
    final error = ref.read(roomProvider).errorMessage;
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not join: $error')));
      return;
    }
    context.push('/conversation');
  }

  void _openTools() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _ToolsSheet(
        onNavigate: (route) {
          Navigator.pop(sheetContext);
          context.push(route);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return VoxeraStage(
      contentMaxWidth: 720,
      child: Column(
        children: [
          _Header(
            target: _target,
            native: _native(_target),
            autoSpeak: _autoSpeak,
            onTarget: _pickTarget,
            onToggleSpeak: () => setState(() => _autoSpeak = !_autoSpeak),
            onMore: _openTools,
          ),
          _StatusLine(
            listening: _listening,
            busy: _busy,
            outputCount: _outputs.length,
            languageCount: _outputs.map((o) => o.target).toSet().length,
            target: _english(_target),
            onClear: _outputs.isEmpty ? null : () => setState(_outputs.clear),
          ),
          Expanded(
            child: _outputs.isEmpty && !_listening && _partial.isEmpty
                ? _EmptyState(
                    targetNative: _native(_target),
                    onExample: _submit,
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                    itemCount: _outputs.length + (_listening || _busy ? 1 : 0),
                    itemBuilder: (context, index) {
                      final live = _listening || _busy;
                      if (live && index == 0) {
                        return _LiveCard(
                          listening: _listening,
                          busy: _busy,
                          partial: _partial,
                          target: _native(_target),
                        );
                      }
                      final oi = index - (live ? 1 : 0);
                      final item = _outputs[oi];
                      final newest = oi == 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _OutputCard(
                          output: item,
                          newest: newest,
                          native: _native(item.target),
                          english: _english(item.target),
                          detected: _english(item.detected),
                          onSpeak: () => ref
                              .read(ttsServiceProvider)
                              .speak(item.translated, language: item.target),
                        ),
                      );
                    },
                  ),
          ),
          _QuickChips(
            onAac: () => context.push('/aac-board'),
            onSign: () => context.push('/sign-language'),
            onRooms: _openRooms,
            onTools: _openTools,
          ),
          _Composer(
            controller: _input,
            listening: _listening,
            busy: _busy,
            onMic: _toggleMic,
            onSend: _sendTyped,
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header & status
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  final String target;
  final String native;
  final bool autoSpeak;
  final VoidCallback onTarget;
  final VoidCallback onToggleSpeak;
  final VoidCallback onMore;

  const _Header({
    required this.target,
    required this.native,
    required this.autoSpeak,
    required this.onTarget,
    required this.onToggleSpeak,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 12, 4),
      child: Row(
        children: [
          const GradientText(
            'VOXERA',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: 3.5,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onTarget,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: VColors.iris.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: VColors.iris.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 13,
                    color: VColors.aqua,
                  ),
                  const SizedBox(width: 6),
                  Text(native, style: VText.title.copyWith(fontSize: 13)),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.expand_more_rounded,
                    size: 15,
                    color: VColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: onToggleSpeak,
            tooltip: autoSpeak ? 'Auto-speak on' : 'Auto-speak off',
            icon: Icon(
              autoSpeak ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              size: 19,
              color: autoSpeak ? VColors.aqua : VColors.textFaint,
            ),
          ),
          IconButton(
            onPressed: onMore,
            tooltip: 'All tools',
            icon: const Icon(
              Icons.apps_rounded,
              size: 20,
              color: VColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  final bool listening;
  final bool busy;
  final int outputCount;
  final int languageCount;
  final String target;
  final VoidCallback? onClear;

  const _StatusLine({
    required this.listening,
    required this.busy,
    required this.outputCount,
    required this.languageCount,
    required this.target,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final (color, label) = listening
        ? (VColors.aqua, 'Listening — tap the mic again to translate')
        : busy
        ? (VColors.saffron, 'Translating into $target…')
        : (VColors.success, 'Ready · auto-detect → $target');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 16, 6),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: VShadows.glow(color, blur: 8, alpha: 0.8),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: VText.caption.copyWith(fontSize: 11, color: color),
            ),
          ),
          if (outputCount > 0) ...[
            Text(
              '$outputCount ${outputCount == 1 ? 'output' : 'outputs'}'
              '${languageCount > 1 ? ' · $languageCount langs' : ''}',
              style: VText.micro.copyWith(fontSize: 9.5, letterSpacing: 0.6),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onClear,
              child: const Icon(
                Icons.delete_outline_rounded,
                size: 16,
                color: VColors.textFaint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Output stream
// ---------------------------------------------------------------------------

class _Output {
  final String source;
  final String translated;
  final String transliteration;
  final String detected;
  final String target;
  final double confidence;
  final String tier;
  final DateTime at;

  _Output({
    required this.source,
    required this.translated,
    required this.transliteration,
    required this.detected,
    required this.target,
    required this.confidence,
    required this.tier,
    required this.at,
  });
}

class _OutputCard extends StatelessWidget {
  final _Output output;
  final bool newest;
  final String native;
  final String english;
  final String detected;
  final VoidCallback onSpeak;

  const _OutputCard({
    required this.output,
    required this.newest,
    required this.native,
    required this.english,
    required this.detected,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: EdgeInsets.all(newest ? 18 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: newest ? VColors.aqua : VColors.textFaint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$detected → $english',
                style: VText.micro.copyWith(
                  fontSize: 9,
                  color: newest ? VColors.aqua : VColors.textFaint,
                ),
              ),
              const Spacer(),
              Text(
                '${output.at.hour.toString().padLeft(2, '0')}:${output.at.minute.toString().padLeft(2, '0')}',
                style: VText.micro.copyWith(
                  fontSize: 9,
                  color: VColors.textFaint,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onSpeak,
                child: Icon(
                  Icons.volume_up_rounded,
                  size: newest ? 19 : 17,
                  color: newest ? VColors.aqua : VColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            output.source,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: VText.caption.copyWith(fontSize: newest ? 12.5 : 11.5),
          ),
          const SizedBox(height: 6),
          Text(
            output.translated,
            style: VText.headline.copyWith(
              fontSize: newest ? 24 : 19,
              height: 1.3,
              color: newest ? VColors.text : VColors.textMuted,
            ),
          ),
          if (output.transliteration.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              output.transliteration,
              style: VText.caption.copyWith(
                fontSize: newest ? 12.5 : 11,
                color: VColors.aqua.withValues(alpha: newest ? 1 : 0.7),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (newest) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                VStatusChip(label: native, color: VColors.iris),
                const SizedBox(width: 6),
                VStatusChip(
                  label: '${(output.confidence * 100).round()}%',
                  color: VColors.saffron,
                ),
                if (output.tier.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: VStatusChip(
                      label: output.tier,
                      color: VColors.cobalt,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );

    if (!newest) {
      return GlassPanel(
        radius: 18,
        padding: EdgeInsets.zero,
        onTap: onSpeak,
        child: content,
      );
    }

    return GradientOutline(
      radius: 22,
      child: Material(color: Colors.transparent, child: content),
    );
  }
}

class _LiveCard extends StatelessWidget {
  final bool listening;
  final bool busy;
  final String partial;
  final String target;

  const _LiveCard({
    required this.listening,
    required this.busy,
    required this.partial,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            VColors.iris.withValues(alpha: 0.18),
            VColors.aqua.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(color: VColors.aqua.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: busy ? VColors.saffron : VColors.aqua,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  busy ? 'Translating…' : 'Listening…',
                  style: VText.title.copyWith(
                    fontSize: 14,
                    color: VColors.aqua,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  partial.isEmpty
                      ? (busy
                            ? 'Finding the closest meaning in $target'
                            : 'Speak naturally — release or tap mic to finish')
                      : partial,
                  style: VText.caption.copyWith(
                    fontSize: partial.isEmpty ? 12 : 15,
                    color: partial.isEmpty ? VColors.textMuted : VColors.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String targetNative;
  final ValueChanged<String> onExample;

  const _EmptyState({required this.targetNative, required this.onExample});

  static const _examples = [
    'I need water',
    'Where is the hospital?',
    'Please call my family',
    'How much does this cost?',
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: VGradients.voice,
                  boxShadow: VShadows.glow(VColors.iris, blur: 30, alpha: 0.35),
                ),
                child: const Icon(
                  Icons.graphic_eq_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Everything you say lands here',
              textAlign: TextAlign.center,
              style: VText.headline.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 8),
            Text(
              'Speak in any Indian language. VOXERA writes it back in $targetNative — '
              'with pronunciation and voice. No menus, no switching apps.',
              textAlign: TextAlign.center,
              style: VText.caption.copyWith(fontSize: 12.5, height: 1.55),
            ),
            const SizedBox(height: 26),
            Text(
              'TRY ONE',
              style: VText.micro.copyWith(fontSize: 9.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final phrase in _examples)
                  GestureDetector(
                    onTap: () => onExample(phrase),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: VColors.hairline),
                      ),
                      child: Text(
                        phrase,
                        style: VText.caption.copyWith(
                          color: VColors.text,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.mic_none_rounded,
                  size: 14,
                  color: VColors.textFaint,
                ),
                const SizedBox(width: 6),
                Text(
                  'Tap the mic to start · tap again to translate',
                  style: VText.caption.copyWith(
                    fontSize: 10.5,
                    color: VColors.textFaint,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Composer
// ---------------------------------------------------------------------------

class _QuickChips extends StatelessWidget {
  final VoidCallback onAac;
  final VoidCallback onSign;
  final VoidCallback onRooms;
  final VoidCallback onTools;

  const _QuickChips({
    required this.onAac,
    required this.onSign,
    required this.onRooms,
    required this.onTools,
  });

  @override
  Widget build(BuildContext context) {
    final chips = [
      ('AAC', Icons.grid_view_rounded, onAac),
      ('Sign', Icons.sign_language_rounded, onSign),
      ('Rooms', Icons.forum_rounded, onRooms),
      ('Tools', Icons.apps_rounded, onTools),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (label, icon, onTap) = chips[index];
          return GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: VColors.hairline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: VColors.textMuted),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: VText.caption.copyWith(
                      fontSize: 11,
                      color: VColors.text,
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
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final bool listening;
  final bool busy;
  final VoidCallback onMic;
  final VoidCallback onSend;

  const _Composer({
    required this.controller,
    required this.listening,
    required this.busy,
    required this.onMic,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
        decoration: BoxDecoration(
          color: VColors.panel.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: busy ? null : onMic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: busy
                      ? null
                      : (listening ? VGradients.cool : VGradients.voice),
                  color: busy ? Colors.white.withValues(alpha: 0.06) : null,
                  boxShadow: listening
                      ? VShadows.glow(VColors.aqua, blur: 24, alpha: 0.6)
                      : VShadows.glow(VColors.iris, blur: 16, alpha: 0.3),
                ),
                child: busy
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: VColors.saffron,
                        ),
                      )
                    : Icon(
                        listening ? Icons.stop_rounded : Icons.mic_none_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                enabled: !listening,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: VText.body.copyWith(fontSize: 14.5),
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 12,
                  ),
                  hintText: listening ? 'Listening…' : 'Type in any language…',
                  hintStyle: VText.caption.copyWith(fontSize: 13),
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final canSend =
                    value.text.trim().isNotEmpty && !busy && !listening;
                return GestureDetector(
                  onTap: canSend ? onSend : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: canSend
                          ? VColors.aqua.withValues(alpha: 0.2)
                          : Colors.transparent,
                      border: Border.all(
                        color: canSend
                            ? VColors.aqua.withValues(alpha: 0.6)
                            : Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      size: 18,
                      color: canSend ? VColors.aqua : VColors.textFaint,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sheets
// ---------------------------------------------------------------------------

class _ToolsSheet extends StatelessWidget {
  final ValueChanged<String> onNavigate;

  const _ToolsSheet({required this.onNavigate});

  static const _tools = [
    (
      'AAC Board',
      'Picture sentences',
      Icons.grid_view_rounded,
      VColors.cobalt,
      '/aac-board',
    ),
    (
      'Sign Language',
      'ISL gestures',
      Icons.sign_language_rounded,
      VColors.saffron,
      '/sign-language',
    ),
    (
      'Push-to-Talk',
      'Full-screen voice bridge',
      Icons.mic_rounded,
      VColors.iris,
      '/push-to-talk',
    ),
    (
      'Dialect Lab',
      '86 dialects',
      Icons.psychology_rounded,
      VColors.rose,
      '/dialect-lab',
    ),
    (
      'Phrasebook',
      'Offline essentials',
      Icons.menu_book_rounded,
      VColors.aqua,
      '/phrasebook',
    ),
    (
      'Bharat Tracks',
      '5 impact domains',
      Icons.campaign_rounded,
      VColors.saffron,
      '/bharat-tracks',
    ),
    (
      'Switch Access',
      'Single-switch scanning',
      Icons.accessibility_new_rounded,
      VColors.rose,
      '/alternative-access',
    ),
    (
      'Sensory Settings',
      'Contrast · scale · motion',
      Icons.tune_rounded,
      VColors.cobalt,
      '/accessibility',
    ),
    (
      'Profile',
      'Language & modality',
      Icons.person_outline_rounded,
      VColors.iris,
      '/profile',
    ),
    (
      'Create Room',
      'Invite any device',
      Icons.add_circle_outline_rounded,
      VColors.aqua,
      '/create-room',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: VoxeraDesign.darkTheme,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: const BoxDecoration(
          color: VColors.deep,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          border: Border(top: BorderSide(color: VColors.hairline)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Everything else',
              style: VText.headline.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 4),
            Text(
              'Deep tools open over the conversation — come right back.',
              style: VText.caption,
            ),
            const SizedBox(height: 16),
            Flexible(
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                childAspectRatio: 2.35,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final t in _tools)
                    GestureDetector(
                      onTap: () => onNavigate(t.$5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: VColors.hairline),
                        ),
                        child: Row(
                          children: [
                            Icon(t.$3, size: 17, color: t.$4),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.$1,
                                    style: VText.title.copyWith(fontSize: 12.5),
                                  ),
                                  Text(
                                    t.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: VText.caption.copyWith(
                                      fontSize: 9.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomsSheet extends ConsumerStatefulWidget {
  const _RoomsSheet();

  @override
  ConsumerState<_RoomsSheet> createState() => _RoomsSheetState();
}

class _RoomsSheetState extends ConsumerState<_RoomsSheet> {
  List<RoomState>? _rooms;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rooms = await ref.read(apiServiceProvider).getRooms();
      if (!mounted) return;
      setState(() => _rooms = rooms);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: VoxeraDesign.darkTheme,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        decoration: const BoxDecoration(
          color: VColors.deep,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          border: Border(top: BorderSide(color: VColors.hairline)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Jump into a room',
              style: VText.headline.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 4),
            Text(
              'Everyone speaks their own language and modality.',
              style: VText.caption,
            ),
            const SizedBox(height: 16),
            if (_rooms == null && !_failed)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(color: VColors.aqua),
                ),
              )
            else if (_failed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Text(
                  'Backend unreachable. Start it and pull to retry.',
                  style: VText.caption,
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _rooms!.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final room = _rooms![index];
                    return GlassPanel(
                      radius: 18,
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.pop(context, room),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: VGradients.voice,
                            ),
                            child: const Icon(
                              Icons.forum_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  room.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: VText.title.copyWith(fontSize: 14),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${room.participants.length} participants',
                                  style: VText.caption.copyWith(fontSize: 10.5),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 13,
                            color: VColors.textFaint,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
