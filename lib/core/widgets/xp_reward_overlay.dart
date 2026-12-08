import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Lightweight, celebratory XP reward overlay with particle burst
/// (Duolingo-inspired instant positive feedback)
class XpRewardOverlay {
  XpRewardOverlay._();

  static void show(
    BuildContext context, {
    required int xp,
    required String message,
  }) {
    final overlayState = Overlay.maybeOf(context);
    if (overlayState == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _XpCelebrationWidget(
        xp: xp,
        message: message,
        onDismiss: () {
          entry.remove();
        },
      ),
    );

    overlayState.insert(entry);
  }
}

class _XpCelebrationWidget extends StatefulWidget {
  final int xp;
  final String message;
  final VoidCallback onDismiss;

  const _XpCelebrationWidget({
    required this.xp,
    required this.message,
    required this.onDismiss,
  });

  @override
  State<_XpCelebrationWidget> createState() => _XpCelebrationWidgetState();
}

class _XpCelebrationWidgetState extends State<_XpCelebrationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  final List<_ConfettiParticle> _particles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0.6, end: 1.15).chain(CurveTween(curve: Curves.easeOutBack)), weight: 25),
      TweenSequenceItem(tween: Tween<double>(begin: 1.15, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 15),
      TweenSequenceItem(tween: ConstantTween<double>(1.0), weight: 40),
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 0.8).chain(CurveTween(curve: Curves.easeIn)), weight: 20),
    ]).animate(_controller);

    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0.0, end: 1.0), weight: 15),
      TweenSequenceItem(tween: ConstantTween<double>(1.0), weight: 65),
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 0.0), weight: 20),
    ]).animate(_controller);

    // Initialize confetti particles
    final colors = [
      AppColors.amber,
      AppColors.blurple,
      AppColors.emerald,
      AppColors.coral,
      const Color(0xFF8B5CF6),
    ];

    for (int i = 0; i < 35; i++) {
      _particles.add(
        _ConfettiParticle(
          x: (_random.nextDouble() - 0.5) * 200,
          y: (_random.nextDouble() - 0.5) * 80,
          vx: (_random.nextDouble() - 0.5) * 12,
          vy: -(_random.nextDouble() * 8 + 3),
          size: _random.nextDouble() * 6 + 4,
          color: colors[_random.nextInt(colors.length)],
          rotation: _random.nextDouble() * 360,
          vRot: (_random.nextDouble() - 0.5) * 15,
        ),
      );
    }

    _controller.forward().then((_) {
      if (mounted) {
        widget.onDismiss();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              // Confetti Canvas
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    size: const Size(double.infinity, 300),
                    painter: _ConfettiPainter(
                      progress: _controller.value,
                      particles: _particles,
                    ),
                  );
                },
              ),

              // Floating Banner
              Positioned(
                top: 24,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _opacityAnimation.value,
                      child: Transform.scale(
                        scale: _scaleAnimation.value,
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.blurple,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.blurpleBevel,
                          offset: Offset(0, 4),
                          blurRadius: 0,
                        ),
                        BoxShadow(
                          color: Color(0x33000000),
                          offset: Offset(0, 8),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Text('⭐', style: TextStyle(fontSize: 16)),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '+${widget.xp} Campus XP!',
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),
                            Text(
                              widget.message,
                              style: TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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

class _ConfettiParticle {
  double x;
  double y;
  final double vx;
  double vy;
  final double size;
  final Color color;
  double rotation;
  final double vRot;

  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.rotation,
    required this.vRot,
  });
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_ConfettiParticle> particles;

  _ConfettiPainter({
    required this.progress,
    required this.particles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    const centerY = 50.0;

    for (final p in particles) {
      final currentX = centerX + p.x + p.vx * progress * 35;
      final currentY = centerY + p.y + (p.vy * progress * 35) + (0.5 * 18 * progress * progress * 35);
      final alpha = (1.0 - progress).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = p.color.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(currentX, currentY);
      canvas.rotate((p.rotation + p.vRot * progress * 20) * pi / 180);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.7), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => true;
}
