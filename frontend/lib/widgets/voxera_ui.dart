import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:toastification/toastification.dart';
import '../core/theme/app_theme.dart';
import '../services/tts_service.dart';

/// Shows a non-blocking, queued floating toast pill (top-aligned so it never
/// obscures the bottom Liquid-Glass dock).
void showVoxeraToast(
  BuildContext context, {
  required String title,
  String? subtitle,
  ToastificationType type = ToastificationType.success,
}) {
  toastification.show(
    context: context,
    type: type,
    style: ToastificationStyle.flatColored,
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
    description: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12)) : null,
    alignment: Alignment.topCenter,
    autoCloseDuration: const Duration(seconds: 2),
    borderRadius: BorderRadius.circular(14),
    showProgressBar: false,
  );
}

/// Adaptive card that respects High Contrast accessibility while providing
/// an editorial warm-paper / obsidian-emerald surface with tactile 0.97 press feedback.
class VoxeraSurfaceCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final bool highContrast;

  const VoxeraSurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 20,
    this.highContrast = false,
  });

  @override
  State<VoxeraSurfaceCard> createState() => _VoxeraSurfaceCardState();
}

class _VoxeraSurfaceCardState extends State<VoxeraSurfaceCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = widget.highContrast
        ? (isDark ? const Color(0xFF101010) : Colors.white)
        : (widget.backgroundColor ?? (isDark ? const Color(0xFF10211D) : Colors.white));
    final border = widget.highContrast
        ? (isDark ? AppTheme.highContrastYellow : Colors.black)
        : (widget.borderColor ??
            (isDark
                ? AppTheme.primaryTeal.withValues(alpha: 0.35)
                : const Color(0xFFD5D4BE)));

    final card = Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(
          color: border,
          width: widget.highContrast ? 2.5 : 1.3,
        ),
        boxShadow: widget.highContrast
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: widget.onTap == null
              ? null
              : (highlighted) => setState(() => _pressed = highlighted),
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: Padding(
            padding: widget.padding,
            child: widget.child,
          ),
        ),
      ),
    );

    if (widget.onTap == null || widget.highContrast) return card;

    return AnimatedScale(
      scale: _pressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: card,
    );
  }
}

/// 3D perspective tilt wrapper (from flutter-aceternity-ui) with automatic
/// reduced-motion and high-contrast bypass (from flutter-hallmark).
class VoxeraTiltCard extends StatefulWidget {
  final Widget child;
  final double maxTilt;
  final bool enabled;

  const VoxeraTiltCard({
    super.key,
    required this.child,
    this.maxTilt = 0.06,
    this.enabled = true,
  });

  @override
  State<VoxeraTiltCard> createState() => _VoxeraTiltCardState();
}

