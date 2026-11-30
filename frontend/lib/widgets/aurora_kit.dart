import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/design/voxera_design.dart';

/// Full-bleed aurora backdrop: three drifting colour fields behind a faint
/// cartographic grid. No animation by default so idle GPU cost stays at zero.
class AuroraBackground extends StatelessWidget {
  final Widget child;
  final bool showGrid;
  final List<Color>? colors;

  const AuroraBackground({
    super.key,
    required this.child,
    this.showGrid = true,
    this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final palette = colors ?? const [VColors.iris, VColors.aqua, VColors.rose];
    return ColoredBox(
      color: VColors.void_,
      child: Stack(
        children: [
          Positioned(
            top: -180,
            left: -120,
            child: _Blob(color: palette[0], size: 420, opacity: 0.30),
          ),
          Positioned(
            top: 60,
            right: -160,
            child: _Blob(
              color: palette[1 % palette.length],
              size: 380,
              opacity: 0.18,
            ),
          ),
          Positioned(
            bottom: -160,
            left: 40,
            child: _Blob(
              color: palette[2 % palette.length],
              size: 460,
              opacity: 0.14,
            ),
          ),
          if (showGrid)
            const Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _GridPainter())),
            ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final Color color;
  final double size;
  final double opacity;

  const _Blob({required this.color, required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.028)
      ..strokeWidth = 1;
    const step = 44.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A dark, frosted surface used for every card in the new experience.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool glow;
  final Color? tint;
  final VoidCallback? onTap;
  final Gradient? gradient;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 26,
    this.glow = false,
    this.tint,
    this.onTap,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final surface = Container(
      decoration: BoxDecoration(
        color: tint ?? VColors.panel.withValues(alpha: 0.86),
        gradient: gradient ?? VGradients.glass(),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
        boxShadow: glow
            ? VShadows.glow(VColors.iris, blur: 32, alpha: 0.22)
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            splashColor: Colors.white.withValues(alpha: 0.05),
            highlightColor: Colors.white.withValues(alpha: 0.03),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );

    return surface;
  }
}

/// A soft gradient border that traces any child.
class GradientOutline extends StatelessWidget {
  final Widget child;
  final double radius;
  final Gradient? gradient;
  final double width;

  const GradientOutline({
    super.key,
    required this.child,
    this.radius = 28,
    this.gradient,
    this.width = 1.4,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(width),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius + width),
        gradient: gradient ?? VGradients.aurora,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: VColors.deep,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: child,
      ),
    );
  }
}

/// Paints a gradient through text glyphs.
class GradientText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Gradient gradient;
  final TextAlign align;

  const GradientText(
    this.text, {
    super.key,
    required this.style,
    this.gradient = VGradients.aurora,
    this.align = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => gradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: Text(
        text,
        style: style.copyWith(color: Colors.white),
        textAlign: align,
      ),
    );
  }
}

/// Section label with optional trailing affordance.
class VSectionHeader extends StatelessWidget {
  final String label;
  final String? actionText;
  final VoidCallback? onAction;

