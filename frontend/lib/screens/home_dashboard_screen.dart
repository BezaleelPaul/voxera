import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/room_state.dart';
import '../providers/profile_provider.dart';
import '../providers/room_provider.dart';
import '../services/tts_service.dart';
import '../widgets/voxera_ui.dart';

class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  final ScrollController _scrollController = ScrollController();
  List<RoomState> _activeRooms = [];
  bool _isLoadingRooms = false;

  @override
  void initState() {
    super.initState();
    _fetchActiveRooms();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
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
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildStatusAndSearchBar(profile, hc, isDark)
                      .animate()
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: 0.08, end: 0),
                  const SizedBox(height: 14),
                  _buildProfileHeaderCard(profile, hc, isDark)
                      .animate()
                      .fadeIn(delay: 60.ms, duration: 320.ms)
                      .slideY(begin: 0.08, end: 0),
                  const SizedBox(height: 16),
                  AnimatedBuilder(
                    animation: _scrollController,
                    builder: (_, child) {
                      final offset = _scrollController.hasClients ? _scrollController.offset : 0.0;
                      final dy = (offset * 0.08).clamp(-12.0, 24.0);
                      return Transform.translate(offset: Offset(0, dy), child: child);
                    },
                    child: VoxeraMovingBorder(
                      enabled: !hc,
                      child: VoxeraTiltCard(
                        enabled: !hc,
                        maxTilt: 0.05,
                        child: _buildHeroConfluenceCard(context, hc),
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 120.ms, duration: 480.ms)
                      .slideY(begin: 0.14, end: 0, curve: Curves.easeOutCubic)
                      .scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1), curve: Curves.easeOutCubic),
                  const SizedBox(height: 22),
                  _buildSectionHeader(
                    title: 'Multimodal Access Tools',
                    actionLabel: 'Customize',
                    actionIcon: Icons.tune_rounded,
                    onAction: () => context.push('/accessibility'),
                  ),
                  const SizedBox(height: 10),
                  _buildToolsBentoGrid(context, hc, isDark),
                  const SizedBox(height: 22),
                  _buildSectionHeader(
                    title: '5 Bharat Impact Tracks',
                    actionLabel: 'Explore All',
                    actionIcon: Icons.arrow_forward_rounded,
                    onAction: () => context.push('/bharat-tracks'),
                  ),
                  const SizedBox(height: 10),
                  _buildBharatTracksStrip(context, hc),
                  const SizedBox(height: 22),
                  _buildQuickEmergencySection(profile, hc, isDark),
                  const SizedBox(height: 22),
                  _buildActiveRoomsSection(context, hc),
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: _buildFloatingDock(context, profile, hc)
                .animate()
                .fadeIn(delay: 260.ms, duration: 420.ms)
                .slideY(begin: 0.4, end: 0, curve: Curves.easeOutCubic),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusAndSearchBar(dynamic profile, bool hc, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: VoxeraSurfaceCard(
            highContrast: hc,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            borderRadius: 16,
            onTap: () => VoxeraQuickCommandSheet.show(
              context,
              preferredLanguage: profile.preferredLanguage,
              ttsService: ref.read(ttsServiceProvider),
            ),
            child: Row(
              children: [
                const Icon(Icons.search_rounded, size: 19, color: AppTheme.primaryTeal),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Search tools, 22 languages, or SOS...',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : AppTheme.inkMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 7, color: Color(0xFF00C853)),
                      SizedBox(width: 4),
                      Text(
                        '86 Dialects',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF008940)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHeaderCard(dynamic profile, bool hc, bool isDark) {
    final langName = AppConstants.supportedLanguages[profile.preferredLanguage] ?? profile.preferredLanguage;
    final dialectName = profile.preferredDialect ?? 'Standard';

    return VoxeraSurfaceCard(
      highContrast: hc,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryTeal, AppTheme.secondaryIndigo],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Text(
              profile.displayName.isNotEmpty ? profile.displayName[0].toUpperCase() : 'V',
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Namaste, ${profile.displayName}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '$langName • $dialectName',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark ? Colors.white70 : AppTheme.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    VoxeraModalityBadge(modality: profile.inputMethod, compact: true),
                    const SizedBox(width: 6),
                    Text(
                      '→ ${profile.outputMethod.replaceAll('_', ' ').toUpperCase()}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white60 : AppTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => context.push('/language'),
            tooltip: 'Switch Language / Dialect',
            icon: const Icon(Icons.translate_rounded, color: AppTheme.primaryTeal),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroConfluenceCard(BuildContext context, bool hc) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: hc
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF034F46), Color(0xFF0038A8)],
              ),
        color: hc ? Colors.black : null,
        borderRadius: BorderRadius.circular(24),
        border: hc ? Border.all(color: AppTheme.highContrastYellow, width: 3) : null,
        boxShadow: hc
            ? null
            : [
                BoxShadow(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.28),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.hub_rounded, size: 13, color: AppTheme.accentAmber),
                    SizedBox(width: 6),
                    Text(
                      'LIVE MULTIMODAL CONFLUENCE',
                      style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.7),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const VoxeraWaveform(isActive: false, color: AppTheme.accentAmber, height: 18),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'One Room. Four Modalities.',
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.15),
          ),
          const SizedBox(height: 6),
          Text(
            'Speak in your dialect, tap AAC symbols, or sign in ISL—every participant receives their preferred output instantly.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildParticipantChip('Ravi', 'Kannada Voice'),
                const SizedBox(width: 8),
                _buildParticipantChip('Sarah', 'English Voice'),
                const SizedBox(width: 8),
                _buildParticipantChip('Kiran', 'AAC Symbols'),
                const SizedBox(width: 8),
                _buildParticipantChip('Priya', 'ISL Sign'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: VoxeraMagneticButton(
                  enabled: !hc,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentAmber,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.meeting_room_rounded, size: 19),
                    label: const Text('Enter Live Demo Room', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    onPressed: () async {
                      await ref.read(roomProvider.notifier).joinExistingRoom('demo-room-1');
                      if (context.mounted) context.push('/conversation');
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => context.push('/create-room'),
                  child: const Icon(Icons.add_rounded),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantChip(String name, String role) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Text(
        '$name • $role',
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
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
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.55,
      ),
      itemBuilder: (context, index) {
        final t = tools[index];
        return VoxeraSurfaceCard(
          highContrast: hc,
          padding: const EdgeInsets.all(14),
          borderRadius: 18,
          onTap: () => context.push(t.$5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: t.$4.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(t.$3, color: t.$4, size: 20),
                  ),
                  Icon(Icons.arrow_outward_rounded, size: 15, color: isDark ? Colors.white38 : Colors.black38),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.$1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  Text(
                    t.$2,
                    style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white60 : AppTheme.inkMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ).animate().fadeIn(delay: (60 * index).ms, duration: 280.ms).slideY(begin: 0.08, end: 0);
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
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tracks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final tr = tracks[index];
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.push('/bharat-tracks'),
            child: Container(
              width: 118,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: hc ? Colors.black : tr.$3,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: hc ? AppTheme.highContrastYellow : Colors.black.withValues(alpha: 0.1),
                  width: hc ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(tr.$2, size: 20, color: hc ? AppTheme.highContrastYellow : AppTheme.inkDark),
                  Text(
                    tr.$1,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.volume_up_rounded, size: 18, color: AppTheme.errorCoral),
              SizedBox(width: 8),
              Text('Instant Spoken Phrases', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: phrases.map((p) {
              return ActionChip(
                avatar: Icon(p.$2, size: 16, color: p.$3),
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
