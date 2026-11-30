import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';
import '../core/design/voxera_design.dart';
import '../widgets/aurora_kit.dart';

enum _SplashStage {
  contacting,
  waking,
  voice,
  translation,
  almostReady,
  ready,
  failed,
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// Test hook: lets widget tests skip the real network readiness probe.
  @visibleForTesting
  static Future<bool> Function()? healthCheckOverride;

  /// How long the screen waits before it switches to the slower
  /// "still waking" message. Polling never stops on its own, so a slow Render
  /// deploy can finish after this threshold without showing a dead end.
  @visibleForTesting
  static Duration readinessTimeout = const Duration(seconds: 90);

  /// If the backend cannot be reached within this window we open the app in
  /// bundled demo mode instead of leaving the visitor on a cold-start screen
  /// forever. Every later translation still tries the real backend first, so
  /// the app recovers automatically if the server wakes up.
  @visibleForTesting
  static Duration demoFallbackTimeout = const Duration(seconds: 15);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const Duration _pollInterval = Duration(seconds: 3);

  bool _checkingService = true;
  bool _slowWake = false;
  _SplashStage _stage = _SplashStage.contacting;
  String _statusMessage = 'Contacting VOXERA…';
  double _progress = 0.04;
  int _elapsedSeconds = 0;
  int _runId = 0;
  Timer? _progressTicker;

  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  late final AnimationController _waveCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void initState() {
    super.initState();
    _ctrl.forward();
    _startWaiting();
  }

  void _startWaiting() {
    _progressTicker?.cancel();
    final run = ++_runId;
    _elapsedSeconds = 0;
    _slowWake = false;
    _stage = _SplashStage.contacting;
    _statusMessage = 'Contacting VOXERA…';
    _progress = 0.04;
    _progressTicker = Timer.periodic(const Duration(seconds: 1), _tick);
    _waitForService(run);
  }

  void _tick(Timer _) {
    if (!mounted || !_checkingService) return;
    setState(() {
      _elapsedSeconds++;
      _stage = _stageForElapsed(_elapsedSeconds);
      _statusMessage = _slowWake
          ? 'Still waking VOXERA. Free hosting can take a few minutes; retrying automatically…'
          : _messageFor(_stage);
      // Keep some room so the bar never claims to be finished early.
      _progress = math.min(
        _slowWake ? 0.97 : 0.92,
        0.04 + (_elapsedSeconds / 60.0) * 0.88,
      );
    });
  }

  _SplashStage _stageForElapsed(int seconds) {
    if (seconds < 3) return _SplashStage.contacting;
    if (seconds < 12) return _SplashStage.waking;
    if (seconds < 35) return _SplashStage.voice;
    if (seconds < 60) return _SplashStage.translation;
    return _SplashStage.almostReady;
  }

  String _messageFor(_SplashStage stage) {
    switch (stage) {
      case _SplashStage.contacting:
        return 'Contacting VOXERA…';
      case _SplashStage.waking:
        return 'Waking the server. Free hosting can take up to a minute…';
      case _SplashStage.voice:
        return 'Loading Kannada and English voice services…';
      case _SplashStage.translation:
        return 'Warming up translation and speech playback…';
      case _SplashStage.almostReady:
        return 'Almost ready. Keeping your place in line…';
      case _SplashStage.ready:
        return 'Voice services ready. Opening your workspace…';
      case _SplashStage.failed:
        return 'We could not reach VOXERA just now. Please try again.';
    }
  }

  String get _stageLabel {
    if (_slowWake && _checkingService) return 'STILL WAKING';
    switch (_stage) {
      case _SplashStage.contacting:
        return 'CONNECTING';
      case _SplashStage.waking:
        return 'WAKING SERVER';
      case _SplashStage.voice:
        return 'LOADING VOICE MODEL';
      case _SplashStage.translation:
        return 'WARMING ENGINE';
      case _SplashStage.almostReady:
        return 'ALMOST READY';
      case _SplashStage.ready:
        return 'READY';
      case _SplashStage.failed:
        return 'CONNECTION LOST';
    }
  }

  Future<void> _waitForService(int run) async {
    final apiBase = AppConstants.resolveApiBaseUrl();

    // Keep polling for as long as the screen is mounted. A free Render
    // instance can take longer than the normal staged messages suggest,
    // especially right after a deploy; never turn that into a dead end.
    while (mounted && run == _runId) {
      try {
        final override = SplashScreen.healthCheckOverride;
        final healthy = override != null
            ? await override()
            : (await http
                          .get(
                            Uri.parse(
                              '$apiBase/health?probe=${DateTime.now().microsecondsSinceEpoch}',
                            ),
                          )
                          .timeout(const Duration(seconds: 15)))
                      .statusCode ==
                  200;
        if (healthy) {
          if (!mounted || run != _runId) return;
          _runId++;
          _progressTicker?.cancel();
          setState(() {
            _checkingService = false;
            _slowWake = false;
            _stage = _SplashStage.ready;
            _statusMessage = _messageFor(_SplashStage.ready);
            _progress = 1;
          });
          await Future.delayed(const Duration(milliseconds: 650));
          if (mounted) {
            context.go(
              const bool.fromEnvironment('VOXERA_DEMO_MODE')
                  ? '/bharat-tracks'
                  : '/dashboard',
            );
          }
          return;
        }
      } catch (_) {
        // A sleeping free-tier service may need time to wake up.
      }
      if (!mounted || run != _runId) return;

      if (!_slowWake &&
          _elapsedSeconds >= SplashScreen.readinessTimeout.inSeconds) {
        setState(() {
          _slowWake = true;
          _statusMessage = 'Still waking VOXERA. Free hosting can take a few minutes; retrying automatically…';
          _progress = math.max(_progress, 0.94);
        });
      }

      // No healthy backend yet: after a short grace period, open the app
      // anyway so the demo is always reachable with bundled translations.
      if (_elapsedSeconds >= SplashScreen.demoFallbackTimeout.inSeconds) {
        _enterDemo();
        return;
      }

      await Future.delayed(_pollInterval);
    }
  }