  const VSectionHeader({
    super.key,
    required this.label,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label.toUpperCase(), style: VText.micro)),
        if (actionText != null)
          GestureDetector(
            onTap: onAction,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Text(
                  actionText!,
                  style: VText.caption.copyWith(color: VColors.aqua),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: VColors.aqua,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The living core of the product: a breathing gradient orb that reacts to
/// listening, thinking and speaking states.
class PulseOrb extends StatefulWidget {
  final bool listening;
  final bool busy;
  final double size;
  final VoidCallback? onTap;
  final VoidCallback? onTapDown;
  final VoidCallback? onTapUp;
  final IconData icon;

  const PulseOrb({
    super.key,
    this.listening = false,
    this.busy = false,
    this.size = 172,
    this.onTap,
    this.onTapDown,
    this.onTapUp,
    this.icon = Icons.mic_none_rounded,
  });

  @override
  State<PulseOrb> createState() => _PulseOrbState();
}

class _PulseOrbState extends State<PulseOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  bool _pressed = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.listening || widget.busy;

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) {
        setState(() => _pressed = true);
        widget.onTapDown?.call();
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTapUp?.call();
      },
      onTapCancel: () {
        setState(() => _pressed = false);
        widget.onTapUp?.call();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final t = _ctrl.value;
              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  // Idle halo
                  Container(
                    width: widget.size * 1.28,
                    height: widget.size * 1.28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          VColors.iris.withValues(alpha: 0.22),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  if (active)
                    for (var i = 0; i < 3; i++) _pulseRing((t + i / 3) % 1.0),
                  // Core
                  Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        transform: GradientRotation(t * math.pi * 2),
                        colors: const [
                          VColors.iris,
                          VColors.cobalt,
                          VColors.aqua,
                          VColors.iris,
                        ],
                      ),
                      boxShadow: [
                        ...VShadows.glow(
                          widget.listening ? VColors.aqua : VColors.iris,
                          blur: active ? 56 : 40,
                          alpha: active ? 0.55 : 0.4,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 24,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Container(
                      margin: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: VColors.deep.withValues(alpha: 0.62),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Center(
                        child: widget.busy
                            ? SizedBox(
                                width: widget.size * 0.24,
                                height: widget.size * 0.24,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2.6,
                                  color: Colors.white,
                                  backgroundColor: Colors.white12,
                                ),
                              )
                            : Icon(
                                widget.icon,
                                size: widget.size * 0.34,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _pulseRing(double progress) {
    final scale = 1.0 + progress * 0.85;
    return Transform.scale(
      scale: scale,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: (widget.listening ? VColors.aqua : VColors.iris).withValues(
              alpha: (1 - progress) * 0.4,
            ),
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

/// Compact language selector pill.
class LanguagePill extends StatelessWidget {
  final String nativeLabel;
  final String englishLabel;
  final VoidCallback? onTap;
  final bool active;

  const LanguagePill({
    super.key,
    required this.nativeLabel,
    required this.englishLabel,
    this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: active
              ? VColors.iris.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active
                ? VColors.iris.withValues(alpha: 0.7)
                : VColors.hairline,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(nativeLabel, style: VText.title.copyWith(fontSize: 16)),
            const SizedBox(height: 2),
            Text(englishLabel, style: VText.caption.copyWith(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

/// Gradient call-to-action with tactile press feedback.
class GlowButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Gradient gradient;
  final bool expand;

  const GlowButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.gradient = VGradients.voice,
    this.expand = true,
  });

  @override
  State<GlowButton> createState() => _GlowButtonState();
}

class _GlowButtonState extends State<GlowButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;

    return GestureDetector(
      onTap: widget.onPressed,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.45,
          duration: const Duration(milliseconds: 160),
          child: Container(
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 17),
            decoration: BoxDecoration(
              gradient: widget.gradient,
              borderRadius: BorderRadius.circular(18),
              boxShadow: VShadows.glow(VColors.iris, blur: 28, alpha: 0.35),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 19, color: Colors.white),
                  const SizedBox(width: 10),
                ],
                Text(
                  widget.label,
                  style: VText.title.copyWith(
                    fontSize: 15,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small translucent status chip.
class VStatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const VStatusChip({
    super.key,
    required this.label,
    this.color = VColors.aqua,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 6),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
          ],
          Text(
            label,
            style: VText.caption.copyWith(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Base scaffold for every screen in the new experience.
class VoxeraStage extends StatelessWidget {
  final Widget child;
  final bool showGrid;
  final Widget? floatingActionButton;
  final EdgeInsetsGeometry padding;
  final double contentMaxWidth;

  const VoxeraStage({
    super.key,
    required this.child,
    this.showGrid = true,
    this.floatingActionButton,
    this.padding = EdgeInsets.zero,
    this.contentMaxWidth = 620,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: VoxeraDesign.darkTheme,
      child: Scaffold(
        backgroundColor: VColors.void_,
        floatingActionButton: floatingActionButton,
        body: AuroraBackground(
          showGrid: showGrid,
          child: SafeArea(
            child: Padding(
              padding: padding,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth > contentMaxWidth
                      ? contentMaxWidth
                      : constraints.maxWidth;
                  return Center(
                    child: SizedBox(
                      width: width,
                      height: constraints.maxHeight,
                      child: child,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable modal language picker sheet.
Future<String?> showLanguagePicker(
  BuildContext context, {
  required String title,
  required List<MapEntry<String, String>> options,
  String? selected,
}) {
  final query = ValueNotifier<String>('');

  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return Theme(
        data: VoxeraDesign.darkTheme,
        child: Container(
          height: MediaQuery.of(context).size.height * 0.78,
          decoration: const BoxDecoration(
            color: VColors.deep,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(top: BorderSide(color: VColors.hairline)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
                child: Row(
                  children: [
                    Text(title, style: VText.title),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(
                        Icons.close_rounded,
                        color: VColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: TextField(
                  onChanged: (v) => query.value = v,
                  style: VText.body,
                  decoration: const InputDecoration(
                    hintText: 'Search 22 languages...',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: VColors.textMuted,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: query,
                  builder: (context, q, _) {
                    final filtered = options
                        .where(
                          (e) =>
                              q.isEmpty ||
                              e.value.toLowerCase().contains(q.toLowerCase()) ||
                              e.key.toLowerCase().contains(q.toLowerCase()),
                        )
                        .toList();
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final entry = filtered[index];
                        final isSelected = entry.key == selected;
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          tileColor: isSelected
                              ? VColors.iris.withValues(alpha: 0.16)
                              : Colors.transparent,
                          title: Text(entry.value, style: VText.body),
                          subtitle: Text(
                            entry.key.toUpperCase(),
                            style: VText.micro,
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: VColors.aqua,
                                )
                              : null,
                          onTap: () => Navigator.pop(context, entry.key),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Multi-select language sheet used by the live multilingual deck.
Future<List<String>?> showLanguageMultiPicker(
  BuildContext context, {
  required String title,
  required List<MapEntry<String, String>> options,
  required List<String> selected,
  List<MapEntry<String, String>> presets = const [],
}) {
  final query = ValueNotifier<String>('');
  final chosen = <String>{...selected};

  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return Theme(
            data: VoxeraDesign.darkTheme,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.86,
              decoration: const BoxDecoration(
                color: VColors.deep,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                border: Border(top: BorderSide(color: VColors.hairline)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: VText.title),
                              const SizedBox(height: 2),
                              Text(
                                '${chosen.length} selected · one tap translates to all',
                                style: VText.caption.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Icon(
                            Icons.close_rounded,
                            color: VColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (presets.isNotEmpty)
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: presets.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final preset = presets[index];
                          return GestureDetector(
                            onTap: () => setSheetState(() {
                              chosen
                                ..clear()
                                ..addAll(
                                  preset.value
                                      .split(',')
                                      .map((e) => e.trim())
                                      .where((e) => e.isNotEmpty),
                                );
                            }),
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: VColors.hairline),
                              ),
                              child: Text(
                                preset.key,
                                style: VText.caption.copyWith(
                                  fontSize: 11,
                                  color: VColors.text,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                    child: TextField(
                      onChanged: (v) => query.value = v,
                      style: VText.body,
                      decoration: const InputDecoration(
                        hintText: 'Search 22 languages...',
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: VColors.textMuted,
                          size: 20,
                        ),
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ValueListenableBuilder<String>(
                      valueListenable: query,
                      builder: (context, q, _) {
                        final filtered = options
                            .where(
                              (e) =>
                                  q.isEmpty ||
                                  e.value.toLowerCase().contains(
                                    q.toLowerCase(),
                                  ) ||
                                  e.key.toLowerCase().contains(
                                    q.toLowerCase(),
                                  ),
                            )
                            .toList();
                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final entry = filtered[index];
                            final isSelected = chosen.contains(entry.key);
                            return ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              tileColor: isSelected
                                  ? VColors.iris.withValues(alpha: 0.16)
                                  : Colors.transparent,
                              title: Text(entry.value, style: VText.body),
                              subtitle: Text(
                                entry.key.toUpperCase(),
                                style: VText.micro,
                              ),
                              trailing: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? VColors.aqua
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: isSelected
                                        ? VColors.aqua
                                        : Colors.white.withValues(alpha: 0.25),
                                    width: 1.4,
                                  ),
                                ),
                                child: isSelected
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: VColors.void_,
                                      )
                                    : null,
                              ),
                              onTap: () => setSheetState(() {
                                if (isSelected) {
                                  if (chosen.length > 1) chosen.remove(entry.key);
                                } else {
                                  chosen.add(entry.key);
                                }
                              }),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      18 + MediaQuery.of(context).padding.bottom,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: VColors.hairline)),
                    ),
                    child: Row(
                      children: [
                        TextButton(
                          onPressed: () => setSheetState(() {
                            chosen
                              ..clear()
                              ..addAll(selected.isEmpty ? ['en'] : selected);
                          }),
                          child: Text('Reset', style: VText.caption),
                        ),
                        const Spacer(),
                        GlowButton(
                          label: 'Translate to ${chosen.length}',
                          icon: Icons.translate_rounded,
                          expand: false,
                          onPressed: () => Navigator.pop(
                            context,
                            chosen.toList(growable: false),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Speaker/listen affordance used on result cards.
class SpeakButton extends StatelessWidget {
  final VoidCallback onTap;
  final Color color;

  const SpeakButton({
    super.key,
    required this.onTap,
    this.color = VColors.aqua,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.14),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Icon(Icons.volume_up_rounded, color: color, size: 22),
      ),
    );
  }
}

/// Lightweight painter-friendly blur helper used behind sheets.
class Frosted extends StatelessWidget {
  final Widget child;
  final double blur;
  final double radius;

  const Frosted({
    super.key,
    required this.child,
    this.blur = 18,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: child,
      ),
    );
  }
}
