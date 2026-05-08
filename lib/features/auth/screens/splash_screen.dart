import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _spin;

  static const Color _background = Color(0xFF0B0B0C);
  static const Color _gold = Color(0xFFF4C542);
  static const Color _surface = Color(0xFF121214);
  static const Color _textSoft = Color(0xFFD7C694);

  final List<_ParticleConfig> _particles = const [
    _ParticleConfig(offset: 0.1, radius: 24, size: 8, opacity: 0.22),
    _ParticleConfig(offset: 0.3, radius: 34, size: 10, opacity: 0.18),
    _ParticleConfig(offset: 0.6, radius: 28, size: 6, opacity: 0.16),
    _ParticleConfig(offset: 0.8, radius: 40, size: 12, opacity: 0.14),
    _ParticleConfig(offset: 0.4, radius: 18, size: 5, opacity: 0.2),
  ];

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _navigate();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return;
    final authState = ref.read(authStateProvider);
    authState.when(
      data: (user) => context.go(user != null ? '/home' : '/login'),
      loading: () {},
      error: (_, __) => context.go('/login'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(color: _background),
          ),

          Positioned(
            top: -100,
            left: -90,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _gold.withOpacity(0.12),
                boxShadow: [
                  BoxShadow(
                    color: _gold.withOpacity(0.18),
                    blurRadius: 84,
                    spreadRadius: 4,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -120,
            right: -100,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _gold.withOpacity(0.08),
                boxShadow: [
                  BoxShadow(
                    color: _gold.withOpacity(0.14),
                    blurRadius: 72,
                    spreadRadius: 6,
                  ),
                ],
              ),
            ),
          ),

          AnimatedBuilder(
            animation: _spin,
            builder: (context, child) {
              return Stack(
                children: _particles.map((particle) {
                  final angle = 2 * pi * (particle.offset + _spin.value);
                  final dx = cos(angle) * particle.radius;
                  final dy = sin(angle * 1.3) * particle.radius * 0.65;
                  return Positioned(
                    left: MediaQuery.of(context).size.width * 0.5 + dx,
                    top: MediaQuery.of(context).size.height * 0.4 + dy,
                    child: Container(
                      width: particle.size,
                      height: particle.size,
                      decoration: BoxDecoration(
                        color: _gold.withOpacity(particle.opacity),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _gold.withOpacity(particle.opacity * 1.6),
                            blurRadius: 14,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),

          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: _gold.withOpacity(0.24),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.42),
                        blurRadius: 44,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _gold.withOpacity(0.3),
                            width: 1.5,
                          ),
                          gradient: RadialGradient(
                            center: const Alignment(-0.2, -0.2),
                            radius: 0.9,
                            colors: [
                              _gold.withOpacity(0.18),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _background,
                          boxShadow: [
                            BoxShadow(
                              color: _gold.withOpacity(0.22),
                              blurRadius: 18,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 36,
                        bottom: 42,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: _gold,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: _gold.withOpacity(0.6),
                                blurRadius: 14,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 36,
                        top: 40,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _gold.withOpacity(0.92),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),
                const Text(
                  'SnapSpace',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your premium photo spaces for creators',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _textSoft,
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.2,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 44),
                SizedBox(
                  width: 88,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(3, (index) {
                      final double phase = (_spin.value + index * 0.18) % 1.0;
                      final double scale = 0.65 + (sin(phase * 2 * pi) + 1) * 0.18;
                      return Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _gold.withOpacity(0.92),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: _gold.withOpacity(0.32),
                                blurRadius: 14,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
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

class _ParticleConfig {
  final double offset;
  final double radius;
  final double size;
  final double opacity;
  const _ParticleConfig({
    required this.offset,
    required this.radius,
    required this.size,
    required this.opacity,
  });
}
