import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  final List<({String title, String desc, String badge, IconData icon, Color accent, List<String> pills})> _pages = const [
    (
      title: 'Speak in Your Own Dialect',
      desc: 'From North Karnataka Kannada to Bhojpuri and Tamil—VOXERA normalizes regional speech and translates cleanly in real time.',
      badge: '22 LANGUAGES • 86 DIALECTS',
      icon: Icons.translate_rounded,
      accent: AppTheme.primaryTeal,
      pills: ['Speech-to-Speech', 'Transliteration', 'Offline Ready'],
    ),
    (
      title: 'Every Modality, One Bridge',
      desc: 'Non-speaking AAC users, ISL signers, and voice speakers converse together in the same room without friction.',
      badge: 'VOICE ↔ AAC ↔ ISL SIGN',
      icon: Icons.touch_app_rounded,
      accent: AppTheme.secondaryIndigo,
      pills: ['Symbol Composer', 'ISL Gesture Steps', 'Instant TTS'],
    ),
    (
      title: 'Accessibility First, Always',
      desc: 'Built for high-contrast clarity, single-switch scanning, large typography, and zero-internet emergency phrasebooks.',
      badge: 'ZERO-BARRIER DESIGN',
      icon: Icons.diversity_1_rounded,
      accent: AppTheme.saffronGlow,
      pills: ['High Contrast', 'Switch Scanning', 'SOS Quick Speak'],
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final current = _pages[_currentPage];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryTeal,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.record_voice_over_rounded, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'VOXERA',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, letterSpacing: 1.2),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => context.go('/language'),
                    child: const Text('Skip', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: constraints.maxHeight - 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: page.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: page.accent.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            page.badge,
                            style: TextStyle(
                              color: page.accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                            ),
                          ),
                        ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.15, end: 0),
                        const SizedBox(height: 28),
                        Container(
                          width: 152,
                          height: 152,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                page.accent.withValues(alpha: 0.18),
                                page.accent.withValues(alpha: 0.05),
                              ],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(color: page.accent.withValues(alpha: 0.3), width: 2),
                          ),
                          child: Icon(page.icon, size: 72, color: page.accent),
                        ).animate().scale(begin: const Offset(0.88, 0.88), end: const Offset(1, 1), duration: 400.ms, curve: Curves.easeOutBack),
                        const SizedBox(height: 32),
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, height: 1.2),
                        ).animate().fadeIn(delay: 100.ms, duration: 350.ms),
                        const SizedBox(height: 14),
                        Text(
                          page.desc,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            color: isDark ? Colors.white70 : AppTheme.inkMuted,
                            height: 1.55,
                          ),
                        ).animate().fadeIn(delay: 180.ms, duration: 350.ms),
                        const SizedBox(height: 24),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: page.pills
                              .map(
                                (pill) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF132924) : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: page.accent.withValues(alpha: 0.3)),
                                  ),
                                  child: Text(
                                    pill,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              )
                              .toList(),
                        ).animate().fadeIn(delay: 240.ms, duration: 350.ms),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == i ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == i
                              ? current.accent
                              : (isDark ? Colors.white24 : const Color(0xFFD5D4BE)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      if (_currentPage > 0) ...[
                        Expanded(
                          flex: 1,
                          child: OutlinedButton(
                            onPressed: () {
                              _controller.previousPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                              );
                            },
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            if (_currentPage < _pages.length - 1) {
                              _controller.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                              );
                            } else {
                              context.go('/language');
                            }
                          },
                          icon: Icon(
                            _currentPage == _pages.length - 1
                                ? Icons.arrow_forward_rounded
                                : Icons.chevron_right_rounded,
                          ),
                          label: Text(
                            _currentPage == _pages.length - 1 ? 'Choose Language' : 'Next',
                          ),
                        ),
                      ),
                    ],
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