class _VoxeraTiltCardState extends State<VoxeraTiltCard> {
  double _rx = 0;
  double _ry = 0;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!widget.enabled || reduceMotion) return widget.child;

    return LayoutBuilder(
      builder: (context, constraints) => MouseRegion(
        onHover: (e) {
          if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) return;
          final dx = (e.localPosition.dx - constraints.maxWidth / 2) / (constraints.maxWidth / 2);
          final dy = (e.localPosition.dy - constraints.maxHeight / 2) / (constraints.maxHeight / 2);
          setState(() {
            _ry = dx.clamp(-1.0, 1.0) * widget.maxTilt;
            _rx = -dy.clamp(-1.0, 1.0) * widget.maxTilt;
          });
        },
        onExit: (_) => setState(() {
          _rx = 0;
          _ry = 0;
        }),
        child: TweenAnimationBuilder<Offset>(
          tween: Tween(end: Offset(_rx, _ry)),
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          builder: (_, rot, child) => Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateX(rot.dx)
              ..rotateY(rot.dy),
            child: child,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Magnetic pointer-attracted wrapper (from flutter-codrops-ui).
class VoxeraMagneticButton extends StatefulWidget {
  final Widget child;
  final double strength;
  final bool enabled;

  const VoxeraMagneticButton({
    super.key,
    required this.child,
    this.strength = 0.22,
    this.enabled = true,
  });

  @override
  State<VoxeraMagneticButton> createState() => _VoxeraMagneticButtonState();
}

class _VoxeraMagneticButtonState extends State<VoxeraMagneticButton> {
  Offset _offset = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!widget.enabled || reduceMotion) return widget.child;

    return LayoutBuilder(
      builder: (context, constraints) => MouseRegion(
        onHover: (e) {
          final center = Offset(constraints.maxWidth / 2, constraints.maxHeight / 2);
          setState(() => _offset = (e.localPosition - center) * widget.strength);
        },
        onExit: (_) => setState(() => _offset = Offset.zero),
        child: TweenAnimationBuilder<Offset>(
          tween: Tween(end: _offset),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          builder: (_, pos, child) => Transform.translate(offset: pos, child: child),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Hover-activated moving gradient border (from flutter-aceternity-ui).
/// Animates only while hovered so idle GPU usage stays zero.
class VoxeraMovingBorder extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final bool enabled;

  const VoxeraMovingBorder({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.enabled = true,
  });

  @override
  State<VoxeraMovingBorder> createState() => _VoxeraMovingBorderState();
}

class _VoxeraMovingBorderState extends State<VoxeraMovingBorder> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  bool _hovered = false;
  bool _sweeping = false;

  @override
  void initState() {
    super.initState();
    if (widget.enabled) {
      _sweeping = true;
      _ctrl.forward().whenComplete(() {
        if (mounted && !_hovered) setState(() => _sweeping = false);
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!widget.enabled || reduceMotion) return widget.child;

    return MouseRegion(
      onEnter: (_) {
        setState(() {
          _hovered = true;
          _sweeping = true;
        });
        _ctrl.repeat();
      },
      onExit: (_) {
        setState(() {
          _hovered = false;
          _sweeping = false;
        });
        _ctrl.stop();
      },
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) => Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius + 2.5),
            gradient: _sweeping
                ? SweepGradient(
                    transform: GradientRotation(_ctrl.value * 6.28318),
                    colors: const [
                      Colors.transparent,
                      AppTheme.accentAmber,
                      Color(0xFF2DD4BF),
                      Colors.transparent,
                    ],
                  )
                : null,
          ),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Floating Liquid-Glass pill for status ribbons and floating chrome.
/// Automatically falls back to a solid high-contrast surface when [highContrast] is true.
class VoxeraGlassPill extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highContrast;
  final Color? fallbackColor;

  const VoxeraGlassPill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.highContrast = false,
    this.fallbackColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (highContrast) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: isDark ? Colors.black : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isDark ? AppTheme.highContrastYellow : Colors.black,
            width: 2.5,
          ),
        ),
        child: child,
      );
    }

    return GlassContainer(
      shape: const LiquidRoundedSuperellipse(borderRadius: 28),
      padding: padding,
      child: child,
    );
  }
}

/// Animated 5-bar voice equalizer / activity indicator.
class VoxeraWaveform extends StatelessWidget {
  final bool isActive;
  final Color color;
  final double height;

  const VoxeraWaveform({
    super.key,
    required this.isActive,
    this.color = AppTheme.primaryTeal,
    this.height = 24,
  });

  @override
  Widget build(BuildContext context) {
    const baseHeights = [0.35, 0.75, 1.0, 0.65, 0.4];
    return SizedBox(
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(baseHeights.length, (index) {
          final bar = Container(
            width: 4,
            height: height * baseHeights[index],
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          );

          if (!isActive) return bar;

          return bar
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scaleY(
                begin: 0.35,
                end: 1.0,
                delay: (index * 90).ms,
                duration: 420.ms,
                curve: Curves.easeInOut,
              );
        }),
      ),
    );
  }
}

/// Modality badge (Speech, AAC, ISL Sign, Text) with semantic color and icon.
class VoxeraModalityBadge extends StatelessWidget {
  final String modality;
  final bool compact;

