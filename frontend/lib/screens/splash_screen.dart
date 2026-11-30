import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';
import '../core/design/voxera_design.dart';
import '../widgets/aurora_kit.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// Test hook: lets widget tests skip the real network readiness probe.
  @visibleForTesting
  static Future<bool> Function()? healthCheckOverride;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  bool _checkingService = true;
  bool _serviceUnavailable = false;
  String _statusMessage = 'Preparing your communication space…';

  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void initState() {
    super.initState();
    _ctrl.forward();
    _waitForService();
  }

  Future<void> _waitForService() async {
    final apiBase = AppConstants.resolveApiBaseUrl();
    final deadline = DateTime.now().add(const Duration(seconds: 75));
    var attempt = 0;
    while (mounted && DateTime.now().isBefore(deadline)) {
      attempt++;
      try {
        final override = SplashScreen.healthCheckOverride;
        final healthy = override != null
            ? await override()
            : (await http
                    .get(Uri.parse('$apiBase/health'))
                    .timeout(const Duration(seconds: 8)))
                .statusCode ==
                200;
        if (healthy) {
          if (!mounted) return;
          setState(() {
            _checkingService = false;
            _serviceUnavailable = false;
            _statusMessage = 'Your communication space is ready.';
          });
          await Future.delayed(const Duration(milliseconds: 450));
          if (mounted) {
            context.go(const bool.fromEnvironment('VOXERA_DEMO_MODE')
                ? '/bharat-tracks'
                : '/dashboard');
          }
          return;
        }
      } catch (_) {
        // A sleeping free-tier service may need time to wake up.
      }
      if (!mounted) return;
      setState(() {
        _checkingService = true;
        _serviceUnavailable = false;
        _statusMessage = attempt < 3
            ? 'Waking up VOXERA. This can take a little while…'
            : 'Still connecting. Thanks for waiting…';
      });
      await Future.delayed(const Duration(seconds: 3));
    }
    if (!mounted) return;
    setState(() {
      _checkingService = false;
      _serviceUnavailable = true;
      _statusMessage = 'We could not reach VOXERA just now. Please try again.';
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VColors.void_,
      body: AuroraBackground(
        showGrid: true,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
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
                height: 42,
                child: _checkingService
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: VColors.aqua,
                            ),
                          ),
                        ],
                      )
                    : _serviceUnavailable
                        ? TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _checkingService = true;
                                _serviceUnavailable = false;
                              });
                              _waitForService();
                            },
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Try again'),
                          )
                        : const Icon(Icons.check_circle_outline,
                            color: VColors.aqua, size: 24),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Text(
                  _statusMessage,
                  textAlign: TextAlign.center,
                  style: VText.caption.copyWith(fontSize: 12),
                ),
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
    );
  }
}
