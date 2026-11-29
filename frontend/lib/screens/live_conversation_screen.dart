import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';
import '../models/canonical_message.dart';
import '../providers/profile_provider.dart';
import '../providers/room_provider.dart';

class LiveConversationScreen extends ConsumerStatefulWidget {
  const LiveConversationScreen({super.key});

  @override
  ConsumerState<LiveConversationScreen> createState() => _LiveConversationScreenState();
}

class _LiveConversationScreenState extends ConsumerState<LiveConversationScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isAutoSimulating = false;

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final myProfile = ref.read(profileProvider);
    _textController.clear();

    await ref.read(roomProvider.notifier).sendMessage(
      rawContent: text,
      sourceLanguage: myProfile.preferredLanguage,
      sourceModality: myProfile.inputMethod,
    );
    _scrollToBottom();
  }

  Future<void> _triggerSimulatedDemo(int scenario) async {
    final roomState = ref.read(roomProvider);
    if (roomState.room == null) return;
    final roomId = roomState.room!.roomId;
    final api = ref.read(apiServiceProvider);
    final tts = ref.read(ttsServiceProvider);

    if (scenario == 1) {
      // Scenario 1: Ravi speaks Kannada
      await api.postMessage(
        roomId: roomId,
        senderId: 'user_a_kannada',
        rawContent: 'ನನಗೆ ನೀರು ಬೇಕು',
        sourceLanguage: 'kn',
        sourceModality: 'speech',
      );
      tts.speak('ನನಗೆ ನೀರು ಬೇಕು', language: 'kn');
    } else if (scenario == 2) {
      // Scenario 2: Kiran responds via AAC
      await api.postMessage(
        roomId: roomId,
        senderId: 'user_c_aac',
        rawContent: 'I need water',
        sourceLanguage: 'en',
        sourceModality: 'aac',
        aacSymbols: ['water_drop', 'front_hand'],
      );
      tts.speak('I need water', language: 'en');
    } else if (scenario == 3) {
      // Scenario 3: Sarah asks in English
      await api.postMessage(
        roomId: roomId,
        senderId: 'user_b_english',
        rawContent: 'Where is the hospital?',
        sourceLanguage: 'en',
        sourceModality: 'speech',
      );
      tts.speak('Where is the hospital?', language: 'en');
    } else if (scenario == 4) {
      // Scenario 4: Priya responds via ISL Sign
      await api.postMessage(
        roomId: roomId,
        senderId: 'user_d_isl',
        rawContent: 'ಧನ್ಯವಾದಗಳು',
        sourceLanguage: 'kn',
        sourceModality: 'sign_language',
      );
      tts.speak('ಧನ್ಯವಾದಗಳು', language: 'kn');
    }

    // Refresh history
    final history = await api.getMessages(roomId);
    ref.read(roomProvider.notifier).updateMessages(history);
    _scrollToBottom();
  }

  Future<void> _runFullSimulation() async {
    if (_isAutoSimulating) return;
    setState(() => _isAutoSimulating = true);

    try {
      await _triggerSimulatedDemo(1);
      await Future.delayed(const Duration(milliseconds: 1400));
      await _triggerSimulatedDemo(2);
      await Future.delayed(const Duration(milliseconds: 1400));
      await _triggerSimulatedDemo(3);
      await Future.delayed(const Duration(milliseconds: 1400));
      await _triggerSimulatedDemo(4);
    } finally {
      if (mounted) setState(() => _isAutoSimulating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomState = ref.watch(roomProvider);
    final myProfile = ref.watch(profileProvider);
    final room = roomState.room;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(room?.name ?? 'Live Conversation', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            Row(
              children: [
                const Icon(Icons.circle, size: 8, color: Color(0xFF00E676)),
                const SizedBox(width: 4),
                Text(
                  '${room?.participants.length ?? 0} Multimodal Members Connected',
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.emergency, color: Colors.redAccent),
            tooltip: 'Emergency SOS Broadcast',
            onPressed: () {
              ref.read(roomProvider.notifier).triggerEmergencySOS(emergencyType: 'medical');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: Colors.red,
                  content: Text('Emergency SOS broadcast in all participant languages!'),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.people_alt_outlined),
            tooltip: 'Participants Details',
            onPressed: () => _showParticipantsDialog(context, room?.participants.values.toList() ?? []),
          ),
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            tooltip: 'Leave Room',
            onPressed: () {
              ref.read(roomProvider.notifier).leaveRoom();
              context.pop();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Active Participants Ribbon
          _buildActiveParticipantsRibbon(room, myProfile),

          // 2. Multimodal Hackathon Simulation Toolbar
          _buildSimulationToolbar(),

          // 3. Message Stream
          Expanded(
            child: roomState.messages.isEmpty
                ? _buildEmptyStatePrompt()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: roomState.messages.length,
                    itemBuilder: (context, index) {
                      final msg = roomState.messages[index];
                      return _buildAdaptiveMessageBubble(msg, myProfile)
                          .animate()
                          .fadeIn(duration: 220.ms)
                          .slideY(begin: 0.06, end: 0);
                    },
                  ),
          ),

          // 4. Quick Suggested Replies Strip
          _buildQuickSuggestedRepliesStrip(),

          // 5. Interactive Multimodal Input Bar
          _buildInputBar(context, myProfile),
        ],
      ),
    );
  }

  Widget _buildActiveParticipantsRibbon(dynamic room, dynamic myProfile) {
    final participants = room?.participants.values.toList() ?? [];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'LIVE CONVERSATION PARTICIPANTS:',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF4A4A43), letterSpacing: 0.8),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('Adaptive Routing On', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.primaryTeal)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: participants.map<Widget>((p) {
                final isSelf = p.userId == myProfile.userId || p.displayName == myProfile.displayName;
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelf ? AppTheme.primaryTeal.withValues(alpha: 0.12) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelf ? AppTheme.primaryTeal : Colors.grey.shade300,
                      width: isSelf ? 1.4 : 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: isSelf ? AppTheme.primaryTeal : Colors.grey.shade600,
                        child: Text(
                          p.displayName.isNotEmpty ? p.displayName[0].toUpperCase() : '?',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        p.displayName,
                        style: TextStyle(fontSize: 11, fontWeight: isSelf ? FontWeight.bold : FontWeight.w500),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(${p.preferredLanguage.toUpperCase()} • ${p.inputMethod})',
                        style: TextStyle(fontSize: 9, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimulationToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: AppTheme.primaryTeal.withValues(alpha: 0.06),
      child: Row(
        children: [
          Icon(_isAutoSimulating ? Icons.sync : Icons.smart_toy, size: 18, color: AppTheme.primaryTeal),
          const SizedBox(width: 6),
          const Text('SIMULATE:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.8)),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Text('🗣️'),
                    label: const Text('Ravi (Kannada)', style: TextStyle(fontSize: 10)),
                    onPressed: () => _triggerSimulatedDemo(1),
                  ),
                  const SizedBox(width: 6),
                  ActionChip(
                    avatar: const Text('🧩'),
                    label: const Text('Kiran (AAC)', style: TextStyle(fontSize: 10)),
                    onPressed: () => _triggerSimulatedDemo(2),
                  ),
                  const SizedBox(width: 6),
                  ActionChip(
                    avatar: const Text('💬'),
                    label: const Text('Sarah (English)', style: TextStyle(fontSize: 10)),
                    onPressed: () => _triggerSimulatedDemo(3),
                  ),
                  const SizedBox(width: 6),
                  ActionChip(
                    avatar: const Text('🤟'),
                    label: const Text('Priya (ISL)', style: TextStyle(fontSize: 10)),
                    onPressed: () => _triggerSimulatedDemo(4),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentAmber,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(60, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: _isAutoSimulating
                        ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                        : const Icon(Icons.play_arrow, size: 14, color: Colors.black),
                    label: const Text('Auto Play 4-Way', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    onPressed: _isAutoSimulating ? null : _runFullSimulation,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyStatePrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.forum_outlined, size: 48, color: AppTheme.primaryTeal),
            ),
            const SizedBox(height: 16),
            const Text(
              'Multimodal Room Ready',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'No messages yet in this session. Start speaking, select AAC symbols, or click "Auto Play 4-Way" above to simulate a live multilingual exchange.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF4A4A43)),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: const Text('Populate Sample 4-Way Conversation'),
              onPressed: _runFullSimulation,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdaptiveMessageBubble(CanonicalMessage msg, dynamic myProfile) {
    final isMe = msg.senderId == myProfile.userId || msg.senderName == myProfile.displayName;
    final recipientPayload = msg.recipientPayloads[myProfile.userId];
    final tts = ref.read(ttsServiceProvider);

    final translatedText = recipientPayload?.translatedText ?? msg.rawContent;
    final isDifferentLanguage = msg.sourceLanguage != myProfile.preferredLanguage;
    final aacSymbols = recipientPayload?.aacSymbols ?? [];
    final signVideoId = recipientPayload?.signLanguageVideoId;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Sender Header Row
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                msg.senderName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF4A4A43)),
              ),
              const SizedBox(width: 8),
              _buildModalityBadge(msg.sourceModality, msg.sourceLanguage),
            ],
          ),
          const SizedBox(height: 4),

          // Main Bubble Card
          Card(
            color: isMe
                ? AppTheme.primaryTeal.withValues(alpha: 0.12)
                : Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(
              side: BorderSide(
                color: isMe ? AppTheme.primaryTeal : Colors.grey.shade300,
                width: 1.2,
              ),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isMe ? 16 : 0),
                bottomRight: Radius.circular(isMe ? 0 : 16),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Translated or Main Adapted Text
                  Text(
                    translatedText,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),

                  // Cross-Script Pronunciation Guide (Transliteration)
                  if (recipientPayload != null && recipientPayload.transliteration.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Pronounce: ${recipientPayload.transliteration}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.primaryTeal,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],

                  // Low-confidence Clarification Action
                  if (recipientPayload?.needsClarification == true) ...[
                    const SizedBox(height: 8),
                    ActionChip(
                      avatar: const Icon(Icons.help_outline, size: 16, color: Colors.orange),
                      label: const Text(
                        'Low confidence • Tap to confirm intent',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => ref.read(roomProvider.notifier).confirmMessage(msg.id),
                    ),
                  ],

                  // Preserved Original Text
                  if (isDifferentLanguage && msg.rawContent != translatedText) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_clock, size: 12, color: Color(0xFF4A4A43)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Original (${msg.sourceLanguage.toUpperCase()}): "${msg.rawContent}"',
                              style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Color(0xFF4A4A43)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Visual AAC Symbols
                  if (aacSymbols.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: aacSymbols.map((sym) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.secondaryIndigo.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.secondaryIndigo.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_getIconForSymbol(sym), size: 18, color: AppTheme.secondaryIndigo),
                              const SizedBox(width: 6),
                              Text(
                                sym.toUpperCase().replaceAll('_', ' '),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.secondaryIndigo,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  // Sign Language Match Badge
                  if (signVideoId != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => context.push('/sign-language'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.amber.shade700),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sign_language, size: 16, color: Colors.amber.shade900),
                            const SizedBox(width: 6),
                            Text(
                              'Verified ISL Sign Available • Tap to View',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Bottom Audio Bar
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        msg.timestamp.length >= 16 ? msg.timestamp.substring(11, 16) : '',
                        style: const TextStyle(fontSize: 10, color: Color(0xFF4A4A43)),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF4A4A43)),
                        tooltip: 'Copy Text',
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: translatedText));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              duration: Duration(seconds: 1),
                              content: Text('Message copied to clipboard'),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.volume_up, size: 18, color: AppTheme.primaryTeal),
                        tooltip: 'Play Audio',
                        onPressed: () {
                          tts.speak(translatedText, language: recipientPayload?.targetLanguage ?? 'en');
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModalityBadge(String modality, String lang) {
    IconData icon = Icons.chat;
    if (modality == 'speech') icon = Icons.mic;
    if (modality == 'aac') icon = Icons.grid_view;
    if (modality == 'sign_language') icon = Icons.sign_language;
    if (modality == 'switch') icon = Icons.alt_route;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.black87),
          const SizedBox(width: 4),
          Text(
            '${modality.toUpperCase()} (${lang.toUpperCase()})',
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSuggestedRepliesStrip() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: Theme.of(context).cardColor,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildQuickChip('ಹೌದು (Yes)'),
          _buildQuickChip('ಇಲ್ಲ (No)'),
          _buildQuickChip('ಧನ್ಯವಾದಗಳು (Thank You)'),
          _buildQuickChip('ದಯವಿಟ್ಟು (Please)'),
          _buildQuickChip('ನನಗೆ ಅರ್ಥವಾಯಿತು (Understood)'),
        ],
      ),
    );
  }

  Widget _buildQuickChip(String text) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ActionChip(
        label: Text(text, style: const TextStyle(fontSize: 11)),
        onPressed: () {
          _textController.text = text;
          _handleSendText();
        },
      ),
    );
  }

  Widget _buildInputBar(BuildContext context, dynamic myProfile) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -2),
            blurRadius: 8,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.grid_view, color: AppTheme.secondaryIndigo),
              tooltip: 'Open AAC Board',
              onPressed: () => context.push('/aac-board'),
            ),
            IconButton(
              icon: const Icon(Icons.mic, color: AppTheme.primaryTeal),
              tooltip: 'Push-To-Talk Voice',
              onPressed: () => context.push('/push-to-talk'),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: _textController,
                decoration: const InputDecoration(
                  hintText: 'Type or use Voice / AAC...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(24)),
                  ),
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                onSubmitted: (_) => _handleSendText(),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: AppTheme.primaryTeal,
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                onPressed: _handleSendText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showParticipantsDialog(BuildContext context, List participants) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Connected Multimodal Participants'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: participants.length,
            itemBuilder: (ctx, i) {
              final p = participants[i];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryTeal,
                  child: Text(p.displayName[0], style: const TextStyle(color: Colors.white)),
                ),
                title: Text(p.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Language: ${p.preferredLanguage.toUpperCase()} • Modality: ${p.inputMethod.toUpperCase()}'),
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  IconData _getIconForSymbol(String symbol) {
    switch (symbol) {
      case 'water_drop': return Icons.water_drop;
      case 'restaurant': return Icons.restaurant;
      case 'front_hand': return Icons.front_hand;
      case 'healing': return Icons.healing;
      case 'local_hospital': return Icons.local_hospital;
      case 'medical_services': return Icons.medical_services;
      case 'warning': return Icons.warning;
      case 'check_circle': return Icons.check_circle;
      case 'cancel': return Icons.cancel;
      case 'waving_hand': return Icons.waving_hand;
      case 'favorite': return Icons.favorite;
      case 'medication': return Icons.medication;
      case 'home': return Icons.home;
      case 'bed': return Icons.bed;
      default: return Icons.category;
    }
  }
}
