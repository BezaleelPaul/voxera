import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../core/design/voxera_design.dart';
import '../widgets/aurora_kit.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void initState() {
    super.initState();
    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (mounted) context.go('/dashboard');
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
              const SizedBox(height: 30),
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