  void _enterDemo() {
    if (!mounted) return;
    _runId++;
    _progressTicker?.cancel();
    setState(() {
      _checkingService = false;
      _stage = _SplashStage.ready;
      _statusMessage =
          'Opening in demo mode. Live services will reconnect automatically.';
      _progress = 1;
    });
    context.go('/dashboard');
  }

  void _retry() {
    if (!mounted) return;
    setState(() {
      _checkingService = true;
      _slowWake = false;
    });
    _startWaiting();
  }

  @override
  void dispose() {
    _progressTicker?.cancel();
    _ctrl.dispose();
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VColors.void_,
      body: AuroraBackground(
        showGrid: true,
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 190,
                  height: 190,
                  child: AnimatedBuilder(
                    animation: _ctrl,
                    builder: (context, _) {
                      final t = _ctrl.value;
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Transform.rotate(
                              angle: t * math.pi * 2 * (i.isEven ? 1 : -1),
                              child: Container(
                                width: 120 + i * 26,
                                height: 120 + i * 26,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: [
                                      VColors.iris,
                                      VColors.aqua,
                                      VColors.saffron,
                                    ][i].withValues(alpha: 0.22),
                                    width: 1.2,
                                  ),
                                ),
                              ),
                            ),
                          Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: SweepGradient(
                                transform: GradientRotation(t * math.pi * 2),
                                colors: const [
                                  VColors.iris,
                                  VColors.cobalt,
                                  VColors.aqua,
                                  VColors.saffron,
                                  VColors.iris,
                                ],
                              ),
                              boxShadow: VShadows.glow(
                                VColors.iris,
                                blur: 54,
                                alpha: 0.5,
                              ),
                            ),
                            child: Container(
                              margin: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: VColors.deep.withValues(alpha: 0.75),
                              ),
                              child: const Icon(
                                Icons.graphic_eq_rounded,
                                size: 44,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 34),
                const GradientText(
                  AppConstants.appName,
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 8,
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: Text(
                    AppConstants.tagline,
                    textAlign: TextAlign.center,
                    style: VText.caption.copyWith(fontSize: 13, height: 1.5),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 92,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: _checkingService
                        ? Column(
                            key: const ValueKey('cold-start-progress'),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _VoiceWave(animation: _waveCtrl),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: 236,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: _progress,
                                    minHeight: 5,
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.08,
                                    ),
                                    color: VColors.aqua,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                _stageLabel,
                                style: VText.micro.copyWith(
                                  fontSize: 9,
                                  letterSpacing: 1.4,
                                  color: VColors.aqua,
                                ),
                              ),
                            ],
                          )
                        : const Icon(
                            Icons.check_circle_outline,
                            key: ValueKey('service-ready'),
                            color: VColors.aqua,
                            size: 24,
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _statusMessage,
                      textAlign: TextAlign.center,
                      style: VText.caption.copyWith(fontSize: 12),
                    ),
                  ),
                ),
                if (_checkingService && _elapsedSeconds >= 5)
                  TextButton.icon(
                    key: const ValueKey('skip-to-demo'),
                    onPressed: _enterDemo,
                    icon: const Icon(Icons.science_rounded, size: 18),
                    label: const Text('Continue in demo mode'),
                  ),
                if (_slowWake && _checkingService)
                  TextButton.icon(
                    key: const ValueKey('retry-service'),
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry now'),
                  ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: VColors.hairline),
                  ),
                  child: Text(
                    '22 LANGUAGES  ·  86 DIALECTS  ·  VOICE + AAC + ISL',
                    style: VText.micro.copyWith(
                      fontSize: 9,
                      color: VColors.textMuted,
                    ),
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

class _VoiceWave extends StatelessWidget {
  const _VoiceWave({required this.animation});

  final Animation<double> animation;

  static const List<Color> _colors = [
    VColors.iris,
    VColors.aqua,
    VColors.saffron,
    VColors.cobalt,
    VColors.iris,
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading voice services',
      child: SizedBox(
        height: 32,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(5, (i) {
                final phase = (animation.value + i * 0.17) % 1;
                final wave = 0.5 - (phase - 0.5).abs();
                return Container(
                  width: 4,
                  height: 8 + wave * 48,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                    color: _colors[i],
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}