  const VoxeraModalityBadge({
    super.key,
    required this.modality,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = modality.toLowerCase();
    final (label, icon, color) = switch (normalized) {
      'speech' => ('Voice', Icons.mic_rounded, AppTheme.primaryTeal),
      'aac' => ('AAC', Icons.touch_app_rounded, AppTheme.secondaryIndigo),
      'sign_language' || 'isl' => ('ISL Sign', Icons.sign_language_rounded, AppTheme.saffronGlow),
      _ => ('Text', Icons.chat_bubble_outline_rounded, const Color(0xFF475569)),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick Command & SOS Sheet: instant access to tools, routes, and emergency speech.
class VoxeraQuickCommandSheet extends StatefulWidget {
  final String preferredLanguage;
  final TtsService ttsService;

  const VoxeraQuickCommandSheet({
    super.key,
    required this.preferredLanguage,
    required this.ttsService,
  });

  static Future<void> show(
    BuildContext context, {
    required String preferredLanguage,
    required TtsService ttsService,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VoxeraQuickCommandSheet(
        preferredLanguage: preferredLanguage,
        ttsService: ttsService,
      ),
    );
  }

  @override
  State<VoxeraQuickCommandSheet> createState() => _VoxeraQuickCommandSheetState();
}

class _VoxeraQuickCommandSheetState extends State<VoxeraQuickCommandSheet> {
  String _query = '';

  static const _actions = [
    ('Push-to-Talk Voice Bridge', 'Speak & translate across 22 languages', Icons.mic_rounded, '/push-to-talk', AppTheme.primaryTeal),
    ('AAC Symbol Board', 'Compose sentences with visual symbols', Icons.grid_view_rounded, '/aac-board', AppTheme.secondaryIndigo),
    ('ISL Sign Language Bridge', 'Indian Sign Language phrases & steps', Icons.sign_language_rounded, '/sign-language', AppTheme.saffronGlow),
    ('Bhasha & Dialect Lab', '86 regional dialects & normalization', Icons.psychology_rounded, '/dialect-lab', Color(0xFF6D28D9)),
    ('22-Language Offline Phrasebook', 'Zero-internet essential phrases', Icons.menu_book_rounded, '/phrasebook', Color(0xFF0F766E)),
    ('5 Bharat Impact Tracks', 'Civic, Healthcare, Education, Business, Access', Icons.campaign_rounded, '/bharat-tracks', AppTheme.accentAmber),
    ('Alternative Switch Access', 'Single-switch & dwell scanning mode', Icons.accessibility_new_rounded, '/alternative-access', Color(0xFF0369A1)),
    ('Create Confluence Room', 'Start a live multimodal room', Icons.add_circle_outline_rounded, '/create-room', AppTheme.primaryTeal),
  ];

  static const _sosPhrases = [
    ('I need help urgently', 'Emergency'),
    ('Please call a doctor', 'Medical'),
    ('I need water', 'Basic Need'),
    ('Where is the accessible washroom?', 'Navigation'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _actions
        .where((a) =>
            _query.isEmpty ||
            a.$1.toLowerCase().contains(_query.toLowerCase()) ||
            a.$2.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 64, 12, 12),
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D1D1A) : AppTheme.surfaceWarm,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark ? AppTheme.primaryTeal.withValues(alpha: 0.4) : const Color(0xFFD5D4BE),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            autofocus: true,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Jump to tool, dialect lab, or phrasebook...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: isDark ? const Color(0xFF132924) : Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'INSTANT SPOKEN SOS & NEEDS',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.9, color: AppTheme.errorCoral),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _sosPhrases.map((p) {
              return ActionChip(
                avatar: const Icon(Icons.volume_up_rounded, size: 16, color: AppTheme.errorCoral),
                label: Text(p.$1, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                backgroundColor: AppTheme.errorCoral.withValues(alpha: 0.08),
                side: BorderSide(color: AppTheme.errorCoral.withValues(alpha: 0.35)),
                onPressed: () {
                  widget.ttsService.speak(p.$1, language: widget.preferredLanguage);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 2),
                      backgroundColor: AppTheme.primaryTeal,
                      content: Text('Speaking: "${p.$1}"'),
                    ),
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            'VOXERA WORKSPACES',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.9, color: AppTheme.inkMuted),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final item = filtered[index];
                return ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  tileColor: isDark ? const Color(0xFF132924) : Colors.white,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: item.$5.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(item.$3, color: item.$5, size: 20),
                  ),
                  title: Text(item.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  subtitle: Text(item.$2, style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () {
                    Navigator.pop(context);
                    context.push(item.$4);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
